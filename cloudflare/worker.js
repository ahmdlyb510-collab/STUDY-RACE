const PROJECT_ID = "study-race-123";
const FCM_SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
const TOKEN_URL = "https://oauth2.googleapis.com/token";
const CERTS_URL = "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";

let certCache = null;
let certExpiry = 0;
let accessCache = null;

function b64url(input) {
  return btoa(String.fromCharCode(...new Uint8Array(input)))
    .replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
}
function decodePart(s) {
  const normalized = s.replace(/-/g, "+").replace(/_/g, "/");
  return JSON.parse(atob(normalized + "=".repeat((4 - normalized.length % 4) % 4)));
}
async function verifyFirebaseToken(token) {
  const parts = token.split(".");
  if (parts.length !== 3) throw new Error("bad_token");
  const header = decodePart(parts[0]), claims = decodePart(parts[1]);
  if (header.alg !== "RS256" || claims.aud !== PROJECT_ID ||
      claims.iss !== "https://securetoken.google.com/" + PROJECT_ID ||
      !claims.sub || claims.exp * 1000 < Date.now() ||
      claims.iat * 1000 > Date.now() + 60000) throw new Error("bad_claims");
  if (!certCache || Date.now() > certExpiry) {
    const r = await fetch(CERTS_URL);
    if (!r.ok) throw new Error("cert_fetch_failed");
    certCache = await r.json();
    certExpiry = Date.now() + 45 * 60 * 1000;
  }
  const jwk = certCache.keys.find(k => k.kid === header.kid);
  if (!jwk) throw new Error("unknown_key");
  const key = await crypto.subtle.importKey("jwk", jwk, {name:"RSASSA-PKCS1-v1_5",hash:"SHA-256"}, false, ["verify"]);
  const signature = Uint8Array.from(atob(parts[2].replace(/-/g,"+").replace(/_/g,"/") + "=".repeat((4-parts[2].length%4)%4)), c=>c.charCodeAt(0));
  const data = new TextEncoder().encode(parts[0] + "." + parts[1]);
  if (!await crypto.subtle.verify("RSASSA-PKCS1-v1_5", key, signature, data)) throw new Error("bad_signature");
  return claims.sub;
}
async function googleAccessToken(env) {
  if (accessCache && accessCache.expires > Date.now() + 60000) return accessCache.token;
  const sa = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT_JSON);
  const now = Math.floor(Date.now()/1000);
  const head = b64url(new TextEncoder().encode(JSON.stringify({alg:"RS256",typ:"JWT"})));
  const body = b64url(new TextEncoder().encode(JSON.stringify({iss:sa.client_email,scope:FCM_SCOPE+" https://www.googleapis.com/auth/datastore",aud:TOKEN_URL,iat:now,exp:now+3600})));
  const keyData = sa.private_key.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----|\s/g,"");
  const binary = Uint8Array.from(atob(keyData),c=>c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8",binary,{name:"RSASSA-PKCS1-v1_5",hash:"SHA-256"},false,["sign"]);
  const unsigned = head+"."+body;
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5",key,new TextEncoder().encode(unsigned));
  const assertion = unsigned+"."+b64url(sig);
  const form = new URLSearchParams({grant_type:"urn:ietf:params:oauth:grant-type:jwt-bearer",assertion});
  const response = await fetch(TOKEN_URL,{method:"POST",headers:{"Content-Type":"application/x-www-form-urlencoded"},body:form});
  if (!response.ok) throw new Error("google_token_failed");
  const data = await response.json();
  accessCache = {token:data.access_token,expires:Date.now()+data.expires_in*1000};
  return data.access_token;
}
function field(v) {
  if (!v) return null;
  if (v.stringValue) return v.stringValue;
  if (v.arrayValue) return (v.arrayValue.values||[]).map(field);
  return null;
}
async function firestoreGet(access, path) {
  const r = await fetch("https://firestore.googleapis.com/v1/projects/"+PROJECT_ID+"/databases/(default)/documents/"+path,{headers:{Authorization:"Bearer "+access}});
  if (!r.ok) throw new Error("firestore_read_failed");
  return r.json();
}
export default {
 async fetch(request, env) {
  const cors = {"Access-Control-Allow-Origin":"*","Access-Control-Allow-Methods":"POST, OPTIONS","Access-Control-Allow-Headers":"Authorization, Content-Type"};
  if (request.method === "OPTIONS") return new Response(null,{headers:cors});
  if (request.method !== "POST") return new Response("Method not allowed",{status:405,headers:cors});
  try {
    const auth = request.headers.get("Authorization") || "";
    const uid = await verifyFirebaseToken(auth.replace(/^Bearer\s+/i,""));
    const payload = await request.json();
    const conversationId = String(payload.conversationId||"");
    const body = String(payload.body||"").slice(0,2000);
    if (!/^[A-Za-z0-9_]+$/.test(conversationId) || !body) return new Response("Bad request",{status:400,headers:cors});
    const access = await googleAccessToken(env);
    const conv = await firestoreGet(access,"conversations/"+conversationId);
    const members = field(conv.fields?.members);
    if (!Array.isArray(members) || !members.includes(uid)) return new Response("Forbidden",{status:403,headers:cors});
    const recipientUid = members.find(x=>x!==uid);
    if (!recipientUid) return new Response("No recipient",{status:400,headers:cors});
    const profile = await firestoreGet(access,"profiles/"+recipientUid);
    const deviceToken = field(profile.fields?.fcmToken);
    if (typeof deviceToken !== "string" || !deviceToken) return new Response("Recipient has no push token",{status:404,headers:cors});
    const senderName = field((await firestoreGet(access,"profiles/"+uid)).fields?.displayName) || "رسالة جديدة";
    const response = await fetch("https://fcm.googleapis.com/v1/projects/"+PROJECT_ID+"/messages:send",{
      method:"POST",headers:{Authorization:"Bearer "+access,"Content-Type":"application/json"},
      body:JSON.stringify({message:{token:deviceToken,notification:{title:String(senderName).slice(0,60),body},data:{conversationId},android:{priority:"high",notification:{channel_id:"study_race_chat"}}}})
    });
    if (!response.ok) {
      const detail=await response.text();
      return new Response("FCM send failed: "+detail,{status:502,headers:cors});
    }
    return new Response(JSON.stringify({ok:true}),{headers:{...cors,"Content-Type":"application/json"}});
  } catch (e) {
    return new Response("Push failed: "+String(e.message||e),{status:500,headers:cors});
  }
 }
};
