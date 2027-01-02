import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:image/image.dart' as img;
import 'package:video_player/video_player.dart';

const String chatPushWorkerUrl = 'https://study-race-chat-push.ahmdlyb510.workers.dev';
final FirebaseMessaging chatMessaging = FirebaseMessaging.instance;

Future<void> initializeChatPush() async {
  await chatMessaging.requestPermission(alert: true, badge: true, sound: true);
  const details = AndroidNotificationDetails(
    'study_race_chat', 'رسائل الشات',
    channelDescription: 'إشعارات الرسائل الجديدة في STUDY RACE',
    importance: Importance.high, priority: Priority.high,
  );
  await chatMessaging.setForegroundNotificationPresentationOptions(
    alert: true, badge: true, sound: true,
  );
  FirebaseMessaging.onMessage.listen((message) async {
    final n = message.notification;
    if (n == null) return;
    await sessionNotifications.show(
      message.hashCode,
      n.title ?? 'رسالة جديدة',
      n.body ?? 'لديك رسالة جديدة',
      const NotificationDetails(android: details),
    );
  });
}

Future<void> registerChatPushToken() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  try {
    final token = await chatMessaging.getToken();
    if (token != null && token.isNotEmpty) {
      await FirebaseFirestore.instance.collection('profiles').doc(user.uid)
          .set({'fcmToken': token, 'fcmTokenUpdatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    }
    chatMessaging.onTokenRefresh.listen((newToken) async {
      final current = FirebaseAuth.instance.currentUser;
      if (current == null) return;
      await FirebaseFirestore.instance.collection('profiles').doc(current.uid)
          .set({'fcmToken': newToken, 'fcmTokenUpdatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    });
  } catch (_) {}
}

Future<void> sendChatPush(String conversationId, String body) async {
  if (chatPushWorkerUrl.isEmpty) return;
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;
  final idToken = await user.getIdToken();
  await http.post(Uri.parse(chatPushWorkerUrl),
    headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $idToken'},
    body: jsonEncode({'conversationId': conversationId, 'body': body}),
  ).timeout(const Duration(seconds: 12));
}

final FlutterLocalNotificationsPlugin sessionNotifications = FlutterLocalNotificationsPlugin();
const int focusEndNotificationId = 4101;

Future<void> initializeSessionNotifications() async {
  tz_data.initializeTimeZones();
  const settings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  );
  await sessionNotifications.initialize(settings);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await initializeSessionNotifications();
  await initializeChatPush();
  runApp(const StudyRaceApp());
}
const ink = Color(0xFF10182B), violet = Color(0xFF7257F5), mint = Color(0xFF35D6B0);


const Map<String, List<int>> profileFramePalettes = {
  'none': [0xFFB8C0CC, 0xFF7C8798],
  'gold': [0xFFFFE082, 0xFFFFA000, 0xFFFFD54F],
  'violet': [0xFFE1BEE7, 0xFF7E57C2, 0xFF4527A0],
  'mint': [0xFFB2DFDB, 0xFF00897B, 0xFF80CBC4],
  'fire': [0xFFFFCC80, 0xFFE64A19, 0xFF8E2400],
  'founder': [0xFFFFF59D, 0xFFFFB300, 0xFF8D5A00],
  'bat': [0xFF90A4AE, 0xFF263238, 0xFF000000],
  'strawberry': [0xFFFFCDD2, 0xFFE53935, 0xFF880E4F],
  'watermelon': [0xFFDCEDC8, 0xFF43A047, 0xFF00897B],
  'orange': [0xFFFFE0B2, 0xFFFB8C00, 0xFFE65100],
  'cherry': [0xFFF8BBD0, 0xFFC2185B, 0xFF880E4F],
  'forest': [0xFFC8E6C9, 0xFF388E3C, 0xFF1B5E20],
  'flower': [0xFFFCE4EC, 0xFFEC407A, 0xFFAD1457],
  'galaxy': [0xFFD1C4E9, 0xFF673AB7, 0xFF1A237E],
  'ice': [0xFFE1F5FE, 0xFF29B6F6, 0xFF01579B],
  'lightning': [0xFFFFF9C4, 0xFFFFB300, 0xFFEF6C00],
  'cosmic': [0xFFB2EBF2, 0xFF00ACC1, 0xFF4527A0],
  'ocean': [0xFFB3E5FC, 0xFF0288D1, 0xFF01579B],
  'sunset': [0xFFFFCCBC, 0xFFFF7043, 0xFFAD1457],
  'aurora': [0xFFB2DFDB, 0xFF26A69A, 0xFF512DA8],
  'royal': [0xFFEDE7F6, 0xFF5E35B1, 0xFFFFD54F],
  'carbon': [0xFFB0BEC5, 0xFF455A64, 0xFF102027],
  'sapphire': [0xFFBBDEFB, 0xFF2962FF, 0xFF0D47A1],
  'emerald': [0xFFC8E6C9, 0xFF00A86B, 0xFF004D40],
  'rose': [0xFFF8BBD0, 0xFFD81B60, 0xFF6A1B4D],
};

Widget profileFrameWidget(String id, double radius, Widget child) {
  final colors = (profileFramePalettes[id] ?? profileFramePalettes['none']!)
      .map((value) => Color(value)).toList();
  final size = radius * 2 + 16;
  return SizedBox(width: size, height: size, child: Stack(alignment: Alignment.center, children: [
    Container(width: size, height: size, decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: SweepGradient(colors: [...colors, colors.first]),
      boxShadow: [BoxShadow(color: colors.last.withOpacity(.28), blurRadius: radius < 28 ? 7 : 13, spreadRadius: 1)],
    )),
    Container(width: radius * 2 + 8, height: radius * 2 + 8, padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
        border: Border.all(color: Colors.white.withOpacity(.92), width: 1.2)),
      child: ClipOval(child: child)),
  ]));
}

ImageProvider<Object>? profileImageProvider(String? value) {
  if (value == null || value.isEmpty) return null;
  if (value.startsWith('data:image/')) {
    try {
      final comma = value.indexOf(',');
      if (comma < 0) return null;
      return MemoryImage(base64Decode(value.substring(comma + 1)));
    } catch (_) { return null; }
  }
  return NetworkImage(value);
}

class StudyRaceApp extends StatelessWidget {
  const StudyRaceApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'STUDY RACE',
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF5F6FC),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750D8), brightness: Brightness.light),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48), padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontWeight: FontWeight.w800))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: const BorderSide(color: Color(0xFFDCD6FF)), textStyle: const TextStyle(fontWeight: FontWeight.w700))),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700))),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F6FC), foregroundColor: ink, elevation: 0, centerTitle: true),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)))),
    home: const Directionality(textDirection: TextDirection.rtl, child: LaunchScreen()));
}

class LaunchScreen extends StatefulWidget {
  const LaunchScreen({super.key});
  @override
  State<LaunchScreen> createState() => _LaunchScreenState();
}
class _LaunchScreenState extends State<LaunchScreen> with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  late final Animation<double> scale;
  late final Animation<double> fade;
  late final Animation<double> turn;
  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    scale = CurvedAnimation(parent: controller, curve: Curves.elasticOut);
    fade = CurvedAnimation(parent: controller, curve: const Interval(0, .65, curve: Curves.easeOut));
    turn = Tween<double>(begin: -.12, end: 0).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutBack));
    controller.forward();
    Future.delayed(const Duration(milliseconds: 2700), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 850),
        pageBuilder: (_, animation, __) => const AuthGate(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, .07), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      ));
    });
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF10265C),
    body: Center(child: AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Opacity(
        opacity: fade.value,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Transform.rotate(
            angle: turn.value,
            child: Transform.scale(
              scale: scale.value,
              child: Container(
                width: 124, height: 124,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(34),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(.22), blurRadius: 28, offset: const Offset(0, 12))],
                ),
                child: const Icon(Icons.menu_book_rounded, size: 76, color: Color(0xFF7257F5)),
              ),
            ),
          ),
          const SizedBox(height: 26),
          const Text('STUDY RACE', style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const SizedBox(height: 8),
          const Text('ذاكر • نافس • ارتقِ', style: TextStyle(color: Color(0xFFDCE8FF), fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 34),
          SizedBox(width: 150, child: LinearProgressIndicator(
            value: controller.value, minHeight: 4,
            backgroundColor: Colors.white24, color: const Color(0xFFFFC83D),
            borderRadius: BorderRadius.circular(8),
          )),
        ]),
      ),
    )),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override State<AuthGate> createState() => _AuthGateState();
}
class _AuthGateState extends State<AuthGate> {
  final nameController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final gradeController = TextEditingController();
  String educationStage = 'ابتدائي';
  String? selectedCollege;
  String? selectedCollegeYear;
  int? selectedSchoolYear;
  bool busy = false;
  bool registerMode = false;
  bool obscurePassword = true;
  Uint8List? selectedPhotoBytes;
  String? errorText;

  String get handle => usernameController.text.trim().toLowerCase();
  String emailFor(String value) => '${value.toLowerCase()}@study-race.app';

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<String?> askPassword({required bool confirm}) async {
    final pass = TextEditingController();
    final confirmPass = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(confirm ? 'إنشاء كلمة المرور' : 'تسجيل الدخول'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: pass, obscureText: true, textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: 'كلمة المرور', prefixIcon: const Icon(Icons.lock_outline), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
          if (confirm) ...[
            const SizedBox(height: 12),
            TextField(controller: confirmPass, obscureText: true, textDirection: TextDirection.ltr,
              decoration: InputDecoration(labelText: 'تأكيد كلمة المرور', prefixIcon: const Icon(Icons.verified_user_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () {
            if (pass.text.length < 6) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('كلمة المرور يجب أن تكون 6 أحرف على الأقل.')));
              return;
            }
            if (confirm && pass.text != confirmPass.text) {
              ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('كلمتا المرور غير متطابقتين.')));
              return;
            }
            Navigator.pop(ctx, pass.text);
          }, child: Text(confirm ? 'حفظ وإنشاء الحساب' : 'دخول')),
        ],
      ),
    );
    pass.dispose();
    confirmPass.dispose();
    return result;
  }

  bool validateIdentity({required bool needsName}) {
    final name = nameController.text.trim();
    final h = handle;
    if (needsName && (name.length < 2 || name.length > 30)) {
      showMessage('اكتب اسمًا من حرفين إلى 30 حرفًا.');
      return false;
    }
    if (!RegExp(r'^[a-z0-9_]{3,18}$').hasMatch(h)) {
      showMessage('اسم المستخدم يجب أن يكون 3-18 حرفًا إنجليزيًا أو رقمًا أو _.');
      return false;
    }
    return true;
  }

  Future<void> pickRegistrationPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 72, maxWidth: 720, maxHeight: 720);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) { showMessage('تعذر قراءة الصورة. جرّب صورة أخرى.'); return; }
      final resized = img.copyResize(decoded,
        width: decoded.width > decoded.height ? 720 : null,
        height: decoded.height >= decoded.width ? 720 : null);
      final compressed = Uint8List.fromList(img.encodeJpg(resized, quality: 68));
      if (compressed.length > 480000) { showMessage('الصورة كبيرة. اختر صورة أصغر.'); return; }
      if (mounted) setState(() => selectedPhotoBytes = compressed);
    } catch (_) { showMessage('تعذر اختيار الصورة. حاول مرة أخرى.'); }
  }

  Future<void> createAccount() async {
    if (busy || !validateIdentity(needsName: true)) return;
    setState(() { busy = true; errorText = null; });
    User? newlyCreatedUser;
    Future<void> removeIncompleteAccount() async {
      try {
        if (newlyCreatedUser != null &&
            FirebaseAuth.instance.currentUser?.uid == newlyCreatedUser!.uid) {
          await newlyCreatedUser!.delete();
        }
      } catch (_) {}
      try {
        if (FirebaseAuth.instance.currentUser?.uid == newlyCreatedUser?.uid) {
          await FirebaseAuth.instance.signOut();
        }
      } catch (_) {}
    }

    try {
      // Create the authenticated user first: Firestore rules require auth
      // before the usernames collection can be read.
      if (passwordController.text.length < 6) {
        showMessage('كلمة المرور يجب أن تكون 6 أحرف على الأقل.');
        return;
      }
      if (gradeController.text.trim().isEmpty) {
        showMessage('اختر مرحلتك الدراسية والصف أو الكلية والسنة.');
        return;
      }
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailFor(handle), password: passwordController.text);
      final user = credential.user!;
      newlyCreatedUser = user;
      await user.updateDisplayName(nameController.text.trim());

      final db = FirebaseFirestore.instance;
      final usernameRef = db.collection('usernames').doc(handle);
      await db.runTransaction((tx) async {
        final existing = await tx.get(usernameRef);
        if (existing.exists) throw StateError('username-taken');
        tx.set(usernameRef, {'uid': user.uid});
        tx.set(db.collection('profiles').doc(user.uid), {
          'uid': user.uid, 'username': handle, 'usernameLower': handle,
          'displayName': nameController.text.trim(), 'schoolGrade': gradeController.text.trim(),
          'photoUrl': selectedPhotoBytes == null ? null : 'data:image/jpeg;base64,${base64Encode(selectedPhotoBytes!)}',
          'createdAt': FieldValue.serverTimestamp(),
          'totalSeconds': 0,
        });
      });
    } on StateError {
      await removeIncompleteAccount();
      showMessage('اسم المستخدم مرتبط بحساب موجود بالفعل. لو تقصد حساب YOUSEF القديم، فعّله من الجهاز الذي ما زال الحساب مفتوحًا عليه حتى لا تفقد بياناته.');
    } on FirebaseAuthException catch (e) {
      showMessage(e.code == 'email-already-in-use'
        ? 'اسم المستخدم لديه حساب بالفعل. اضغط تسجيل الدخول واكتب كلمة مروره.'
        : 'تعذر إنشاء الحساب: ${e.message ?? e.code}');
    } on FirebaseException catch (e) {
      await removeIncompleteAccount();
      showMessage('فشل حفظ بيانات الحساب في قاعدة البيانات (${e.code}). حاول مرة أخرى.');
    } catch (e) {
      await removeIncompleteAccount();
      showMessage('تعذر إنشاء الحساب: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> login() async {
    if (busy || !validateIdentity(needsName: false)) return;
    setState(() { busy = true; errorText = null; });
    try {
      if (passwordController.text.length < 6) {
        showMessage('اكتب كلمة المرور الصحيحة.');
        return;
      }
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailFor(handle), password: passwordController.text);
    } on FirebaseAuthException catch (e) {
      showMessage(e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential'
        ? 'اسم المستخدم أو كلمة المرور غير صحيحة.'
        : 'تعذر تسجيل الدخول: ${e.message ?? e.code}');
    } catch (_) {
      showMessage('تعذر تسجيل الدخول. تحقق من الاتصال وحاول مجددًا.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  InputDecoration fieldDecoration(String label, IconData icon) => InputDecoration(
    labelText: label, prefixIcon: Icon(icon, color: violet),
    filled: true, fillColor: const Color(0xFFF6F5FF),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: Color(0xFFE7E4F5))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: violet, width: 1.7)),
  );

  @override void dispose() {
    nameController.dispose(); usernameController.dispose(); passwordController.dispose(); gradeController.dispose(); super.dispose();
  }

  @override Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (context, snapshot) {
      if (busy || snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(backgroundColor: Color(0xFFF5F6FC), body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.data != null) return const HomePage();
      return Scaffold(
        backgroundColor: const Color(0xFFF5F6FC),
        body: SafeArea(child: Center(child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: Card(
            elevation: 0, color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28), side: const BorderSide(color: Color(0xFFE9E7F2))),
            child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 76, height: 76, decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF10265C), Color(0xFF7257F5)]),
                borderRadius: BorderRadius.circular(23)),
                child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 43)),
              const SizedBox(height: 16),
              const Text('STUDY RACE', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF172342), letterSpacing: 1)),
              const SizedBox(height: 24),
              Text(registerMode ? 'إنشاء حساب' : 'تسجيل الدخول',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF172342))),
              const SizedBox(height: 20),
              if (registerMode) ...[
                GestureDetector(
                  onTap: busy ? null : pickRegistrationPhoto,
                  child: Column(children: [
                    CircleAvatar(radius: 43, backgroundColor: const Color(0xFFEDE9FF),
                      backgroundImage: selectedPhotoBytes == null ? null : MemoryImage(selectedPhotoBytes!),
                      child: selectedPhotoBytes == null ? const Icon(Icons.add_a_photo_rounded, color: violet, size: 30) : null),
                    const SizedBox(height: 6),
                    const Text('إضافة صورة شخصية (اختياري)', style: TextStyle(fontSize: 12, color: violet, fontWeight: FontWeight.w700)),
                  ]),
                ),
                const SizedBox(height: 15),
                TextField(controller: nameController, maxLength: 30,
                  textInputAction: TextInputAction.next,
                  decoration: fieldDecoration('الاسم', Icons.person_outline)),
                const SizedBox(height: 7),
              ],
              TextField(controller: usernameController, maxLength: 18,
                textDirection: TextDirection.ltr, textCapitalization: TextCapitalization.none,
                autocorrect: false, enableSuggestions: false,
                keyboardType: TextInputType.text, textInputAction: TextInputAction.next,
                decoration: fieldDecoration('اليوزر', Icons.alternate_email)),
              const SizedBox(height: 10),
              TextField(controller: passwordController, obscureText: obscurePassword,
                textDirection: TextDirection.ltr, enableSuggestions: false, autocorrect: false,
                textInputAction: registerMode ? TextInputAction.next : TextInputAction.done,
                onSubmitted: (_) { if (!registerMode && !busy) login(); },
                decoration: fieldDecoration('كلمة المرور', Icons.lock_outline).copyWith(
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => obscurePassword = !obscurePassword),
                    icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.black45),
                  ),
                )),
              if (registerMode) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: educationStage,
                  isExpanded: true,
                  decoration: fieldDecoration('المرحلة الدراسية', Icons.school_outlined),
                  items: const ['ابتدائي', 'إعدادي', 'ثانوي', 'كلية']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: busy ? null : (v) => setState(() {
                    educationStage = v ?? 'ابتدائي';
                    selectedSchoolYear = null;
                    selectedCollege = null;
                    selectedCollegeYear = null;
                    gradeController.clear();
                  }),
                ),
                const SizedBox(height: 10),
                if (educationStage != 'كلية')
                  DropdownButtonFormField<int>(
                    value: selectedSchoolYear,
                    isExpanded: true,
                    decoration: fieldDecoration('السنة الدراسية', Icons.menu_book_outlined),
                    items: List.generate(educationStage == 'ابتدائي' ? 6 : 3, (i) => i + 1)
                        .map((v) => DropdownMenuItem(value: v, child: Text('الصف $v ' + (educationStage == 'ابتدائي' ? 'الابتدائي' : educationStage == 'إعدادي' ? 'الإعدادي' : 'الثانوي')))).toList(),
                    onChanged: busy ? null : (v) => setState(() {
                      selectedSchoolYear = v;
                      gradeController.text = v == null ? '' : educationStage + ' - الصف $v';
                    }),
                  )
                else ...[
                  DropdownButtonFormField<String>(
                    value: selectedCollege,
                    isExpanded: true,
                    decoration: fieldDecoration('اختر الكلية', Icons.account_balance_outlined),
                    items: const ['طب بشري', 'هندسة', 'طب أسنان']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                    onChanged: busy ? null : (v) => setState(() {
                      selectedCollege = v;
                      selectedCollegeYear = null;
                      gradeController.clear();
                    }),
                  ),
                  if (selectedCollege != null) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedCollegeYear,
                      isExpanded: true,
                      decoration: fieldDecoration('أنت في السنة الكام؟', Icons.event_note_outlined),
                      items: List.generate(selectedCollege == 'طب بشري' ? 6 : 5, (i) => 'السنة ' + (i + 1).toString())
                          .map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                      onChanged: busy ? null : (v) => setState(() {
                        selectedCollegeYear = v;
                        gradeController.text = v == null ? '' : selectedCollege! + ' - ' + v;
                      }),
                    ),
                  ],
                ],
                const SizedBox(height: 5),
                Text(gradeController.text.isEmpty ? 'اختر مرحلتك ثم السنة الدراسية.' : 'تم الاختيار: ' + gradeController.text,
                  style: const TextStyle(fontSize: 12, color: violet, fontWeight: FontWeight.w600)),
              ],
              const SizedBox(height: 15),
              SizedBox(width: double.infinity, height: 52, child: FilledButton(
                onPressed: busy ? null : (registerMode ? createAccount : login),
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10265C),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                child: Text(registerMode ? 'إنشاء حساب' : 'تسجيل دخول',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              )),
              const SizedBox(height: 13),
              if (!registerMode)
                TextButton(
                  onPressed: busy ? null : () => setState(() { registerMode = true; passwordController.clear(); }),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), minimumSize: Size.zero),
                  child: const Text('إنشاء حساب', style: TextStyle(fontSize: 13, color: violet, fontWeight: FontWeight.w700)),
                )
              else
                TextButton(
                  onPressed: busy ? null : () => setState(() { registerMode = false; passwordController.clear(); }),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), minimumSize: Size.zero),
                  child: const Text('لديك حساب؟ تسجيل الدخول', style: TextStyle(fontSize: 13, color: violet, fontWeight: FontWeight.w700)),
                ),
              const SizedBox(height: 8),
              const Text('اسم المستخدم من 3 إلى 18 حرفًا إنجليزيًا أو رقمًا أو _',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.black45)),
            ])),
          )),
        ))),
      );
    },
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}
class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int tab = 0, baseSeconds = 0, totalSeconds = 0;
  int? target, startedAt;
  bool running = false, soundOn = true;
  String mode = '50 + 10', period = 'اليوم';
  Timer? ticker;
  List<Map<String, dynamic>> history = [];
  int spentPoints = 0, bonusPoints = 0;
  String chestClaimedDay = '';
  List<String> inventory = [];
  String activeTheme = 'violet';
  String activeFrame = 'none';
  String username = 'YOUSEF';
  String displayName = '';
  String schoolGrade = '';
  String? profilePhotoUrl;
  int customFocusSeconds = 2700;
  int customBreakSeconds = 600;
  int? previousRank;
  bool cloudErrorShown = false;
  bool profileReady = false;
  bool completingFocus = false;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? profileSyncSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? challengeGroupsSubscription;
  final Map<String, Set<String>> knownGroupMembers = {};
  bool challengeGroupsInitialized = false;
  final AudioPlayer audioPlayer = AudioPlayer();
  final modes = ['25 + 5', '30 + 5', '50 + 10', '90 + 15', 'مخصص'];
  int get elapsed => running && startedAt != null ? baseSeconds + (DateTime.now().millisecondsSinceEpoch - startedAt!) ~/ 1000 : baseSeconds;
  int get earnedPoints => (totalSeconds + (running ? elapsed - baseSeconds : 0)) ~/ 600;
  int get points => earnedPoints + bonusPoints;
  int get availablePoints => math.max(0, points - spentPoints);
  static const rankTitles = <String>[
    'مبتدئ',
    'طالب ناشئ',
    'متعلم نشيط',
    'باحث صغير',
    'صائد المعرفة',
    'محب المذاكرة',
    'صاحب العزيمة',
    'جامع الساعات',
    'مكتشف الأسرار',
    'متفوق واعد',
    'نجم التركيز',
    'فارس الكتب',
    'حارس الوقت',
    'بطل الالتزام',
    'قائد الاجتهاد',
    'صانع الإنجاز',
    'خبير التنظيم',
    'سيد الانضباط',
    'أسطورة التعلم',
    'عبقري صاعد',
    'قاهر التشتت',
    'صياد الأفكار',
    'مهندس الوقت',
    'باني العادات',
    'قائد المثابرة',
    'خبير التركيز',
    'بطل المعرفة',
    'ساحر المذاكرة',
    'فارس الإنجاز',
    'نجم التفوق',
    'حكيم الدراسة',
    'مروض الصعاب',
    'صاحب الهمة',
    'أسد الاجتهاد',
    'صقر التركيز',
    'قائد العقول',
    'حارس المعرفة',
    'سيد الساعات',
    'بطل التحدي',
    'أسطورة الانضباط',
    'عقل متقد',
    'مبدع المعرفة',
    'صانع الفرق',
    'قائد التفوق',
    'فارس المثابرة',
    'خبير التحصيل',
    'عبقري الصف',
    'ملك التركيز',
    'سيد الإنجاز',
    'أسطورة الاجتهاد',
    'قاهر المستحيل',
    'مهندس النجاح',
    'حكيم العقول',
    'نسر المعرفة',
    'إعصار التركيز',
    'بطل العقول',
    'قائد الأساطير',
    'سيد التميز',
    'أيقونة التفوق',
    'أسطورة الساعات',
    'عبقري الزمن',
    'حاكم التشتت',
    'إمبراطور التركيز',
    'أسطورة الكتب',
    'قائد العباقرة',
    'سيد المعرفة',
    'بطل العلماء',
    'مهندس العقول',
    'ملك الاجتهاد',
    'أسطورة النجاح',
    'فارس القمم',
    'حارس القمة',
    'صانع الأساطير',
    'قائد النخبة',
    'عبقري القمم',
    'سيد العبقرية',
    'إمبراطور الإنجاز',
    'أسطورة التفوق',
    'قاهر الحدود',
    'ملك المعرفة',
    'العقل الفذ',
    'بطل القمم',
    'قائد العظماء',
    'سيد العقول',
    'إمبراطور الاجتهاد',
    'أسطورة العقول',
    'قاهر المستحيل الأكبر',
    'حكيم القمم',
    'قمة التميز',
    'أسطورة الأساطير',
    'عبقري العباقرة',
    'إمبراطور العقول',
    'سيد القمم',
    'قائد المعرفة العليا',
    'حاكم الزمن',
    'أسطورة الخلود العلمي',
    'ملك الملوك',
    'قمة الاجتهاد',
    'الاسم الأسطوري',
    'أيقونة STUDY RACE'
  ];
  int pointsForLevel(int level) => (5 * math.pow(level - 1, 1.5)).round();
  int levelForPoints(int value) {
    var level = 1;
    for (var candidate = 2; candidate <= 100; candidate++) {
      if (value < pointsForLevel(candidate)) break;
      level = candidate;
    }
    return level;
  }
  int get currentLevel => levelForPoints(points);
  String titleForLevel(int level) => rankTitles[(level - 1).clamp(0, 99).toInt()];
  String get currentTitle => titleForLevel(currentLevel);
  int longestStudyStreak(List<String> dayKeys) {
    final days = dayKeys.toSet().map((key) => DateTime.tryParse(key)).whereType<DateTime>().toList()..sort();
    var best = 0, run = 0;
    DateTime? previous;
    for (final day in days) {
      final date = DateTime(day.year, day.month, day.day);
      if (previous != null && date.difference(previous).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > best) best = run;
      previous = date;
    }
    return best;
  }
  int get currentStudyStreak {
    final studiedDays = <String>{};
    for (final entry in history) {
      final parsed = DateTime.tryParse(entry['date'] as String? ?? '');
      if (parsed == null || (entry['seconds'] as num? ?? 0) <= 0) continue;
      studiedDays.add(dayKey(parsed));
    }
    if (studiedDays.isEmpty) return 0;
    var cursor = DateTime.now();
    if (!studiedDays.contains(dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (studiedDays.contains(dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
  List<String> achievementBadges(Map<String, dynamic> stats) {
    final sessions = (stats['sessionCount'] as num?)?.toInt() ?? 0;
    final total = (stats['totalSeconds'] as num?)?.toInt() ?? 0;
    final longest = (stats['longestSessionSeconds'] as num?)?.toInt() ?? 0;
    final days = (stats['studyDays'] as List?)?.whereType<String>().toList() ?? <String>[];
    final streak = longestStudyStreak(days);
    final wins = (stats['challengeWins'] as num?)?.toInt() ?? 0;
    final badges = <String>[];
    if (sessions >= 1) badges.add('🌱 أول جلسة');
    if (sessions >= 10) badges.add('🎯 10 جلسات');
    if (sessions >= 50) badges.add('🔥 50 جلسة');
    if (sessions >= 100) badges.add('💎 100 جلسة');
    if (longest >= 3600) badges.add('⏳ ساعة تركيز');
    if (longest >= 7200) badges.add('🧠 ساعتان تركيز');
    if (total >= 36000) badges.add('📚 10 ساعات مذاكرة');
    if (total >= 180000) badges.add('🏅 50 ساعة مذاكرة');
    if (total >= 360000) badges.add('👑 100 ساعة مذاكرة');
    if (days.length >= 3) badges.add('📅 3 أيام نشاط');
    if (days.length >= 7) badges.add('🗓️ أسبوع نشاط');
    if (streak >= 3) badges.add('⚡ سلسلة 3 أيام');
    if (streak >= 7) badges.add('🌟 سلسلة 7 أيام');
    if (wins >= 1) badges.add('🥇 أول فوز تحدي');
    if (wins >= 5) badges.add('🏆 5 انتصارات');
    if (wins >= 10) badges.add('👑 10 انتصارات');
    return badges;
  }
  List<String> lockedChallengeAchievements(Map<String, dynamic> stats) {
    final wins = (stats['challengeWins'] as num?)?.toInt() ?? 0;
    return [
      if (wins < 1) '🥇 أول فوز تحدي',
      if (wins < 5) '🏆 5 انتصارات',
      if (wins < 10) '👑 10 انتصارات',
    ];
  }


  String dayKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  List<Map<String, dynamic>> get todayHistory => history.where((entry) {
    final date = DateTime.tryParse(entry['date'] as String? ?? '');
    return date != null && dayKey(date) == dayKey(DateTime.now());
  }).toList();
  int get todaySeconds => todayHistory.fold<int>(0, (sum, entry) => sum + ((entry['seconds'] as num?)?.toInt() ?? 0)) + (running ? elapsed - baseSeconds : 0);
  int get todaySessions => todayHistory.length;
  bool get dailyChestReady => todaySeconds >= 3600 && todaySessions >= 2;
  String get seasonRank {
    final now = DateTime.now();
    final seconds = history.fold<int>(0, (sum, entry) {
      final date = DateTime.tryParse(entry['date'] as String? ?? '');
      if (date == null || date.isAfter(now) || now.difference(date).inDays >= 30) return sum;
      return sum + ((entry['seconds'] as num?)?.toInt() ?? 0);
    });
    if (seconds >= 216000) return 'أسطوري';
    if (seconds >= 108000) return 'ماسي';
    if (seconds >= 54000) return 'بلاتيني';
    if (seconds >= 18000) return 'ذهبي';
    if (seconds >= 3600) return 'فضي';
    return 'برونزي';
  }
  Future<void> claimDailyChest() async {
    final today = dayKey(DateTime.now());
    if (!dailyChestReady || chestClaimedDay == today) return;
    setState(() { bonusPoints += 20; chestClaimedDay = today; });
    await persist();
    playEffect('complete');
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فتحت صندوق اليوم! +20 نقطة 🎁')));
  }
  Future<void> openChallengeDialog() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سجّل الدخول أولًا لإرسال تحدٍ.')));
      return;
    }
    final searchController = TextEditingController();
    int hours = 24;
    final Map<String, Map<String, dynamic>> selectedPlayers = {};
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('اختر المشاركين في التحدي'),
          content: SizedBox(
            width: 440,
            height: MediaQuery.of(ctx).size.height * .68,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: searchController,
                  onChanged: (_) => setDialog(() {}),
                  decoration: InputDecoration(
                    hintText: 'ابحث بالاسم أو اسم المستخدم',
                    prefixIcon: const Icon(Icons.search, color: violet),
                    suffixIcon: searchController.text.isEmpty ? null : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () { searchController.clear(); setDialog(() {}); },
                    ),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
                Text('اختر المشاركين (${selectedPlayers.length} محددين)', style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Expanded(
                  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance.collection('profiles').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return const Center(child: Text('تعذر تحميل قائمة اللاعبين.'));
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final q = searchController.text.trim().toLowerCase();
                      final players = snapshot.data!.docs.map((doc) => doc.data())
                        .where((p) => (p['uid'] as String? ?? '').isNotEmpty && p['uid'] != user.uid)
                        .where((p) {
                          if (q.isEmpty) return true;
                          final name = (p['displayName'] as String? ?? '').toLowerCase();
                          final handle = (p['username'] as String? ?? '').toLowerCase();
                          return name.contains(q) || handle.contains(q);
                        }).toList()
                        ..sort((a, b) => ((a['displayName'] as String? ?? a['username'] as String? ?? '').toLowerCase())
                          .compareTo((b['displayName'] as String? ?? b['username'] as String? ?? '').toLowerCase()));
                      if (players.isEmpty) return Center(child: Text(q.isEmpty ? 'لا يوجد لاعبون آخرون حاليًا.' : 'لا توجد نتائج للبحث.'));
                      return ListView.separated(
                        itemCount: players.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final p = players[index];
                          final handle = p['username'] as String? ?? 'user';
                          final display = (p['displayName'] as String?)?.trim().isNotEmpty == true
                            ? (p['displayName'] as String).trim() : handle;
                          final playerUid = p['uid'] as String;
                          final isSelected = selectedPlayers.containsKey(playerUid);
                          final photo = p['photoUrl'] as String?;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFEDE9FF),
                              backgroundImage: profileImageProvider(photo),
                              child: photo == null || photo.isEmpty ? const Icon(Icons.person, color: violet) : null,
                            ),
                            title: Text(display, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('@$handle'),
                            trailing: Icon(isSelected ? Icons.check_circle : Icons.radio_button_unchecked, color: isSelected ? Colors.green : violet),
                            selected: isSelected,
                            onTap: () => setDialog(() {
                              if (isSelected) {
                                selectedPlayers.remove(playerUid);
                              } else {
                                selectedPlayers[playerUid] = p;
                              }
                            }),
                          );
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                const Text('مدة التحدي', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 4, children: [
                  ChoiceChip(label: const Text('ساعة'), selected: hours == 1, onSelected: (_) => setDialog(() => hours = 1)),
                  ChoiceChip(label: const Text('يوم'), selected: hours == 24, onSelected: (_) => setDialog(() => hours = 24)),
                  ChoiceChip(label: const Text('أسبوع'), selected: hours == 168, onSelected: (_) => setDialog(() => hours = 168)),
                ]),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            FilledButton.icon(
              onPressed: selectedPlayers.isEmpty ? null : () => Navigator.pop(ctx, {
                'players': selectedPlayers.values.toList(),
                'hours': hours,
              }),
              icon: const Icon(Icons.send_rounded),
              label: const Text('إرسال التحدي'),
            ),
          ],
        ),
      ),
    );
    searchController.dispose();
    if (result == null) return;
    final targetPlayers = (result['players'] as List).cast<Map>();
    final targets = targetPlayers.map((p) => Map<String, dynamic>.from(p))
        .where((p) => (p['uid'] as String? ?? '').isNotEmpty && p['uid'] != user.uid)
        .toList();
    if (targets.isEmpty) return;
    try {
      final sentChallenges = await FirebaseFirestore.instance
          .collection('challenges')
          .where('fromUid', isEqualTo: user.uid)
          .get();
      final pendingUids = sentChallenges.docs
          .where((doc) => doc.data()['status'] == 'pending')
          .map((doc) => doc.data()['toUid'] as String?)
          .whereType<String>().toSet();
      final eligibleTargets = targets.where((p) => !pendingUids.contains(p['uid'])).toList();
      if (eligibleTargets.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لديك دعوة تحدٍ معلّقة لهذا اللاعب بالفعل.')),
        );
        return;
      }
      final groupId = FirebaseFirestore.instance.collection('challenge_groups').doc().id;
      final now = DateTime.now();
      final isDailyChallenge = (result['hours'] as num?)?.toInt() == 24;
      // Daily challenges include today's study time from local midnight.
      final challengeStartAt = isDailyChallenge
          ? DateTime(now.year, now.month, now.day)
          : now;
      final challengeEndAt = isDailyChallenge
          ? DateTime(now.year, now.month, now.day + 1)
          : now.add(Duration(hours: (result['hours'] as num).toInt()));
      final batch = FirebaseFirestore.instance.batch();
      final groupRef = FirebaseFirestore.instance.collection('challenge_groups').doc(groupId);
      final groupPlayers = <Map<String, dynamic>>[
        {'uid': user.uid, 'name': username, 'photoUrl': profilePhotoUrl ?? user.photoURL, 'selectedFrame': activeFrame},
        ...eligibleTargets.map((p) => {
          'uid': p['uid'], 'name': p['username'] ?? 'لاعب', 'photoUrl': p['photoUrl'],
          'selectedFrame': p['selectedFrame'] ?? 'none',
        }),
      ];
      batch.set(groupRef, {
        'ownerUid': user.uid,
        'members': groupPlayers.map((p) => p['uid']).toList(),
        'players': groupPlayers,
        'joinedUids': [user.uid],
        'createdAt': FieldValue.serverTimestamp(),
        'durationHours': result['hours'],
        'challengeStartAt': Timestamp.fromDate(challengeStartAt),
        'challengeEndAt': Timestamp.fromDate(challengeEndAt),
      });
      for (final targetData in eligibleTargets) {
        final targetUid = targetData['uid'] as String;
        final targetName = targetData['username'] as String? ?? 'player';
        final ref = FirebaseFirestore.instance.collection('challenges').doc();
        batch.set(ref, {
          'groupId': groupId,
          'groupSize': eligibleTargets.length + 1,
          'fromUid': user.uid, 'fromName': username,
          'fromPhotoUrl': profilePhotoUrl ?? user.photoURL,
          'toUid': targetUid, 'toName': targetName,
          'toPhotoUrl': targetData['photoUrl'],
          'members': [user.uid, targetUid],
          'durationHours': result['hours'],
          'challengeStartAt': Timestamp.fromDate(challengeStartAt),
          'challengeEndAt': Timestamp.fromDate(challengeEndAt),
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      playEffect('challenge');
      final skipped = targets.length - eligibleTargets.length;
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        'تم إرسال التحدي إلى ${eligibleTargets.length} مشارك${skipped > 0 ? '، وتجاهلنا $skipped لديهم دعوة معلّقة' : ''} 🏁')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم نتمكن من إرسال الدعوة. تحقق من اتصالك وإعدادات Firestore.')));
    }
  }
  Future<void> answerChallenge(String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('challenges').doc(id).update({
        'status': status,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      if (status == 'accepted') {
        final challenge = await FirebaseFirestore.instance.collection('challenges').doc(id).get();
        final groupId = challenge.data()?['groupId'] as String?;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (groupId != null && uid != null) {
          await FirebaseFirestore.instance.collection('challenge_groups').doc(groupId)
              .update({'joinedUids': FieldValue.arrayUnion([uid])});
        }
        playEffect('start');
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status == 'accepted' ? 'قبلت التحدي! بالتوفيق 🏁' : status == 'cancelled' ? 'تم إلغاء طلب التحدي.' : 'تم رفض الدعوة.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تحديث التحدي.')));
    }
  }
  Future<void> createTeam() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('إنشاء فريق'),
      content: TextField(controller: controller, maxLength: 22, decoration: const InputDecoration(labelText: 'اسم الفريق')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('إنشاء'))],
    ));
    controller.dispose();
    if (name == null || name.isEmpty) return;
    try {
      final ref = FirebaseFirestore.instance.collection('teams').doc();
      final code = ref.id.substring(0, 6).toUpperCase();
      await ref.set({
        'name': name, 'ownerUid': user.uid, 'ownerName': username,
        'members': [user.uid], 'inviteCode': code,
        'createdAt': FieldValue.serverTimestamp(), 'isOpen': true,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إنشاء الفريق! رمز الانضمام: $code')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر إنشاء الفريق.')));
    }
  }
  Future<void> joinTeam() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final controller = TextEditingController();
    final code = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('الانضمام لفريق'),
      content: TextField(controller: controller, maxLength: 6, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'رمز الفريق')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim().toUpperCase()), child: const Text('انضمام'))],
    ));
    controller.dispose();
    if (code == null || code.length != 6) return;
    try {
      final query = await FirebaseFirestore.instance.collection('teams').where('inviteCode', isEqualTo: code).limit(1).get();
      if (query.docs.isEmpty) throw StateError('not-found');
      await query.docs.first.reference.update({'members': FieldValue.arrayUnion([user.uid])});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('انضممت إلى الفريق بنجاح! 👥')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رمز الفريق غير صحيح أو تعذر الانضمام.')));
    }
  }

  static const products = <Map<String, dynamic>>[
    {'id': 'violet', 'title': 'الثيم البنفسجي', 'price': 0, 'color': 0xFF7257F5, 'icon': Icons.auto_awesome},
    {'id': 'ocean', 'title': 'الثيم البحري', 'price': 15, 'color': 0xFF168AAD, 'icon': Icons.water},
    {'id': 'forest', 'title': 'الثيم الأخضر', 'price': 20, 'color': 0xFF299D70, 'icon': Icons.eco},
    {'id': 'sunset', 'title': 'الثيم البرتقالي', 'price': 25, 'color': 0xFFE67E22, 'icon': Icons.wb_twilight},
    {'id': 'crown', 'title': 'شارة التاج', 'price': 30, 'color': 0xFFFFB703, 'icon': Icons.workspace_premium},
  ];
  Color get accent => Color((products.firstWhere((e) => e['id'] == activeTheme, orElse: () => products.first)['color'] as int));
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      registerChatPushToken();
      listenForChallengeJoins();
    });
  }
  void listenForChallengeJoins() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    challengeGroupsSubscription?.cancel();
    challengeGroupsSubscription = FirebaseFirestore.instance.collection('challenge_groups')
      .where('members', arrayContains: user.uid).snapshots().listen((snapshot) async {
        for (final change in snapshot.docChanges) {
          final data = change.doc.data();
          if (data == null) continue;
          final joined = (data['joinedUids'] as List?)?.whereType<String>().toSet() ?? <String>{};
          final previous = knownGroupMembers[change.doc.id] ?? <String>{};
          if (challengeGroupsInitialized && change.type == DocumentChangeType.modified) {
            for (final joinerUid in joined.difference(previous).where((id) => id != user.uid)) {
              final players = (data['players'] as List?)?.whereType<Map>() ?? const [];
              String name = 'لاعب جديد';
              for (final player in players) {
                if (player['uid'] == joinerUid) { name = player['name'] as String? ?? name; break; }
              }
              await sessionNotifications.show(
                ('${change.doc.id}$joinerUid').hashCode & 0x7fffffff,
                'انضم لاعب إلى التحدي 🏁', 'انضم $name إلى غرفة التحدي.',
                const NotificationDetails(android: AndroidNotificationDetails(
                  'study_race_challenges', 'إشعارات التحديات',
                  channelDescription: 'تنبيهات انضمام اللاعبين إلى غرف التحدي',
                  importance: Importance.high, priority: Priority.high,
                  playSound: true, enableVibration: true,
                )),
              );
              playEffect('start');
            }
          }
          knownGroupMembers[change.doc.id] = joined;
        }
        challengeGroupsInitialized = true;
      }, onError: (_) {});
  }

  Future<void> requestFocusNotificationPermission() async {
    final android = sessionNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  Future<void> scheduleFocusEndNotification() async {
    await sessionNotifications.cancel(focusEndNotificationId);
    if (!running || target == null) return;
    final remaining = target! - elapsed;
    if (remaining <= 0) return;
    final scheduledAt = tz.TZDateTime.from(DateTime.now().add(Duration(seconds: remaining)), tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'study_race_focus_sessions',
        'انتهاء جلسات المذاكرة',
        channelDescription: 'تنبيه عند انتهاء وقت جلسة التركيز',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
    );
    await sessionNotifications.zonedSchedule(
      focusEndNotificationId,
      'انتهت جلسة STUDY RACE 🎉',
      'أحسنت! انتهى وقت التركيز. خذ استراحة قصيرة.',
      scheduledAt,
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> load() async {
    await requestFocusNotificationPermission();
    final p = await SharedPreferences.getInstance();
    try { history = (jsonDecode(p.getString('history') ?? '[]') as List).map((e) => Map<String,dynamic>.from(e)).toList(); } catch (_) { history = []; }
    baseSeconds = p.getInt('baseSeconds') ?? 0;
    totalSeconds = p.getInt('totalSeconds') ?? 0;
    spentPoints = p.getInt('spentPoints') ?? 0;
    bonusPoints = p.getInt('bonusPoints') ?? 0;
    chestClaimedDay = p.getString('chestClaimedDay') ?? '';
    inventory = p.getStringList('inventory') ?? [];
    activeTheme = p.getString('activeTheme') ?? 'violet';
    activeFrame = p.getString('activeFrame') ?? 'none';
    mode = p.getString('mode') ?? '50 + 10';
    customFocusSeconds = p.getInt('customFocusSeconds') ?? 2700;
    customBreakSeconds = p.getInt('customBreakSeconds') ?? 600;
    final savedParts = mode.split(' + ');
    final restoredTarget = p.getInt('targetSeconds');
    target = restoredTarget == null ? (savedParts.length == 2 ? int.parse(savedParts[0]) * 60 : null) : (restoredTarget < 0 ? null : restoredTarget);
    startedAt = p.getInt('startedAt');
    running = p.getBool('running') ?? false;
    soundOn = p.getBool('soundOn') ?? true;
    if (running && startedAt != null) {
      ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {});
        checkFocusCompletion();
      });
      checkFocusCompletion();
      if (running) await scheduleFocusEndNotification();
    }
    if (mounted) setState(() {});
    if (FirebaseAuth.instance.currentUser != null) {
      await claimUsername();
      await ensureSchoolGrade();
      await restoreCloudProgress();
      startCloudProfileSync();
      // Legacy anonymous accounts must be upgraded on this same signed-in device.
      if (FirebaseAuth.instance.currentUser?.isAnonymous == true && mounted) {
        await addPasswordToCurrentAccount();
      }
    }
  }

  Future<void> ensureSchoolGrade() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !mounted) return;
    final profileRef = FirebaseFirestore.instance.collection('profiles').doc(user.uid);
    final snapshot = await profileRef.get();
    final savedGrade = (snapshot.data()?['schoolGrade'] as String?)?.trim() ?? '';
    if (savedGrade.isNotEmpty) {
      schoolGrade = savedGrade;
      return;
    }

    const grades = [
      'الأول الإعدادي',
      'الثاني الإعدادي',
      'الثالث الإعدادي',
      'الأول الثانوي',
      'الثاني الثانوي',
      'الثالث الثانوي',
    ];
    String? selectedGrade;
    while (selectedGrade == null && mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: const Text('حدد صفك الدراسي'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('قبل الدخول إلى التطبيق، اختر الصف الدراسي الحالي.'),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: selectedGrade,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'الصف الدراسي',
                      border: OutlineInputBorder(),
                    ),
                    items: grades.map((grade) => DropdownMenuItem<String>(
                      value: grade,
                      child: Text(grade),
                    )).toList(),
                    onChanged: (value) => setDialogState(() => selectedGrade = value),
                  ),
                ],
              ),
              actions: [
                FilledButton(
                  onPressed: selectedGrade == null ? null : () => Navigator.pop(dialogContext),
                  child: const Text('حفظ ومتابعة'),
                ),
              ],
            ),
          ),
        ),
      );
      if (selectedGrade != null) {
        await profileRef.set({'schoolGrade': selectedGrade}, SetOptions(merge: true));
        schoolGrade = selectedGrade!;
        if (mounted) setState(() {});
      }
    }
  }

  void startCloudProfileSync() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    profileSyncSubscription?.cancel();
    profileSyncSubscription = FirebaseFirestore.instance
        .collection('profiles').doc(user.uid).snapshots().listen((snapshot) {
      if (!snapshot.exists || !mounted) return;
      final cloudTotal = (snapshot.data()?['totalSeconds'] as num?)?.toInt();
      if (cloudTotal == null || cloudTotal == totalSeconds) return;
      setState(() => totalSeconds = cloudTotal);
      persist();
    }, onError: (_) {
      if (mounted && !cloudErrorShown) {
        cloudErrorShown = true;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذرت مزامنة إجمالي المذاكرة من السحابة.')),
        );
      }
    });
  }
  Future<void> persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('baseSeconds', baseSeconds);
    await p.setInt('totalSeconds', totalSeconds);
    await p.setInt('spentPoints', spentPoints);
    await p.setInt('bonusPoints', bonusPoints);
    await p.setString('chestClaimedDay', chestClaimedDay);
    await p.setStringList('inventory', inventory);
    await p.setString('activeTheme', activeTheme);
    await p.setString('activeFrame', activeFrame);
    await p.setString('mode', mode);
    await p.setInt('customFocusSeconds', customFocusSeconds);
    await p.setInt('customBreakSeconds', customBreakSeconds);
    await p.setInt('targetSeconds', target ?? -1);
    await p.setBool('running', running);
    await p.setBool('soundOn', soundOn);
    if (startedAt == null) { await p.remove('startedAt'); } else { await p.setInt('startedAt', startedAt!); }
    await p.setString('history', jsonEncode(history));

    // Keep rewards, purchases, theme and recent session history with the
    // authenticated profile so they survive reinstalling or changing devices.
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && profileReady) {
      try {
        await FirebaseFirestore.instance.collection('profiles').doc(user.uid).set({
          'uid': user.uid,
          'username': username.toLowerCase(),
          'bonusPoints': bonusPoints,
          'spentPoints': spentPoints,
          'inventory': inventory,
          'activeTheme': activeTheme,
          'selectedFrame': activeFrame,
          'chestClaimedDay': chestClaimedDay,
          'studyHistory': history.length <= 100
              ? history
              : history.sublist(history.length - 100),
          'progressUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (_) {
        // Local progress remains saved; a later persist can retry cloud sync.
      }
    }
  }

  Future<void> restoreCloudProgress() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('profiles').doc(user.uid).get();
      if (!snapshot.exists) return;
      final data = snapshot.data() ?? <String, dynamic>{};
      if (data['bonusPoints'] is num) {
        bonusPoints = (data['bonusPoints'] as num).toInt();
      }
      if (data['spentPoints'] is num) {
        spentPoints = (data['spentPoints'] as num).toInt();
      }
      if (data['inventory'] is List) {
        inventory = (data['inventory'] as List).whereType<String>().toList();
      }
      final savedTheme = data['activeTheme'];
      if (savedTheme is String &&
          products.any((product) => product['id'] == savedTheme)) {
        activeTheme = savedTheme;
      }
      final cloudFrame = data['selectedFrame'];
      if (cloudFrame is String && profileFrames.containsKey(cloudFrame) && (cloudFrame != 'founder' || username.trim().toUpperCase() == 'YOUSEF')) activeFrame = cloudFrame;
      if (data['chestClaimedDay'] is String) {
        chestClaimedDay = data['chestClaimedDay'] as String;
      }
      if (data['studyHistory'] is List) {
        history = (data['studyHistory'] as List)
            .whereType<Map>()
            .map((entry) => Map<String, dynamic>.from(entry))
            .toList();
      }
      final p = await SharedPreferences.getInstance();
      await p.setInt('bonusPoints', bonusPoints);
      await p.setInt('spentPoints', spentPoints);
      await p.setStringList('inventory', inventory);
      await p.setString('activeTheme', activeTheme);
      await p.setString('activeFrame', activeFrame);
      await p.setString('chestClaimedDay', chestClaimedDay);
      await p.setString('history', jsonEncode(history));
      if (mounted) setState(() {});
    } catch (_) {
      // Keep the locally cached progress if cloud restore is unavailable.
    }
  }

  Future<void> playEffect(String file) async {
    if (!soundOn) return;
    // WAV cues are generated by the Android release workflow and bundled as Flutter assets.
    final assetName = file == 'level_up' ? 'levelup' : file;
    try {
      await audioPlayer.stop();
      await audioPlayer.play(AssetSource('audio/$assetName.wav'));
    } catch (_) {
      try {
        await SystemSound.play(
          file == 'complete' || file == 'challenge' || file == 'level_up'
              ? SystemSoundType.alert
              : SystemSoundType.click,
        );
      } catch (_) {}
    }
  }
  void beep() { playEffect('tap'); HapticFeedback.selectionClick(); }
  void startFeedback() { playEffect('start'); HapticFeedback.mediumImpact(); }
  void pauseFeedback() { playEffect('pause'); HapticFeedback.lightImpact(); }
  void resetFeedback() { playEffect('reset'); HapticFeedback.heavyImpact(); }
  String fmt(int v) {
    final h = v ~/ 3600, m = (v % 3600) ~/ 60, s = v % 60;
    return '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }
  Future<void> signInWithGoogle() async {
    try {
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final idToken = googleAuth.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw StateError('لم يصل Google ID token. تحقق من إعداد Web OAuth Client ID وSHA-1.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (mounted) setState(() {});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل الدخول بحساب Google')));
      try {
        await claimUsername();
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تسجيل الدخول، لكن تعذر حفظ اسم المستخدم: $error')));
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل Firebase (${error.code}): ${error.message ?? 'بدون تفاصيل'}')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل تسجيل Google: $error')));
    }
  }


  Future<void> claimUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final db = FirebaseFirestore.instance;
    final profileRef = db.collection('profiles').doc(user.uid);
    final profile = await profileRef.get();
    if (profile.exists) {
      final data = profile.data() ?? <String, dynamic>{};
      username = (data['username'] as String?) ?? 'YOUSEF';
      displayName = (data['displayName'] as String?) ?? user.displayName ?? username;
      schoolGrade = (data['schoolGrade'] as String?) ?? '';
      profilePhotoUrl = (data['photoUrl'] as String?) ?? user.photoURL;
      profileReady = true;
      if (mounted) setState(() {});
      return;
    }
    final controller = TextEditingController(text: 'YOUSEF');
    String? chosen;
    while (chosen == null && mounted) {
      final value = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('اختر اسم مستخدم فريد'),
          content: TextField(controller: controller, maxLength: 18, textDirection: TextDirection.ltr,
            decoration: const InputDecoration(hintText: 'مثال: YOUSEF_7', helperText: 'حروف إنجليزية وأرقام و _ فقط')),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('تأكيد'))],
        ),
      );
      if (value == null) break;
      final normalized = value.toLowerCase();
      if (!RegExp(r'^[a-z0-9_]{3,18}$').hasMatch(normalized)) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب 3 إلى 18 حرفًا أو رقمًا أو _')));
        continue;
      }
      try {
        await db.runTransaction((tx) async {
          final nameRef = db.collection('usernames').doc(normalized);
          final nameDoc = await tx.get(nameRef);
          if (nameDoc.exists) throw StateError('username-taken');
          tx.set(nameRef, {'uid': user.uid});
          tx.set(profileRef, {
            'uid': user.uid,
            'username': value,
            'usernameLower': normalized,
            'displayName': user.displayName ?? value,
            'schoolGrade': '',
            'photoUrl': user.photoURL,
            'createdAt': FieldValue.serverTimestamp(),
            'totalSeconds': 0,
          });
        });
        chosen = value;
        displayName = user.displayName ?? value;
        profilePhotoUrl = user.photoURL;
      } on StateError {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسم المستخدم مستخدم بالفعل. اختر اسمًا آخر.')));
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الاسم. تأكد من إعداد Firestore ثم حاول مجددًا.')));
        break;
      }
    }
    controller.dispose();
    if (chosen != null) {
      username = chosen!;
      profileReady = true;
      if (mounted) setState(() {});
    }
  }

  Future<void> saveCloudSession(int seconds) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || seconds <= 0) return;
    try {
      final db = FirebaseFirestore.instance;
      final profileRef = db.collection('profiles').doc(user.uid);
      await db.collection('study_sessions').add({
        'uid': user.uid,
        'username': username,
        'seconds': seconds,
        'createdAt': FieldValue.serverTimestamp(),
      });
      final today = DateTime.now();
      final dayKey = '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      await db.runTransaction((transaction) async {
        final profileSnapshot = await transaction.get(profileRef);
        final data = profileSnapshot.data() ?? <String, dynamic>{};
        final oldTotal = (data['totalSeconds'] as num?)?.toInt() ?? 0;
        final oldSessions = (data['sessionCount'] as num?)?.toInt() ?? 0;
        final oldLongest = (data['longestSessionSeconds'] as num?)?.toInt() ?? 0;
        transaction.set(profileRef, {
          'uid': user.uid,
          'username': username,
          'totalSeconds': oldTotal + seconds,
          'sessionCount': oldSessions + 1,
          'longestSessionSeconds': math.max(oldLongest, seconds),
          'studyDays': FieldValue.arrayUnion([dayKey]),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
    } catch (_) {
      if (mounted && !cloudErrorShown) {
        cloudErrorShown = true;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظت الجلسة على جهازك، لكن تعذرت مزامنتها سحابيًا. تحقق من إعداد Firestore.')));
      }
    }
  }

  Future<void> editProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final name = TextEditingController(text: displayName.isEmpty ? username : displayName);
    final handle = TextEditingController(text: username);
    String grade = schoolGrade;
    const grades = ['الأول الابتدائي','الثاني الابتدائي','الثالث الابتدائي','الرابع الابتدائي','الخامس الابتدائي','السادس الابتدائي','الأول الإعدادي','الثاني الإعدادي','الثالث الإعدادي','الأول الثانوي','الثاني الثانوي','الثالث الثانوي','أخرى'];
    final save = await showDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: const Text('تعديل الملف الشخصي'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, maxLength: 30, decoration: const InputDecoration(labelText: 'الاسم الظاهر')),
        TextField(controller: handle, maxLength: 18, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
        DropdownButtonFormField<String>(value: grades.contains(grade) ? grade : null, decoration: const InputDecoration(labelText: 'الصف الدراسي'), items: grades.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(), onChanged: (v) => setDialog(() => grade = v ?? '')),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
    )));
    if (save != true) { name.dispose(); handle.dispose(); return; }
    final newName = name.text.trim(), newHandle = handle.text.trim(), normalized = newHandle.toLowerCase();
    name.dispose(); handle.dispose();
    if (newName.isEmpty || !RegExp(r'^[a-z0-9_]{3,18}$').hasMatch(normalized)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسم المستخدم يجب أن يكون 3–18 حرفًا أو رقمًا أو _')));
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      final profileRef = db.collection('profiles').doc(user.uid);
      await db.runTransaction((tx) async {
        if (normalized != username.toLowerCase()) {
          final newRef = db.collection('usernames').doc(normalized);
          if ((await tx.get(newRef)).exists) throw StateError('taken');
          tx.set(newRef, {'uid': user.uid});
        }
        tx.set(profileRef, {'uid': user.uid, 'username': newHandle, 'usernameLower': normalized, 'displayName': newName, 'schoolGrade': grade, 'photoUrl': profilePhotoUrl, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
      });
      if (mounted) setState(() { username = newHandle; displayName = newName; schoolGrade = grade; });
    } on StateError {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسم المستخدم مستخدم بالفعل.')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الملف الشخصي.')));
    }
  }

  Future<void> changeProfilePhoto() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery, imageQuality: 30, maxWidth: 360, maxHeight: 360);
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      // Firestore document limit is 1 MiB; keep the raw JPEG comfortably below it.
      if (bytes.length > 500000) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('الصورة كبيرة. اختر صورة أصغر وحاول مرة أخرى.')));
        return;
      }
      final dataUrl = 'data:image/jpeg;base64,${base64Encode(bytes)}';
      await FirebaseFirestore.instance.collection('profiles').doc(user.uid).set({
        'uid': user.uid, 'photoUrl': dataUrl, 'updatedAt': FieldValue.serverTimestamp()
      }, SetOptions(merge: true));
      if (mounted) setState(() => profilePhotoUrl = dataUrl);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تغيير صورة الملف الشخصي بنجاح!')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ الصورة في Firestore: $error')));
    }
  }

  Future<void> addPasswordToCurrentAccount() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !user.isAnonymous) return;
    final pass = TextEditingController();
    final confirm = TextEditingController();
    final password = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('تفعيل حسابك القديم'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('أهلًا $username! هذا حسابك القديم. أضف كلمة مرور الآن لتسجيل الدخول لاحقًا باستخدام اسم المستخدم فقط. سيظل وقتك ونقاطك وترتيبك كما هي.'),
        const SizedBox(height: 12),
        TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
        TextField(controller: confirm, obscureText: true, decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () {
          if (pass.text.length < 6 || pass.text != confirm.text) {
            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('تأكد من تطابق كلمتي المرور وأنهما 6 أحرف على الأقل.')));
            return;
          }
          Navigator.pop(ctx, pass.text);
        }, child: const Text('حفظ كلمة المرور')),
      ],
    ));
    pass.dispose(); confirm.dispose();
    if (password == null) return;
    try {
      final credential = EmailAuthProvider.credential(email: '${username.toLowerCase()}@study-race.app', password: password);
      await user.linkWithCredential(credential);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تفعيل حسابك القديم بنجاح. يمكنك الآن تسجيل الدخول باليوزر وكلمة المرور، وبياناتك محفوظة.')));
      if (mounted) setState(() {});
    } on FirebaseAuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.code == 'credential-already-in-use' ? 'كلمة المرور أو اسم المستخدم مرتبط بحساب آخر.' : 'تعذر إضافة كلمة المرور: ${e.message ?? e.code}')));
    }
  }

  Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) setState(() {});
  }

  Future<void> buyProduct(Map<String, dynamic> product) async {
    final id = product['id'] as String;
    if (inventory.contains(id)) {
      setState(() => activeTheme = id);
      await persist();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تفعيل ' + (product['title'] as String))));
      return;
    }
    final price = product['price'] as int;
    if (availablePoints < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نقاطك غير كافية. واصل المذاكرة لجمع نقاط أكثر.')));
      return;
    }
    setState(() { spentPoints += price; inventory.add(id); activeTheme = id; });
    await persist();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('مبروك! اشتريت ' + (product['title'] as String))));
  }

  Future<void> chooseCustomDuration() async {
    final focus = TextEditingController(text: (customFocusSeconds ~/ 60).toString());
    final rest = TextEditingController(text: (customBreakSeconds ~/ 60).toString());
    String focusUnit = 'دقيقة', restUnit = 'دقيقة';
    final values = await showDialog<List<int>>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setDialog) => AlertDialog(
      title: const Text('جلسة مخصصة'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: focus, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مدة المذاكرة')),
        DropdownButtonFormField<String>(value: focusUnit, decoration: const InputDecoration(labelText: 'وحدة المذاكرة'), items: const ['ثانية','دقيقة','ساعة'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setDialog(() => focusUnit = v ?? 'دقيقة')),
        TextField(controller: rest, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'مدة الاستراحة')),
        DropdownButtonFormField<String>(value: restUnit, decoration: const InputDecoration(labelText: 'وحدة الاستراحة'), items: const ['ثانية','دقيقة','ساعة'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setDialog(() => restUnit = v ?? 'دقيقة')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')), FilledButton(onPressed: () {
        int toSeconds(String v, String u) => (int.tryParse(v) ?? 0) * (u == 'ساعة' ? 3600 : u == 'دقيقة' ? 60 : 1);
        Navigator.pop(ctx, [toSeconds(focus.text, focusUnit), toSeconds(rest.text, restUnit)]);
      }, child: const Text('حفظ'))],
    )));
    focus.dispose(); rest.dispose();
    if (values == null || values[0] < 1 || values[0] > 86400 || values[1] < 1 || values[1] > 86400) return;
    if (running) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أوقف المؤقت مؤقتًا قبل تغيير مدة الجلسة.')));
      return;
    }
    setState(() { mode = 'مخصص'; customFocusSeconds = values[0]; customBreakSeconds = values[1]; target = values[0]; });
    await persist();
  }
  void checkFocusCompletion() {
    if (!running || target == null || elapsed < target! || completingFocus) return;
    completeFocus();
  }
  Future<void> completeFocus() async {
    if (completingFocus) return;
    completingFocus = true;
    try {
      await pause();
      playEffect('complete');
      if (!mounted) return;
      setState(() => baseSeconds = 0);
      await persist();
      final parts = mode.split(' + ');
      final rest = mode == 'مخصص' ? (customBreakSeconds >= 3600 ? '${(customBreakSeconds / 3600).toStringAsFixed(1)} ساعة' : customBreakSeconds >= 60 ? '${(customBreakSeconds / 60).round()} دقيقة' : '${customBreakSeconds} ثانية') : parts.length == 2 ? '${parts[1]} دقائق' : '5 دقائق';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('أحسنت! اكتملت الجلسة 🎉'),
          content: Text('أنهيت وقت التركيز. خذ استراحة لمدة $rest ثم ابدأ جلسة جديدة.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('تمام'))],
        ),
      );
    } finally {
      completingFocus = false;
    }
  }
  void start() {
    if (running) return;
    startFeedback();
    setState(() { running = true; startedAt = DateTime.now().millisecondsSinceEpoch; });
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      checkFocusCompletion();
    });
    persist();
    scheduleFocusEndNotification();
  }
  Future<void> pause() async {
    if (!running) return;
    await sessionNotifications.cancel(focusEndNotificationId);
    pauseFeedback();
    final now = DateTime.now();
    final add = elapsed - baseSeconds;
    ticker?.cancel();
    setState(() {
      baseSeconds += add; totalSeconds += add; running = false; startedAt = null;
      if (add > 0) history.add({'date': now.toIso8601String(), 'seconds': add});
    });
    await persist();
    await saveCloudSession(add);
  }
  Future<void> reset() async {
    await sessionNotifications.cancel(focusEndNotificationId);
    if (running) await pause();
    resetFeedback();
    final parts = mode.split(' + ');
    final restoredTarget = mode == 'مخصص'
        ? customFocusSeconds
        : (parts.isNotEmpty ? (int.tryParse(parts.first) ?? 0) * 60 : 0);
    setState(() { baseSeconds = 0; target = restoredTarget > 0 ? restoredTarget : null; });
    await persist();
  }
  int periodSeconds() {
    final now = DateTime.now();
    return history.fold<int>(0, (sum, item) {
      final d = DateTime.tryParse(item['date'] as String? ?? '');
      if (d == null) return sum;
      bool include;
      if (period == 'اليوم') include = d.year == now.year && d.month == now.month && d.day == now.day;
      else if (period == 'الأسبوع') include = now.difference(d).inDays < 7 && !d.isAfter(now);
      else include = d.year == now.year && d.month == now.month;
      return sum + (include ? (item['seconds'] as num).toInt() : 0);
    }) + (running ? elapsed - baseSeconds : 0);
  }
  Widget panel({required Widget child, EdgeInsets padding = const EdgeInsets.all(18)}) => AnimatedContainer(
    duration: const Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
    child: Card(child: Padding(padding: padding, child: child)),
  );
  Widget timerPage() => ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 22), children: [
    Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(borderRadius: BorderRadius.circular(28),
      gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [ink, accent, accent.withOpacity(.82)])),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('مساحة إنجازك', style: TextStyle(color: Colors.white70, fontSize: 15)),
          IconButton(onPressed: () async { setState(() => soundOn = !soundOn); await persist(); beep(); }, icon: Icon(soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: Colors.white)),
        ]),
        const SizedBox(height: 12),
        const Text('وقت المذاكرة', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 12),
        SizedBox(
          width: 204,
          height: 204,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 194,
                height: 194,
                child: CircularProgressIndicator(
                  value: target == null ? 0 : (elapsed / target!).clamp(0.0, 1.0),
                  strokeWidth: 9,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(mint),
                ),
              ),
              Container(
                width: 174,
                height: 174,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(.08),
                  border: Border.all(color: Colors.white.withOpacity(.12)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: .96, end: 1).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        fmt(elapsed),
                        key: ValueKey(fmt(elapsed)),
                        style: const TextStyle(color: Colors.white, fontSize: 29, fontWeight: FontWeight.w900, letterSpacing: 1),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      target == null ? 'جلسة مفتوحة' : elapsed >= target! ? 'اكتمل التركيز!' : 'متبقي ${fmt(target! - elapsed)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                    if (target != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        '${((elapsed / target!) * 100).clamp(0, 100).round()}%',
                        style: const TextStyle(color: mint, fontWeight: FontWeight.w800, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: AnimatedScale(
            scale: running ? 1.0 : 1.025,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutBack,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: mint, foregroundColor: ink, padding: const EdgeInsets.symmetric(vertical: 14)),
              onPressed: running ? pause : start,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                child: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded, key: ValueKey(running)),
              ),
              label: Text(running ? 'إيقاف مؤقت' : 'ابدأ المذاكرة', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          )),
          const SizedBox(width: 10),
          IconButton.filledTonal(style: IconButton.styleFrom(backgroundColor: Colors.white24, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)), onPressed: reset, icon: const Icon(Icons.refresh_rounded)),
        ]),
      ])),
    const SizedBox(height: 12),
    SizedBox(width: double.infinity, child: FilledButton.icon(
      onPressed: openChallengeDialog,
      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFC83D), foregroundColor: ink, padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
      icon: const Icon(Icons.sports_kabaddi_rounded),
      label: const Text('تحدَّ لاعبًا الآن', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
    )),
    const SizedBox(height: 14),
    Row(children: [
      Expanded(child: panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.auto_awesome, color: violet), const SizedBox(height: 8),
        const Text('إجمالي مذاكرتك', style: TextStyle(color: Colors.black54)),
        Text(fmt(totalSeconds + (running ? elapsed - baseSeconds : 0)), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]))),
      const SizedBox(width: 10),
      Expanded(child: panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.local_fire_department, color: Color(0xFFFF9A43)), const SizedBox(height: 8),
        const Text('نظامك الحالي', style: TextStyle(color: Colors.black54)),
        Text(mode, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ]))),
    ]),
    const SizedBox(height: 10),
    const Text('اختر نظام المذاكرة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ink)),
    const SizedBox(height: 9),
    Wrap(spacing: 8, runSpacing: 8, children: modes.map((m) => ChoiceChip(label: Text(m), selected: mode == m, onSelected: running ? null : (_) async {
      beep();
      if (m == 'مخصص') { await chooseCustomDuration(); return; }
      setState(() { mode = m; final parts = m.split(' + '); target = parts.length == 2 ? int.parse(parts[0]) * 60 : null; });
      await persist();
    })).toList()),
    const SizedBox(height: 12),
    panel(child: Row(children: [Icon(Icons.stars_rounded, color: accent), const SizedBox(width: 10), Expanded(child: Text('رصيدك: $availablePoints نقطة', style: const TextStyle(fontWeight: FontWeight.bold)))])),
    const SizedBox(height: 10),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.flag_rounded, color: violet),
        const SizedBox(width: 9),
        const Expanded(child: Text('مهمة اليوم', style: TextStyle(fontWeight: FontWeight.bold))),
        Text('${(todaySeconds ~/ 60).clamp(0, 60)}/60 دقيقة', style: const TextStyle(fontWeight: FontWeight.w800, color: violet)),
      ]),
      const SizedBox(height: 8),
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: (todaySeconds / 3600).clamp(0.0, 1.0),
          minHeight: 10,
          backgroundColor: const Color(0xFFEDE9FF),
          color: mint,
        ),
      ),
      const SizedBox(height: 7),
      Text(
        todaySeconds >= 3600
            ? 'اكتمل هدف الساعة! استمر على وتيرتك 👏'
            : 'باقي ${fmt(3600 - todaySeconds)} لإكمال هدف الساعة.',
        style: const TextStyle(color: Colors.black54, fontSize: 12),
      ),
    ])),
    const SizedBox(height: 10),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFF8A3D), size: 30),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('سلسلة الاستمرارية', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(currentStudyStreak == 0
              ? 'ابدأ جلسة اليوم لتبدأ سلسلتك!'
              : '$currentStudyStreak أيام متواصلة من المذاكرة 🔥',
            style: const TextStyle(color: Colors.black54, fontSize: 12)),
        ])),
        Text('$currentStudyStreak', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFFE67E22))),
      ]),
      const SizedBox(height: 10),
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LinearProgressIndicator(
          value: (currentStudyStreak / (currentStudyStreak < 3 ? 3 : currentStudyStreak < 7 ? 7 : currentStudyStreak < 14 ? 14 : currentStudyStreak < 30 ? 30 : currentStudyStreak < 60 ? 60 : 100)).clamp(0.0, 1.0),
          minHeight: 8,
          backgroundColor: const Color(0xFFFFE9D8),
          color: const Color(0xFFFF8A3D),
        ),
      ),
      const SizedBox(height: 6),
      Text(
        currentStudyStreak >= 100
            ? 'إنجاز استثنائي! وصلت إلى 100 يوم متواصل 🏆'
            : 'الهدف التالي: ${currentStudyStreak < 3 ? 3 : currentStudyStreak < 7 ? 7 : currentStudyStreak < 14 ? 14 : currentStudyStreak < 30 ? 30 : currentStudyStreak < 60 ? 60 : 100} أيام',
        style: const TextStyle(color: Colors.black54, fontSize: 11),
      ),
    ])),
    const SizedBox(height: 10),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.card_giftcard_rounded, color: Color(0xFFE6A700)),
        const SizedBox(width: 9),
        const Expanded(child: Text('صندوق المكافأة اليومية', style: TextStyle(fontWeight: FontWeight.bold))),
        Text(chestClaimedDay == dayKey(DateTime.now()) ? 'تم الاستلام' : '+20 نقطة',
          style: const TextStyle(color: violet, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 7),
      Text(dailyChestReady
          ? 'أكملت ساعة مذاكرة وجلستين اليوم. مكافأتك جاهزة!'
          : 'ذاكر ساعة كاملة على جلستين أو أكثر لفتح المكافأة.',
        style: const TextStyle(color: Colors.black54, fontSize: 12)),
      const SizedBox(height: 9),
      SizedBox(width: double.infinity, child: FilledButton.icon(
        onPressed: dailyChestReady && chestClaimedDay != dayKey(DateTime.now()) ? claimDailyChest : null,
        icon: const Icon(Icons.redeem_rounded),
        label: Text(chestClaimedDay == dayKey(DateTime.now()) ? 'استلمت مكافأة اليوم' : 'استلام 20 نقطة'),
      )),
    ])),
    const SizedBox(height: 10),
    panel(child: const Row(children: [Icon(Icons.save_outlined, color: violet), SizedBox(width: 10), Expanded(child: Text('يُحفظ وقتك على هذا الجهاز تلقائيًا، حتى بعد إغلاق التطبيق.'))])),
  ]);

  Widget leaderboard() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return ListView(padding: const EdgeInsets.all(18), children: [
        const Text('المتصدرون', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 12),
        panel(child: Column(children: [
          const Icon(Icons.groups_2_outlined, size: 42, color: violet),
          const SizedBox(height: 8),
          const Text('سجّل الدخول للمنافسة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const Text('بعد تسجيل الدخول واختيار اسم مستخدم، ستظهر جلساتك في لوحة المتصدرين المشتركة.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 10),
          FilledButton(onPressed: () => setState(() => tab = 4), child: const Text('الذهاب إلى حسابي')),
        ])),
      ]);
    }
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('المتصدرون', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
      const Text('ترتيب مشترك حسب وقت المذاكرة المسجل', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 14),
      SegmentedButton<String>(segments: const [
        ButtonSegment(value: 'اليوم', label: Text('اليوم')),
        ButtonSegment(value: 'الأسبوع', label: Text('الأسبوع')),
        ButtonSegment(value: 'الشهر', label: Text('الشهر')),
      ], selected: {period}, onSelectionChanged: (v) { beep(); setState(() { period = v.first; previousRank = null; }); }),
      const SizedBox(height: 12),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('study_sessions').orderBy('createdAt', descending: true).limit(500).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return panel(child: const Text('تعذر تحميل المتصدرين. تأكد من إعداد Firestore وقواعد الأمان.', textAlign: TextAlign.center));
          if (!snapshot.hasData) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
          final now = DateTime.now();
          final totals = <String, Map<String, dynamic>>{};
          for (final doc in snapshot.data!.docs) {
            final data = doc.data();
            final stamp = data['createdAt'];
            if (stamp is! Timestamp) continue;
            final date = stamp.toDate();
            final include = period == 'اليوم'
              ? date.year == now.year && date.month == now.month && date.day == now.day
              : period == 'الأسبوع'
                ? !date.isAfter(now) && now.difference(date).inDays < 7
                : date.year == now.year && date.month == now.month;
            if (!include) continue;
            final uid = data['uid'] as String? ?? '';
            if (uid.isEmpty) continue;
            final row = totals.putIfAbsent(uid, () => {'uid': uid, 'username': data['username'] ?? 'مستخدم', 'seconds': 0});
            row['seconds'] = (row['seconds'] as int) + ((data['seconds'] as num?)?.toInt() ?? 0);
          }
          if (running && startedAt != null) {
            final began = DateTime.fromMillisecondsSinceEpoch(startedAt!);
            final inPeriod = period == 'اليوم'
              ? began.year == now.year && began.month == now.month && began.day == now.day
              : period == 'الأسبوع'
                ? !began.isAfter(now) && now.difference(began).inDays < 7
                : began.year == now.year && began.month == now.month;
            if (inPeriod) {
              final live = elapsed - baseSeconds;
              final row = totals.putIfAbsent(user.uid, () => {'uid': user.uid, 'username': username, 'seconds': 0});
              row['seconds'] = (row['seconds'] as int) + live;
            }
          }
          final rows = totals.values.toList()..sort((a,b) => (b['seconds'] as int).compareTo(a['seconds'] as int));
          final myIndex = rows.indexWhere((e) => e['uid'] == user.uid);
          final rank = myIndex < 0 ? null : myIndex + 1;
          if (rows.isEmpty) return panel(child: const Text('لا توجد جلسات مسجلة في هذه الفترة بعد. ابدأ أول جلسة!', textAlign: TextAlign.center));
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('profiles').snapshots(),
            builder: (context, profileSnapshot) {
              final lifetimePoints = <String, int>{};
              if (profileSnapshot.hasData) {
                for (final profileDoc in profileSnapshot.data!.docs) {
                  final lifetimeSeconds = (profileDoc.data()['totalSeconds'] as num?)?.toInt() ?? 0;
                  lifetimePoints[profileDoc.id] = lifetimeSeconds ~/ 600;
                }
              }
              if (rank != null && previousRank != null && rank < previousRank! && profileSnapshot.hasData) {
                final crossed = rows.skip(rank).take(previousRank! - rank).map((row) {
                  final uid = row['uid'] as String? ?? '';
                  final matches = profileSnapshot.data!.docs.where((doc) => doc.id == uid).toList();
                  final profile = matches.isEmpty ? null : matches.first.data();
                  final name = (profile?['displayName'] as String?)?.trim();
                  return (name != null && name.isNotEmpty) ? name : (profile?['username'] as String? ?? 'لاعب');
                }).toList();
                final crossedNames = crossed.isEmpty ? 'منافسًا' : crossed.join(' و ');
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      duration: const Duration(seconds: 5),
                      behavior: SnackBarBehavior.floating,
                      content: Text('🎉 مبروك! تخطّيت $crossedNames وأصبحت المركز رقم $rank 🏆'),
                    ));
                    beep();
                  }
                });
              }
              if (rank != null) previousRank = rank;
              return Column(children: [
                if (rank != null) panel(child: Text('ترتيبك الحالي: المركز $rank', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
                ...List.generate(rows.length, (i) {
                  final row = rows[i];
                  final place = i + 1;
                  final medal = place == 1 ? '🥇' : place == 2 ? '🥈' : place == 3 ? '🥉' : '$place.';
                  final mine = row['uid'] == user.uid;
                  final uid = row['uid'] as String;
                  final playerLevel = levelForPoints(lifetimePoints[uid] ?? ((row['seconds'] as int) ~/ 600));
                  Map<String, dynamic> profileData = <String, dynamic>{};
                  for (final profileDoc in profileSnapshot.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
                    if (profileDoc.id == uid) {
                      profileData = profileDoc.data();
                      break;
                    }
                  }
                  final badges = achievementBadges(profileData).take(3).toList();
                  final photo = profileData['photoUrl'] as String?;
                  final shownName = (profileData['displayName'] as String?)?.trim();
                  final gold = place == 1;
                  return AnimatedSwitcher(
                    key: ValueKey('leaderboard-slot-$place'),
                    duration: const Duration(milliseconds: 720),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, animation) => SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0, 0.85), end: Offset.zero).animate(animation),
                      child: FadeTransition(opacity: animation, child: child),
                    ),
                    child: Card(
                      key: ValueKey<String>(uid),
                      color: gold ? const Color(0xFFFFF4CF) : Colors.white,
                      elevation: gold ? 2 : 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                        side: BorderSide(color: gold ? const Color(0xFFE6B82E) : Colors.transparent, width: gold ? 2 : 0),
                      ),
                      child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
                    profileFrameWidget(profileData['selectedFrame'] as String? ?? 'none', 25, CircleAvatar(radius: 25, backgroundColor: gold ? const Color(0xFFFFD75E) : const Color(0xFFEDE9FF), backgroundImage: profileImageProvider(photo), child: photo == null || photo.isEmpty ? Icon(Icons.person, color: gold ? const Color(0xFF8A5A00) : violet) : null)),
                    const SizedBox(width: 10),
                    SizedBox(width: 34, child: Text(medal, style: TextStyle(fontSize: gold ? 24 : 20, fontWeight: FontWeight.bold, color: gold ? const Color(0xFF9A6800) : ink))),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(shownName == null || shownName.isEmpty ? '${row['username']}' : shownName, style: TextStyle(fontWeight: FontWeight.bold, color: gold ? const Color(0xFF805400) : mine ? violet : ink)),
                      Text('@${row['username']}${mine && username.toUpperCase() == 'YOUSEF' ? ' 🔨' : ''}', style: const TextStyle(fontSize: 11, color: Colors.black54)),
                      if ((profileData['schoolGrade'] as String? ?? '').isNotEmpty) Text(profileData['schoolGrade'] as String, style: const TextStyle(fontSize: 11, color: violet)),
                      Text('المستوى $playerLevel • ${titleForLevel(playerLevel)}', style: TextStyle(fontSize: 11, color: mine ? violet : Colors.black54)),
                      if (badges.isNotEmpty) Wrap(spacing: 4, runSpacing: 2, children: badges.map((badge) => Text(badge, style: const TextStyle(fontSize: 10, color: Colors.black54))).toList()),
                    ])),
                    Text(fmt(row['seconds'] as int), style: TextStyle(fontWeight: FontWeight.bold, color: gold ? const Color(0xFF805400) : ink)),
                  ]))),
                  );
                }),
              ]);
            },
          );
        },
      ),
    ]);
  }
  Widget systems() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('أنظمة المذاكرة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: ink)),
    const SizedBox(height: 12),
    ...modes.map((m) => panel(child: ListTile(contentPadding: EdgeInsets.zero,
      leading: const CircleAvatar(backgroundColor: Color(0xFFEDE9FF), child: Icon(Icons.timer_outlined, color: violet)),
      title: Text(m, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(m == 'مخصص' ? 'اختر مدة التركيز بنفسك' : 'تركيز لمدة ' + m.split(' + ')[0] + ' دقيقة، ثم استراحة مقترحة'),
      trailing: const Icon(Icons.chevron_left),
      onTap: () async { beep(); if (m == 'مخصص') { await chooseCustomDuration(); setState(() => tab = 0); return; } setState(() { mode = m; final p = m.split(' + '); target = p.length == 2 ? int.parse(p[0]) * 60 : null; tab = 0; }); await persist(); },
    ))),
    const SizedBox(height: 18),
    const SizedBox(height: 8),
    const Text('تحديات اللاعبين', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    const SizedBox(height: 8),
    SizedBox(width: double.infinity, child: FilledButton.icon(
      onPressed: openChallengeDialog,
      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFC83D), foregroundColor: ink, padding: const EdgeInsets.symmetric(vertical: 15)),
      icon: const Icon(Icons.sports_kabaddi_rounded),
      label: const Text('ابدأ تحديًا جديدًا', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
    )),
    const SizedBox(height: 8),
    if (FirebaseAuth.instance.currentUser == null)
      panel(child: const Text('سجّل الدخول لإرسال واستقبال التحديات.'))
    else
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('challenges').where('members', arrayContains: FirebaseAuth.instance.currentUser!.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return panel(child: const Text('تعذر تحميل التحديات. تحقق من قواعد Firestore.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final sortedDocs = snapshot.data!.docs.toList()
            ..sort((a, b) => ((b.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0).compareTo((a.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
          final seenGroups = <String>{};
          final docs = sortedDocs.where((doc) {
            final groupId = doc.data()['groupId'] as String?;
            return groupId == null || seenGroups.add(groupId);
          }).toList();
          if (docs.isEmpty) return panel(child: const Text('لا توجد تحديات بعد. أرسل أول دعوة!'));
          final uid = FirebaseAuth.instance.currentUser!.uid;
          final pendingCount = docs.where((d) => d.data()['status'] == 'pending').length;
          final acceptedCount = docs.where((d) => d.data()['status'] == 'accepted').length;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: panel(child: Column(children: [
                const Icon(Icons.hourglass_top_rounded, color: Color(0xFFB7791F)),
                const SizedBox(height: 4),
                Text('$pendingCount', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const Text('معلّق', style: TextStyle(fontSize: 12, color: Colors.black54)),
              ]))),
              const SizedBox(width: 8),
              Expanded(child: panel(child: Column(children: [
                const Icon(Icons.flag_rounded, color: violet),
                const SizedBox(height: 4),
                Text('${docs.length}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const Text('كل التحديات', style: TextStyle(fontSize: 12, color: Colors.black54)),
              ]))),
              const SizedBox(width: 8),
              Expanded(child: panel(child: Column(children: [
                const Icon(Icons.check_circle_rounded, color: Colors.green),
                const SizedBox(height: 4),
                Text('$acceptedCount', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const Text('مقبول', style: TextStyle(fontSize: 12, color: Colors.black54)),
              ]))),
            ]),
            const SizedBox(height: 4),
            ...docs.map((doc) {
            final data = doc.data();
            final incoming = data['toUid'] == uid;
            final fromName = data['fromName'] as String? ?? 'لاعب';
            final toName = data['toName'] as String? ?? 'لاعب';
            final fromPhoto = data['fromPhotoUrl'] as String?;
            final toPhoto = data['toPhotoUrl'] as String?;
            final status = data['status'] as String? ?? 'pending';
            final hours = (data['durationHours'] as num?)?.toInt() ?? 24;
            Widget player(String name, String? photo) => Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 7),
              CircleAvatar(radius: 25, backgroundColor: const Color(0xFFEDE9FF), backgroundImage: profileImageProvider(photo), child: photo == null || photo.isEmpty ? const Icon(Icons.person, color: violet) : null),
            ]));
            return TweenAnimationBuilder<double>(
              key: ValueKey('challenge-${doc.id}'),
              tween: Tween<double>(begin: 0.94, end: 1),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (context, scale, child) => Opacity(
                opacity: scale.clamp(0.0, 1.0),
                child: Transform.scale(scale: scale, child: child),
              ),
              child: panel(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                player(fromName, fromPhoto),
                const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('⚔️', style: TextStyle(fontSize: 27))),
                player(toName, toPhoto),
              ]),
              if ((data['groupId'] as String?)?.isNotEmpty == true)
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance.collection('challenge_groups').doc(data['groupId'] as String).snapshots(),
                  builder: (context, groupSnapshot) {
                    final group = groupSnapshot.data?.data();
                    final players = (group?['players'] as List?)?.whereType<Map>().toList() ?? <Map>[];
                    final joined = (group?['joinedUids'] as List?)?.whereType<String>().toSet() ?? <String>{};
                    if (players.isEmpty) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Text('أعضاء غرفة التحدي', style: TextStyle(fontWeight: FontWeight.w900)),
                        const SizedBox(height: 10),
                        Wrap(spacing: 12, runSpacing: 12, alignment: WrapAlignment.center,
                          children: players.map((raw) {
                            final p = Map<String, dynamic>.from(raw);
                            final playerUid = p['uid'] as String? ?? '';
                            final isJoined = joined.contains(playerUid);
                            final photo = p['photoUrl'] as String?;
                            return AnimatedOpacity(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOut,
                              opacity: isJoined ? 1 : .42,
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Stack(children: [
                                  profileFrameWidget(p['selectedFrame'] as String? ?? 'none', 27, CircleAvatar(radius: 27, backgroundColor: const Color(0xFFEDE9FF),
                                    backgroundImage: profileImageProvider(photo),
                                    child: photo == null || photo.isEmpty ? const Icon(Icons.person, color: violet) : null)),
                                  if (isJoined) const Positioned(right: -1, bottom: -1,
                                    child: Icon(Icons.check_circle, color: Colors.green, size: 19)),
                                ]),
                                const SizedBox(height: 4),
                                Text(p['name'] as String? ?? 'لاعب', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                Text(isJoined ? 'انضم' : 'بانتظار الانضمام',
                                  style: TextStyle(fontSize: 10, color: isJoined ? Colors.green : Colors.black45)),
                              ]),
                            );
                          }).toList()),
                      ]),
                    );
                  },
                ),
              const SizedBox(height: 12),
              Center(child: Text(hours == 1 ? 'مدة التحدي: ساعة واحدة' : hours == 24 ? 'مدة التحدي: يوم واحد' : 'مدة التحدي: أسبوع', style: const TextStyle(color: Colors.black54))),
              const SizedBox(height: 6),
              Center(child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: status == 'accepted' ? Colors.green.withOpacity(.10) : status == 'pending' ? const Color(0xFFFFC83D).withOpacity(.18) : Colors.grey.withOpacity(.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status == 'pending' ? (incoming ? '📩 تحدٍ وارد — بانتظار ردك' : '📤 دعوة مرسلة — بانتظار الرد') : status == 'accepted' ? '✅ تم قبول التحدي' : status == 'declined' ? 'تم رفض التحدي' : status == 'cancelled' ? 'تم إلغاء طلب التحدي' : status,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              )),
              if (data['createdAt'] is Timestamp) ...[
                const SizedBox(height: 7),
                Center(child: Text(
                  'تاريخ الدعوة: ${(data['createdAt'] as Timestamp).toDate().day}/${(data['createdAt'] as Timestamp).toDate().month}/${(data['createdAt'] as Timestamp).toDate().year}',
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                )),
              ],
              if (incoming && status == 'pending') Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton(onPressed: () => answerChallenge(doc.id, 'declined'), child: const Text('رفض')),
                const SizedBox(width: 8),
                FilledButton.icon(onPressed: () => answerChallenge(doc.id, 'accepted'), icon: const Icon(Icons.check_rounded), label: const Text('قبول التحدي')),
              ]),
              if (!incoming && status == 'pending') Align(
                alignment: Alignment.center,
                child: TextButton.icon(
                  onPressed: () => answerChallenge(doc.id, 'cancelled'),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('إلغاء طلب التحدي'),
                  style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                ),
              ),
            ])),
            );
          }),
          ]);
        },
      ),
  ]);
  Widget shop() {
    final current = currentLevel;
    final nextPoints = current < 100 ? pointsForLevel(current + 1) : null;
    final currentPoints = pointsForLevel(current);
    final progress = nextPoints == null ? 1.0 : ((points - currentPoints) / (nextPoints - currentPoints)).clamp(0.0, 1.0);
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('ألقابك', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
      const SizedBox(height: 6),
      const Text('اجمع نقاط المذاكرة وافتح الألقاب تلقائيًا من الأدنى إلى الأعلى.', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 14),
      panel(child: Column(children: [
        Icon(Icons.workspace_premium_rounded, size: 48, color: accent),
        const SizedBox(height: 8),
        const Text('مستواك ولقبك الحالي', style: TextStyle(color: Colors.black54)),
        Text('المستوى $current • $currentTitle', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 8),
        Text('$points نقطة', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        LinearProgressIndicator(value: progress, minHeight: 9, borderRadius: BorderRadius.circular(20), color: accent, backgroundColor: accent.withOpacity(.12)),
        const SizedBox(height: 8),
        Text(nextPoints == null ? 'وصلت لأعلى لقب! تستحق التهنئة 🏆' : 'باقي ${nextPoints - points} نقطة للقب التالي'),
      ])),
      const SizedBox(height: 18),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('متجر الإطارات', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: ink)),
        Text('الرصيد المتاح: $availablePoints ⭐', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
      ]),
      const SizedBox(height: 5),
      const Text('اشترِ إطارك بالنقاط التي تجمعها من جلسات المذاكرة، ثم استخدمه على صورتك الشخصية.', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 10),
      GridView.count(
        crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .88,
        children: profileFrames.entries.where((entry) => entry.key != 'none' && (entry.key != 'founder' || username.trim().toUpperCase() == 'YOUSEF')).map((entry) {
          final id = entry.key;
          final owned = inventory.contains(id) || !profileFramePrices.containsKey(id);
          final price = profileFramePrices[id] ?? 0;
          return panel(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            _framePreview(id, 28),
            const SizedBox(height: 7),
            Text(entry.value['name'] as String, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            const SizedBox(height: 4),
            Text(owned ? 'مملوك ✓' : '$price نقطة', style: TextStyle(color: owned ? Colors.green : accent, fontWeight: FontWeight.w700, fontSize: 12)),
            const SizedBox(height: 5),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () => buyProfileFrame(id),
              child: Text(activeFrame == id ? 'مفعّل' : owned ? 'تفعيل' : 'شراء'),
            )),
          ]));
        }).toList(),
      ),
      const SizedBox(height: 18),
      const Text('سُلّم الألقاب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: ink)),
      const SizedBox(height: 8),
      ...List.generate(100, (i) {
        final levelNumber = i + 1;
        final requiredPoints = pointsForLevel(levelNumber);
        final unlocked = current >= levelNumber;
        final isCurrent = levelNumber == current;
        return panel(child: Row(children: [
          CircleAvatar(
            backgroundColor: unlocked ? accent.withOpacity(.13) : Colors.black.withOpacity(.05),
            child: Text('$levelNumber', style: TextStyle(fontWeight: FontWeight.bold, color: unlocked ? accent : Colors.grey)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('المستوى $levelNumber • ${titleForLevel(levelNumber)}', style: TextStyle(fontWeight: FontWeight.bold, color: unlocked ? ink : Colors.black54)),
            Text('$requiredPoints نقطة', style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ])),
          Icon(unlocked ? (isCurrent ? Icons.workspace_premium : Icons.check_circle) : Icons.lock_outline,
            color: unlocked ? accent : Colors.grey),
        ]));
      }),
    ]);
  }

  static const profileFramePrices = <String, int>{
    'gold': 35, 'violet': 50, 'mint': 65, 'fire': 80,
    'strawberry': 90, 'watermelon': 95, 'orange': 100, 'cherry': 110,
    'forest': 125, 'flower': 135, 'ice': 150, 'bat': 165,
    'lightning': 185, 'galaxy': 220, 'cosmic': 260, 'ocean': 300,
    'sunset': 340, 'aurora': 390, 'carbon': 440, 'rose': 490,
    'sapphire': 560, 'emerald': 640, 'royal': 750, 'founder': 1500,
  };
  static const profileFrames = <String, Map<String, dynamic>>{
    'none': {'name': 'بدون إطار', 'colors': <int>[]},
    'gold': {'name': 'ذهبي كلاسيكي', 'colors': <int>[0xFFFFD54F, 0xFFFF8F00]},
    'violet': {'name': 'ملكي بنفسجي', 'colors': <int>[0xFFB388FF, 0xFF651FFF]},
    'mint': {'name': 'نعناع هادئ', 'colors': <int>[0xFF80CBC4, 0xFF00897B]},
    'fire': {'name': 'وهج ناري', 'colors': <int>[0xFFFF8A65, 0xFFD84315]},
    'founder': {'name': 'إصدار المؤسس', 'colors': <int>[0xFFFFF176, 0xFFFFB300, 0xFF8D5A00]},
    'bat': {'name': 'ليل داكن', 'colors': <int>[0xFF263238, 0xFF000000]},
    'strawberry': {'name': 'وردي ناعم', 'colors': <int>[0xFFFF8A80, 0xFFD50000]},
    'watermelon': {'name': 'أخضر استوائي', 'colors': <int>[0xFFB2FF59, 0xFF00897B]},
    'orange': {'name': 'شروق برتقالي', 'colors': <int>[0xFFFFCC80, 0xFFEF6C00]},
    'cherry': {'name': 'كرزي', 'colors': <int>[0xFFFF5252, 0xFF880E4F]},
    'forest': {'name': 'غابة زمردية', 'colors': <int>[0xFFA5D6A7, 0xFF1B5E20]},
    'flower': {'name': 'حديقة وردية', 'colors': <int>[0xFFF8BBD0, 0xFFAD1457]},
    'galaxy': {'name': 'مجرة بنفسجية', 'colors': <int>[0xFF7E57C2, 0xFF1A237E]},
    'ice': {'name': 'جليد أزرق', 'colors': <int>[0xFFB3E5FC, 0xFF0277BD]},
    'lightning': {'name': 'وميض ذهبي', 'colors': <int>[0xFFFFF176, 0xFFFF6F00]},
    'cosmic': {'name': 'فضاء كوني', 'colors': <int>[0xFF80DEEA, 0xFF4527A0]},
    'ocean': {'name': 'أعماق المحيط', 'colors': <int>[0xFFB3E5FC, 0xFF0288D1, 0xFF01579B]},
    'sunset': {'name': 'غروب دافئ', 'colors': <int>[0xFFFFCCBC, 0xFFFF7043, 0xFFAD1457]},
    'aurora': {'name': 'الشفق القطبي', 'colors': <int>[0xFFB2DFDB, 0xFF26A69A, 0xFF512DA8]},
    'royal': {'name': 'تاج ملكي', 'colors': <int>[0xFFEDE7F6, 0xFF5E35B1, 0xFFFFD54F]},
    'carbon': {'name': 'كربون فاخر', 'colors': <int>[0xFFB0BEC5, 0xFF455A64, 0xFF102027]},
    'sapphire': {'name': 'ياقوت أزرق', 'colors': <int>[0xFFBBDEFB, 0xFF2962FF, 0xFF0D47A1]},
    'emerald': {'name': 'زمرد أخضر', 'colors': <int>[0xFFC8E6C9, 0xFF00A86B, 0xFF004D40]},
    'rose': {'name': 'وردة ملكية', 'colors': <int>[0xFFF8BBD0, 0xFFD81B60, 0xFF6A1B4D]},
  };

  Future<void> buyProfileFrame(String id) async {
    final frame = profileFrames[id];
    if (frame == null) return;
    if (id == 'founder' && username.trim().toUpperCase() != 'YOUSEF') return;
    final price = profileFramePrices[id] ?? 0;
    if (!inventory.contains(id) && availablePoints < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نقاطك غير كافية لشراء هذا الإطار. واصل المذاكرة!')));
      return;
    }
    if (!inventory.contains(id)) {
      setState(() { spentPoints += price; inventory.add(id); activeFrame = id; });
    } else {
      setState(() => activeFrame = id);
    }
    await persist();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تفعيل ' + (frame['name'] as String))));
  }

  Future<void> chooseProfileFrame() async {
    final selected = await showModalBottomSheet<String>(
      context: context, backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(18),
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('إطارات الصورة الشخصية', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...profileFrames.entries.where((entry) => (entry.key == 'none' || inventory.contains(entry.key) || !profileFramePrices.containsKey(entry.key)) && (entry.key != 'founder' || username.trim().toUpperCase() == 'YOUSEF')).map((entry) => ListTile(
            leading: _framePreview(entry.key, 22),
            title: Text(entry.value['name'] as String),
            trailing: activeFrame == entry.key ? const Icon(Icons.check_circle, color: violet) : null,
            onTap: () => Navigator.pop(ctx, entry.key),
          )),
        ]),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() => activeFrame = selected);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('activeFrame', selected);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('profiles').doc(user.uid)
          .set({'uid': user.uid, 'selectedFrame': selected}, SetOptions(merge: true));
    }
  }

  Widget _frameArtwork(String id, double radius, Widget child) =>
      profileFrameWidget(id, radius, child);

  Widget _framePreview(String id, double radius) {
    return _frameArtwork(id, radius, CircleAvatar(radius: radius, backgroundColor: const Color(0xFFEDE9FF),
      child: Icon(Icons.person, color: violet, size: radius * 1.2)));
  }

  Widget profile() {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(padding: const EdgeInsets.all(18), children: [
    panel(child: Column(children: [
      Stack(alignment: Alignment.bottomRight, children: [GestureDetector(onTap: user == null ? null : changeProfilePhoto, child: _frameArtwork(activeFrame, 44, CircleAvatar(radius: 44, backgroundColor: accent.withOpacity(.13), backgroundImage: profileImageProvider(profilePhotoUrl ?? user?.photoURL), child: (profilePhotoUrl ?? user?.photoURL) == null ? Icon(Icons.person, size: 48, color: accent) : null))), if (user != null) Positioned(bottom: 0, right: 0, child: const CircleAvatar(radius: 15, backgroundColor: violet, child: Icon(Icons.camera_alt, size: 16, color: Colors.white)))]),
      const SizedBox(height: 12),
      Text(displayName.isEmpty ? (user?.displayName ?? username) : displayName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      Text('@$username${username.toUpperCase() == 'YOUSEF' ? ' 🔨' : ''}', style: const TextStyle(color: Colors.black54)),
       if (username.trim().toUpperCase() == 'YOUSEF') const Padding(padding: EdgeInsets.only(top: 4), child: Chip(avatar: Icon(Icons.workspace_premium_rounded, color: Color(0xFF8D5A00), size: 18), label: Text('مؤسس STUDY-RACE'), backgroundColor: Color(0xFFFFF1B8))),
      if (schoolGrade.isNotEmpty) Text(schoolGrade, style: const TextStyle(color: violet, fontWeight: FontWeight.bold)),
      Text('المستوى $currentLevel • $currentTitle', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
      if (user != null) TextButton.icon(onPressed: editProfile, icon: const Icon(Icons.edit), label: const Text('تعديل الملف الشخصي')),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        Column(children: [Text('$points', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('النقاط')]),
        Column(children: [Text(fmt(totalSeconds + (running ? elapsed - baseSeconds : 0)), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Text('إجمالي المذاكرة')]),
        Column(children: [Text(history.length.toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('جلسة')]),
      ]),
    ])),
    const SizedBox(height: 12),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('إنجازاتك', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
       const SizedBox(height: 8),
       SizedBox(width: double.infinity, child: OutlinedButton.icon(onPressed: chooseProfileFrame, icon: const Icon(Icons.workspace_premium_outlined), label: const Text('اختيار إطار الصورة الشخصية'))),
      const SizedBox(height: 8),
      ...achievementBadges({
        'sessionCount': history.length,
        'totalSeconds': totalSeconds + (running ? elapsed - baseSeconds : 0),
        'longestSessionSeconds': history.fold<int>(0, (best, entry) => math.max(best, (entry['seconds'] as num?)?.toInt() ?? 0)),
        'studyDays': history.map((entry) {
          final date = DateTime.tryParse(entry['date'] as String? ?? '');
          return date == null ? '' : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        }).where((key) => key.isNotEmpty).toSet().toList(),
      }).map((badge) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(badge))),
      if (achievementBadges({
        'sessionCount': history.length,
        'totalSeconds': totalSeconds,
        'longestSessionSeconds': history.fold<int>(0, (best, entry) => math.max(best, (entry['seconds'] as num?)?.toInt() ?? 0)),
        'studyDays': history.map((entry) {
          final date = DateTime.tryParse(entry['date'] as String? ?? '');
          return date == null ? '' : '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
        }).where((key) => key.isNotEmpty).toSet().toList(),
      }).isEmpty) const Text('ابدأ جلسات المذاكرة لفتح إنجازاتك!'),
      const Divider(),
      const Text('إنجازات التحديات', style: TextStyle(fontWeight: FontWeight.bold)),
      const Text('🥇 أول فوز • 🏆 5 انتصارات • 👑 10 انتصارات', style: TextStyle(color: Colors.black54, fontSize: 12)),
      const Text('ستُفعّل عند إضافة نظام التحديات بين اللاعبين.', style: TextStyle(color: Colors.black54, fontSize: 11)),
    ])),
    const SizedBox(height: 12),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('حسابك', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 8),
      if (user == null) ...[
        const Text('أنشئ ملفك باسم وصورة واسم مستخدم للمشاركة في لوحة المتصدرين.', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: signInWithGoogle,
          icon: const Icon(Icons.login),
          label: const Text('إنشاء حساب'),
        )),
      ] else ...[
        Text(displayName.isNotEmpty ? displayName : (user.displayName ?? 'تم تسجيل الدخول'), style: const TextStyle(fontWeight: FontWeight.w600)),
        Text('@$username', style: const TextStyle(color: Colors.black54)),
        if (user.isAnonymous) ...[
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(
            onPressed: addPasswordToCurrentAccount,
            icon: const Icon(Icons.lock_outline),
            label: const Text('إضافة كلمة مرور لحسابي الحالي'),
          )),
        ],
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          onPressed: signOut,
          icon: const Icon(Icons.logout),
          label: const Text('تسجيل الخروج'),
        )),
      ],
    ])),
    const SizedBox(height: 12),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('آخر جلسات المذاكرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 8),
      if (history.isEmpty) const Text('لا توجد جلسات مسجلة بعد.', style: TextStyle(color: Colors.black54)),
      ...history.reversed.take(8).map((entry) {
        final date = DateTime.tryParse(entry['date'] as String? ?? '');
        final label = date == null ? 'جلسة مذاكرة' : date.day.toString() + '/' + date.month.toString() + '/' + date.year.toString();
        return ListTile(dense: true, contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.history, color: violet),
          title: Text(label),
          trailing: Text(fmt((entry['seconds'] as num?)?.toInt() ?? 0), style: const TextStyle(fontWeight: FontWeight.bold)),
        );
      }),
    ])),
  ]);
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      persist();
    } else if (state == AppLifecycleState.resumed) {
      checkFocusCompletion();
      if (mounted) setState(() {});
    }
  }
  @override
  void dispose() { profileSyncSubscription?.cancel(); challengeGroupsSubscription?.cancel(); ticker?.cancel(); WidgetsBinding.instance.removeObserver(this); audioPlayer.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final pages = [timerPage(), leaderboard(), systems(), shop(), profile()];
    return Scaffold(
      appBar: AppBar(
        title: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.bolt_rounded, color: violet), SizedBox(width: 6), Text('STUDY RACE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5))]),
        centerTitle: true,
        actions: [IconButton(tooltip: 'الشات والأعضاء', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatHomePage())), icon: const Icon(Icons.chat_bubble_rounded, color: violet, size: 25))],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 320),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, .025), end: Offset.zero).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
      ),
      bottomNavigationBar: NavigationBar(height: 72, backgroundColor: Colors.white, indicatorColor: const Color(0xFFEDE9FF), selectedIndex: tab, onDestinationSelected: (v) { beep(); setState(() => tab = v); }, destinations: const [
        NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'الرئيسية'),
        NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'المتصدرون'),
        NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: 'الأنظمة'),
        NavigationDestination(icon: Icon(Icons.workspace_premium_outlined), selectedIcon: Icon(Icons.workspace_premium), label: 'الألقاب'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ]),
    );
  }
}

class ChatHomePage extends StatefulWidget {
  const ChatHomePage({super.key});
  @override State<ChatHomePage> createState() => _ChatHomePageState();
}
class _ChatHomePageState extends State<ChatHomePage> {
  final search = TextEditingController();
  User get me => FirebaseAuth.instance.currentUser!;
  String get query => search.text.trim().toLowerCase();

  Future<void> startConversation(Map<String, dynamic> p) async {
    final uid = p['uid'] as String? ?? '';
    if (uid.isEmpty || uid == me.uid) return;
    final handle = (p['username'] as String? ?? 'user').toLowerCase();
    final name = (p['displayName'] as String?)?.trim().isNotEmpty == true ? (p['displayName'] as String).trim() : handle;
    final ids = [me.uid, uid]..sort();
    final ref = FirebaseFirestore.instance.collection('conversations').doc(ids.join('_'));
    try {
      final old = await ref.get();
      if (!old.exists) {
        await ref.set({
          'members': ids, 'status': 'accepted', 'fromUid': me.uid, 'toUid': uid,
          'fromName': me.displayName ?? 'مستخدم', 'toName': name,
          'createdAt': FieldValue.serverTimestamp(), 'acceptedAt': FieldValue.serverTimestamp(),
          'lastMessage': '', 'lastAt': FieldValue.serverTimestamp(),
        });
      } else if ((old.data()?['status'] ?? 'pending') != 'accepted') {
        await ref.update({'status': 'accepted', 'acceptedAt': FieldValue.serverTimestamp()});
      }
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => ChatThreadPage(id: ref.id, title: name)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر فتح المحادثة: ${(e is FirebaseException) ? e.code : e}')));
    }
  }

  @override void dispose() { search.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الشات والأعضاء')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: TextField(
          controller: search, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'ابحث بالاسم أو اسم المستخدم',
            prefixIcon: const Icon(Icons.search, color: violet),
            suffixIcon: query.isEmpty ? null : IconButton(icon: const Icon(Icons.close), onPressed: () { search.clear(); setState(() {}); }),
            filled: true, fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 5),
        child: Row(children: [Icon(Icons.groups_rounded, color: violet), SizedBox(width: 8), Text('كل أعضاء STUDY RACE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))]),
      ),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('profiles').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('تعذر تحميل الأعضاء. تحقق من صلاحيات قراءة profiles في Firestore.', textAlign: TextAlign.center)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final profiles = snapshot.data!.docs.map((d) => d.data())
            .where((p) => (p['uid'] as String? ?? '').isNotEmpty && p['uid'] != me.uid)
            .where((p) {
              if (query.isEmpty) return true;
              final n = (p['displayName'] as String? ?? '').toLowerCase();
              final h = (p['username'] as String? ?? '').toLowerCase();
              return n.startsWith(query) || h.startsWith(query);
            }).toList()
            ..sort((x,y) => ((x['displayName'] as String? ?? x['username'] as String? ?? '').toLowerCase()).compareTo((y['displayName'] as String? ?? y['username'] as String? ?? '').toLowerCase()));
          if (profiles.isEmpty) return Center(child: Text(query.isEmpty ? 'لا يوجد أعضاء آخرون حتى الآن.' : 'لا توجد أسماء تبدأ بـ "$query".'));
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18), itemCount: profiles.length,
            separatorBuilder: (_, __) => const SizedBox(height: 5),
            itemBuilder: (context, i) {
              final p = profiles[i];
              final h = p['username'] as String? ?? 'user';
              final n = (p['displayName'] as String?)?.trim().isNotEmpty == true ? (p['displayName'] as String).trim() : h;
              final photo = p['photoUrl'] as String?;
              return Card(child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                leading: profileFrameWidget(p['selectedFrame'] as String? ?? 'none', 25, CircleAvatar(radius: 25, backgroundColor: const Color(0xFFEDE9FF), backgroundImage: profileImageProvider(photo), child: photo == null || photo.isEmpty ? const Icon(Icons.person, color: violet) : null)),
                title: Text(n, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('@$h'), trailing: const Icon(Icons.chat_rounded, color: violet),
                onTap: () => startConversation(p),
              ));
            },
          );
        },
      )),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('conversations').where('members', arrayContains: me.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
          final docs = snapshot.data!.docs.where((doc) => doc.data()['status'] == 'accepted').toList();
          if (docs.isEmpty) return const SizedBox.shrink();
          return Container(
            width: double.infinity, padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE8E8F0)))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('محادثاتك', style: TextStyle(fontWeight: FontWeight.bold)),
              ...docs.map((doc) {
                final d = doc.data();
                final title = (d['fromUid'] == me.uid ? d['toName'] : d['fromName'])?.toString() ?? 'مستخدم';
                return ListTile(
                  dense: true, contentPadding: EdgeInsets.zero, title: Text(title),
                  subtitle: Text((d['lastMessage'] ?? 'ابدأ المحادثة').toString()),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatThreadPage(id: doc.id, title: title))),
                );
              }),
            ]),
          );
        },
      ),
    ]),
  );
}
class ChatThreadPage extends StatefulWidget {
  final String id, title;
  const ChatThreadPage({super.key, required this.id, required this.title});
  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  final input = TextEditingController();
  final picker = ImagePicker();
  final recorder = AudioRecorder();
  bool busy = false, recording = false;
  final Set<String> _deliveryWritesInFlight = <String>{};
  static const int maxAttachmentBytes = 20 * 1024 * 1024;
  CollectionReference<Map<String, dynamic>> get msgs =>
      FirebaseFirestore.instance.collection('conversations').doc(widget.id).collection('messages');

  Future<void> _saveMedia({
    required String type,
    required Uint8List bytes,
    required String mimeType,
    required String fileName,
  }) async {
    if (bytes.isEmpty || bytes.length > maxAttachmentBytes) {
      throw StateError('حجم الملف أكبر من 20 ميجابايت. اختر ملفًا أصغر.');
    }
    final label = type == 'image' ? '📷 صورة' : type == 'video' ? '🎬 فيديو' : '🎤 رسالة صوتية';
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storageRef = FirebaseStorage.instance.ref().child(
      'chat_media/${widget.id}/${user.uid}/${DateTime.now().microsecondsSinceEpoch}_$safeName');
    try {
      await storageRef.putData(bytes, SettableMetadata(contentType: mimeType));
    } on FirebaseException catch (e) {
      throw StateError('تعذر رفع الملف إلى التخزين (' + e.code + '). تحقق من نشر قواعد Storage وتفعيل Firebase Storage.');
    }
    final mediaUrl = await storageRef.getDownloadURL();
    try {
      await msgs.add({
        'senderUid': user.uid,
        'type': type,
        'mediaUrl': mediaUrl,
        'mimeType': mimeType,
        'fileName': safeName.length > 120 ? safeName.substring(0, 120) : safeName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      try { await storageRef.delete(); } catch (_) {}
      rethrow;
    }
    await FirebaseFirestore.instance.collection('conversations').doc(widget.id)
        .update({'lastMessage': label, 'lastAt': FieldValue.serverTimestamp()});
    try { await sendChatPush(widget.id, label); } catch (_) {}
  }

  Future<void> _pickImage() async {
    if (busy) return;
    try {
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      setState(() => busy = true);
      final raw = await file.readAsBytes();
      final decoded = img.decodeImage(raw);
      if (decoded == null) throw StateError('تعذر قراءة الصورة.');
      final resized = img.copyResize(decoded, width: decoded.width > 1280 ? 1280 : decoded.width,
          height: decoded.height > 1280 ? 1280 : decoded.height, maintainAspect: true);
      var bytes = Uint8List.fromList(img.encodeJpg(resized, quality: 76));
      if (bytes.length > maxAttachmentBytes) {
        final smaller = img.copyResize(resized, width: 900, height: 900, maintainAspect: true);
        bytes = Uint8List.fromList(img.encodeJpg(smaller, quality: 58));
      }
      await _saveMedia(type: 'image', bytes: bytes, mimeType: 'image/jpeg', fileName: 'photo.jpg');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الصورة.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إرسال الصورة: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pickVideo() async {
    if (busy) return;
    try {
      final file = await picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 30));
      if (file == null) return;
      setState(() => busy = true);
      final bytes = await file.readAsBytes();
      await _saveMedia(type: 'video', bytes: bytes, mimeType: 'video/mp4', fileName: file.name);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الفيديو.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إرسال الفيديو: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _sendVoiceMessage(Uint8List bytes) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('سجّل الدخول أولًا.');
    const label = '🎤 رسالة صوتية';
    await msgs.add({
      'senderUid': user.uid,
      'type': 'voice',
      'data': base64Encode(bytes),
      'mimeType': 'audio/mp4',
      'fileName': 'voice.m4a',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await FirebaseFirestore.instance.collection('conversations').doc(widget.id)
        .update({'lastMessage': label, 'lastAt': FieldValue.serverTimestamp()});
    try { await sendChatPush(widget.id, label); } catch (_) {}
  }

  Future<void> _toggleRecording() async {
    if (busy) return;
    try {
      if (!recording) {
        if (!await recorder.hasPermission()) {
          throw StateError('اسمح للتطبيق باستخدام الميكروفون لتسجيل الرسالة الصوتية.');
        }
        final tempDir = await Directory.systemTemp.createTemp('study_race_voice_');
        final path = '${tempDir.path}/voice.m4a';
        await recorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 24000, sampleRate: 16000),
          path: path,
        );
        if (mounted) setState(() => recording = true);
      } else {
        setState(() { recording = false; busy = true; });
        final path = await recorder.stop();
        if (path == null) throw StateError('لم يتم حفظ التسجيل.');
        final bytes = await File(path).readAsBytes();
        if (bytes.isEmpty) throw StateError('التسجيل فارغ. تأكد من السماح باستخدام الميكروفون.');
        if (bytes.length > 620 * 1024) {
          throw StateError('التسجيل طويل جدًا. أوقف التسجيل بعد مدة أقصر ثم أرسله.');
        }
        await _sendVoiceMessage(bytes);
        try { await File(path).delete(); } catch (_) {}
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الرسالة الصوتية.')));
      }
    } catch (e) {
      if (mounted) {
        setState(() { recording = false; busy = false; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تسجيل/إرسال الرسالة الصوتية: $e')));
      }
    } finally {
      if (mounted && busy) setState(() => busy = false);
    }
  }

  Future<void> send() async {
    final t = input.text.trim();
    if (t.isEmpty || busy) return;
    input.clear();
    setState(() => busy = true);
    try {
      await msgs.add({
        'senderUid': FirebaseAuth.instance.currentUser!.uid,
        'type': 'text', 'text': t, 'createdAt': FieldValue.serverTimestamp(),
      });
      await FirebaseFirestore.instance.collection('conversations').doc(widget.id)
          .update({'lastMessage': t, 'lastAt': FieldValue.serverTimestamp()});
      try { await sendChatPush(widget.id, t); } catch (_) {}
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال الرسالة: \${(error is FirebaseException) ? error.code : error}')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _markIncomingDelivered(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    for (final doc in docs) {
      final data = doc.data();
      if (data['senderUid'] == uid || data['deliveredAt'] != null ||
          !_deliveryWritesInFlight.add(doc.id)) continue;
      doc.reference.update({'deliveredAt': FieldValue.serverTimestamp()}).catchError((_) {
        _deliveryWritesInFlight.remove(doc.id);
      });
    }
  }

  Widget _message(Map<String, dynamic> d, bool mine) {
    final type = d['type'] as String? ?? 'text';
    Widget child;
    if (type == 'image' && (d['mediaUrl'] is String || d['data'] is String)) {
      final mediaUrl = d['mediaUrl'] as String?;
      final bytes = d['data'] is String ? base64Decode(d['data'] as String) : null;
      child = GestureDetector(
        onTap: () => showDialog(context: context, builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          child: InteractiveViewer(child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: mediaUrl != null ? Image.network(mediaUrl, fit: BoxFit.contain) : Image.memory(bytes!, fit: BoxFit.contain),
          )),
        )),
        child: ClipRRect(borderRadius: BorderRadius.circular(15),
          child: mediaUrl != null ? Image.network(mediaUrl, width: 238, height: 190, fit: BoxFit.cover) : Image.memory(bytes!, width: 238, height: 190, fit: BoxFit.cover)),
      );
    } else if (type == 'voice' && (d['mediaUrl'] is String || d['data'] is String)) {
      child = _VoiceMessage(data: (d['mediaUrl'] ?? d['data']) as String);
    } else if (type == 'video' && (d['mediaUrl'] is String || d['data'] is String)) {
      child = _VideoMessage(data: (d['mediaUrl'] ?? d['data']) as String);
    } else {
      child = Text(d['text']?.toString() ?? '',
        style: TextStyle(fontSize: 15, height: 1.45,
          color: mine ? const Color(0xFF252044) : const Color(0xFF20263A)));
    }
    final stamp = d['createdAt'];
    final time = stamp is Timestamp
        ? TimeOfDay.fromDateTime(stamp.toDate()).format(context) : '';
    return Align(
      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 3),
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (mine) const SizedBox(width: 30),
            Flexible(child: Container(
              constraints: const BoxConstraints(maxWidth: 290),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 7),
              decoration: BoxDecoration(
                gradient: mine ? const LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFFE9E4FF), Color(0xFFF4F1FF)]) : null,
                color: mine ? null : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(19), topRight: const Radius.circular(19),
                  bottomLeft: Radius.circular(mine ? 19 : 5),
                  bottomRight: Radius.circular(mine ? 5 : 19)),
                border: Border.all(color: mine
                  ? const Color(0xFFE2DCFF) : const Color(0xFFEEF0F6)),
                boxShadow: [BoxShadow(color: const Color(0xFF20264A).withOpacity(.045),
                  blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min, children: [
                  child,
                  const SizedBox(height: 5),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (time.isNotEmpty) Text(time, style: const TextStyle(
                      fontSize: 10, color: Color(0xFF85899A))),
                    if (mine) ...[
                      const SizedBox(width: 5),
                      Icon(Icons.done_all_rounded, size: 14,
                        color: d['deliveredAt'] != null
                          ? const Color(0xFF3289E8) : const Color(0xFF9295A6)),
                      Text(d['deliveredAt'] != null ? 'وصلت' : 'تم الإرسال',
                        style: TextStyle(fontSize: 10,
                          color: d['deliveredAt'] != null
                            ? const Color(0xFF3289E8) : const Color(0xFF85899A))),
                    ],
                  ]),
                ]),
            )),
            if (!mine) const SizedBox(width: 30),
          ]),
      ),
    );
  }

  @override
  void dispose() {
    input.dispose();
    recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF4F5FB),
    appBar: AppBar(
      backgroundColor: Colors.white, surfaceTintColor: Colors.white,
      elevation: 0, titleSpacing: 0,
      title: Row(children: [
        CircleAvatar(radius: 20, backgroundColor: const Color(0xFFEDE9FF),
          child: Text(widget.title.trim().isEmpty ? '?' : widget.title.trim()[0],
            style: const TextStyle(color: violet, fontWeight: FontWeight.w800))),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ink)),
          const Text('محادثة STUDY RACE',
            style: TextStyle(fontSize: 11, color: Color(0xFF9295A6))),
        ])),
      ]),
      actions: [
        IconButton(tooltip: 'معلومات المحادثة', onPressed: () {
          showDialog(context: context, builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            title: const Text('محادثة STUDY RACE'),
            content: Text('أنت تتحدث الآن مع ' + widget.title + '.'),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx),
              child: const Text('حسنًا'))],
          ));
        }, icon: const Icon(Icons.info_outline_rounded, color: violet)),
      ],
    ),
    body: Column(children: [
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: msgs.orderBy('createdAt').snapshots(),
        builder: (context, s) {
          if (s.hasError) return Center(child: Text(
            'تعذر تحميل الرسائل: ' + ((s.error is FirebaseException)
              ? (s.error as FirebaseException).code : s.error.toString()),
            textAlign: TextAlign.center));
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          final docs = s.data!.docs;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _markIncomingDelivered(docs);
          });
          if (docs.isEmpty) return Center(child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 76, height: 76,
                decoration: const BoxDecoration(color: Color(0xFFECE8FF), shape: BoxShape.circle),
                child: const Icon(Icons.forum_rounded, size: 36, color: violet)),
              const SizedBox(height: 14),
              const Text('ابدأ المحادثة 👋',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 5),
              const Text('أرسل أول رسالة وابدأ الكلام.',
                style: TextStyle(color: Color(0xFF85899A))),
            ]),
          ));
          return ListView(padding: const EdgeInsets.fromLTRB(12, 14, 12, 18),
            children: docs.map((m) {
              final d = m.data();
              final mine = d['senderUid'] == FirebaseAuth.instance.currentUser!.uid;
              return _message(d, mine);
            }).toList());
        },
      )),
      SafeArea(top: false, child: Container(
        padding: const EdgeInsets.fromLTRB(7, 9, 7, 7),
        decoration: BoxDecoration(color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFE9EBF3))),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.035),
            blurRadius: 14, offset: const Offset(0, -4))]),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (busy) const Padding(padding: EdgeInsets.only(bottom: 7),
            child: LinearProgressIndicator(minHeight: 2)),
          Row(children: [
            _chatAction(Icons.image_rounded, 'صورة', busy ? null : _pickImage),
            _chatAction(Icons.videocam_rounded, 'فيديو', busy ? null : _pickVideo),
            _chatAction(recording ? Icons.stop_circle_rounded : Icons.mic_rounded,
              recording ? 'إيقاف' : 'رسالة صوتية', busy ? null : _toggleRecording, active: recording),
            Expanded(child: Container(
              decoration: BoxDecoration(color: const Color(0xFFF4F5FA),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFE9EAF2))),
              child: TextField(controller: input, minLines: 1, maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'اكتب رسالة...',
                  hintStyle: TextStyle(color: Color(0xFF9A9DAB), fontSize: 14),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  border: InputBorder.none)),
            )),
            const SizedBox(width: 7),
            Material(color: violet, shape: const CircleBorder(),
              child: InkWell(customBorder: const CircleBorder(), onTap: busy ? null : send,
                child: const SizedBox(width: 44, height: 44,
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 20)))),
          ]),
          if (recording) const Padding(padding: EdgeInsets.only(top: 7),
            child: Text('جارٍ تسجيل الرسالة الصوتية… اضغط إيقاف لإرسالها.',
              style: TextStyle(color: Colors.red, fontSize: 12))),
        ]),
      )),
    ]),
  );

  Widget _chatAction(IconData icon, String label, VoidCallback? onTap,
      {bool active = false}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: InkWell(borderRadius: BorderRadius.circular(13), onTap: onTap,
      child: SizedBox(width: 39, height: 47,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 20, color: active ? Colors.red : violet),
          Text(label, style: TextStyle(fontSize: 9,
            color: active ? Colors.red : const Color(0xFF777B8D))),
        ]))),
  );
}

class _VoiceMessage extends StatefulWidget {
  final String data;
  const _VoiceMessage({required this.data});
  @override State<_VoiceMessage> createState() => _VoiceMessageState();
}
class _VoiceMessageState extends State<_VoiceMessage> {
  final player = AudioPlayer();
  bool playing = false;
  @override void initState() {
    super.initState();
    player.onPlayerComplete.listen((_) { if (mounted) setState(() => playing = false); });
  }
  Future<void> toggle() async {
    if (playing) {
      await player.pause();
      if (mounted) setState(() => playing = false);
    } else {
      if (widget.data.startsWith('http')) { await player.play(UrlSource(widget.data)); } else { await player.play(BytesSource(base64Decode(widget.data))); }
      if (mounted) setState(() => playing = true);
    }
  }
  @override void dispose() { player.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    IconButton(onPressed: toggle, icon: Icon(playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
      color: violet, size: 34)),
    const Text('رسالة صوتية'),
  ]);
}

class _VideoMessage extends StatefulWidget {
  final String data;
  const _VideoMessage({required this.data});
  @override State<_VideoMessage> createState() => _VideoMessageState();
}
class _VideoMessageState extends State<_VideoMessage> {
  VideoPlayerController? controller;
  late final Future<void> ready = _prepare();
  Future<void> _prepare() async {
    final c = widget.data.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(widget.data))
        : await _localVideoController();
    controller = c;
    await c.initialize();
  }
  Future<VideoPlayerController> _localVideoController() async {
    final dir = await Directory.systemTemp.createTemp('study_race_video_');
    final file = File('${dir.path}/clip.mp4');
    await file.writeAsBytes(base64Decode(widget.data), flush: true);
    return VideoPlayerController.file(file);
  }
  @override void dispose() { controller?.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => FutureBuilder<void>(
    future: ready,
    builder: (context, snapshot) {
      if (snapshot.hasError) return const Text('تعذر تشغيل الفيديو.');
      final c = controller;
      if (snapshot.connectionState != ConnectionState.done || c == null) {
        return const SizedBox(width: 190, height: 110,
          child: Center(child: CircularProgressIndicator()));
      }
      return SizedBox(width: 210, child: Column(mainAxisSize: MainAxisSize.min, children: [
        AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
        IconButton(onPressed: () => c.value.isPlaying ? c.pause() : c.play(),
          icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow, color: violet)),
      ]));
    },
  );
}
