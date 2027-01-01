import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await GoogleSignIn.instance.initialize();
  runApp(const StudyRaceApp());
}
const ink = Color(0xFF10182B), violet = Color(0xFF7257F5), mint = Color(0xFF35D6B0);

class StudyRaceApp extends StatelessWidget {
  const StudyRaceApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'STUDY RACE',
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: const Color(0xFFF5F6FC),
      colorScheme: ColorScheme.fromSeed(seedColor: violet),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F6FC), foregroundColor: ink),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)))),
    home: const Directionality(textDirection: TextDirection.rtl, child: HomePage()));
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
  int spentPoints = 0;
  List<String> inventory = [];
  String activeTheme = 'violet';
  String username = 'YOUSEF';
  int? previousRank;
  bool cloudErrorShown = false;
  final modes = ['25 + 5', '30 + 5', '50 + 10', '90 + 15', 'مخصص'];
  int get elapsed => running && startedAt != null ? baseSeconds + (DateTime.now().millisecondsSinceEpoch - startedAt!) ~/ 1000 : baseSeconds;
  int get earnedPoints => (totalSeconds + (running ? elapsed - baseSeconds : 0)) ~/ 600;
  int get points => (earnedPoints - spentPoints).clamp(0, 1 << 30).toInt();
  static const products = <Map<String, dynamic>>[
    {'id': 'violet', 'title': 'الثيم البنفسجي', 'price': 0, 'color': 0xFF7257F5, 'icon': Icons.auto_awesome},
    {'id': 'ocean', 'title': 'الثيم البحري', 'price': 15, 'color': 0xFF168AAD, 'icon': Icons.water},
    {'id': 'forest', 'title': 'الثيم الأخضر', 'price': 20, 'color': 0xFF299D70, 'icon': Icons.eco},
    {'id': 'sunset', 'title': 'الثيم البرتقالي', 'price': 25, 'color': 0xFFE67E22, 'icon': Icons.wb_twilight},
    {'id': 'crown', 'title': 'شارة التاج', 'price': 30, 'color': 0xFFFFB703, 'icon': Icons.workspace_premium},
  ];
  Color get accent => Color((products.firstWhere((e) => e['id'] == activeTheme, orElse: () => products.first)['color'] as int));
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); load(); }
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try { history = (jsonDecode(p.getString('history') ?? '[]') as List).map((e) => Map<String,dynamic>.from(e)).toList(); } catch (_) { history = []; }
    baseSeconds = p.getInt('baseSeconds') ?? 0;
    totalSeconds = p.getInt('totalSeconds') ?? 0;
    spentPoints = p.getInt('spentPoints') ?? 0;
    inventory = p.getStringList('inventory') ?? [];
    activeTheme = p.getString('activeTheme') ?? 'violet';
    mode = p.getString('mode') ?? '50 + 10';
    final savedParts = mode.split(' + ');
    final restoredTarget = p.getInt('targetSeconds');
    target = restoredTarget == null ? (savedParts.length == 2 ? int.parse(savedParts[0]) * 60 : null) : (restoredTarget < 0 ? null : restoredTarget);
    startedAt = p.getInt('startedAt');
    running = p.getBool('running') ?? false;
    soundOn = p.getBool('soundOn') ?? true;
    if (running && startedAt != null) ticker = Timer.periodic(const Duration(seconds: 1), (_) { if (mounted) setState(() {}); });
    if (mounted) setState(() {});
    if (FirebaseAuth.instance.currentUser != null) await claimUsername();
  }
  Future<void> persist() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('baseSeconds', baseSeconds);
    await p.setInt('totalSeconds', totalSeconds);
    await p.setInt('spentPoints', spentPoints);
    await p.setStringList('inventory', inventory);
    await p.setString('activeTheme', activeTheme);
    await p.setString('mode', mode);
    await p.setInt('targetSeconds', target ?? -1);
    await p.setBool('running', running);
    await p.setBool('soundOn', soundOn);
    if (startedAt == null) { await p.remove('startedAt'); } else { await p.setInt('startedAt', startedAt!); }
    await p.setString('history', jsonEncode(history));
  }
  void beep() { if (soundOn) SystemSound.play(SystemSoundType.click); HapticFeedback.selectionClick(); }
  void startFeedback() { if (soundOn) SystemSound.play(SystemSoundType.alert); HapticFeedback.mediumImpact(); }
  void pauseFeedback() { if (soundOn) SystemSound.play(SystemSoundType.click); HapticFeedback.lightImpact(); }
  void resetFeedback() { if (soundOn) SystemSound.play(SystemSoundType.alert); HapticFeedback.heavyImpact(); }
  String fmt(int v) {
    final h = v ~/ 3600, m = (v % 3600) ~/ 60, s = v % 60;
    return '${h.toString().padLeft(2,'0')}:${m.toString().padLeft(2,'0')}:${s.toString().padLeft(2,'0')}';
  }
  Future<void> signInWithGoogle() async {
    try {
      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuth = googleUser.authentication;
      final credential = GoogleAuthProvider.credential(idToken: googleAuth.idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      await claimUsername();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تسجيل الدخول بنجاح')));
      if (mounted) setState(() {});
    } on FirebaseAuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تسجيل الدخول: ${e.message ?? e.code}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تسجيل الدخول بحساب Google. حاول مرة أخرى.')));
    }
  }


  Future<void> claimUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final db = FirebaseFirestore.instance;
    final profileRef = db.collection('profiles').doc(user.uid);
    final profile = await profileRef.get();
    if (profile.exists) {
      username = (profile.data()?['username'] as String?) ?? 'YOUSEF';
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
            'createdAt': FieldValue.serverTimestamp(),
            'totalSeconds': 0,
          });
        });
        chosen = value;
      } on StateError {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسم المستخدم مستخدم بالفعل. اختر اسمًا آخر.')));
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الاسم. تأكد من إعداد Firestore ثم حاول مجددًا.')));
        break;
      }
    }
    controller.dispose();
    if (chosen != null && mounted) setState(() => username = chosen!);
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
      await profileRef.set({
        'uid': user.uid,
        'username': username,
        'totalSeconds': FieldValue.increment(seconds),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      if (mounted && !cloudErrorShown) {
        cloudErrorShown = true;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظت الجلسة على جهازك، لكن تعذرت مزامنتها سحابيًا. تحقق من إعداد Firestore.')));
      }
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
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
    if (points < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نقاطك غير كافية. واصل المذاكرة لجمع نقاط أكثر.')));
      return;
    }
    setState(() { spentPoints += price; inventory.add(id); activeTheme = id; });
    await persist();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('مبروك! اشتريت ' + (product['title'] as String))));
  }

  Future<void> chooseCustomDuration() async {
    final controller = TextEditingController(text: '45');
    final minutes = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('جلسة مخصصة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'مدة التركيز بالدقائق', suffixText: 'دقيقة'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, int.tryParse(controller.text)), child: const Text('حفظ')),
        ],
      ),
    );
    controller.dispose();
    if (minutes == null || minutes < 1 || minutes > 600) return;
    setState(() { mode = 'مخصص'; target = minutes * 60; });
    await persist();
  }
  Future<void> completeFocus() async {
    await pause();
    if (!mounted) return;
    setState(() => baseSeconds = 0);
    await persist();
    final parts = mode.split(' + ');
    final rest = parts.length == 2 ? parts[1] : '5';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('أحسنت! اكتملت الجلسة 🎉'),
        content: Text('أنهيت وقت التركيز. خذ استراحة مقترحة لمدة $rest دقائق ثم ابدأ جلسة جديدة.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('تمام'))],
      ),
    );
  }
  void start() {
    if (running) return;
    startFeedback();
    setState(() { running = true; startedAt = DateTime.now().millisecondsSinceEpoch; });
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (target != null && elapsed >= target!) completeFocus();
    });
    persist();
  }
  Future<void> pause() async {
    if (!running) return;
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
    if (running) await pause();
    resetFeedback();
    setState(() { baseSeconds = 0; target = null; });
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
        const SizedBox(height: 16),
        const Text('وقت المذاكرة', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: Tween<double>(begin: .94, end: 1).animate(animation), child: child),
          ),
          child: Text(fmt(elapsed), key: ValueKey(fmt(elapsed)),
            style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w800, letterSpacing: 1)),
        ),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: mint, foregroundColor: ink, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: running ? pause : start, icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(running ? 'إيقاف مؤقت' : 'ابدأ المذاكرة', style: const TextStyle(fontWeight: FontWeight.bold)))),
          const SizedBox(width: 10),
          IconButton.filledTonal(style: IconButton.styleFrom(backgroundColor: Colors.white24, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)), onPressed: reset, icon: const Icon(Icons.refresh_rounded)),
        ]),
      ])),
    const SizedBox(height: 16),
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
    Wrap(spacing: 8, runSpacing: 8, children: modes.map((m) => ChoiceChip(label: Text(m), selected: mode == m, onSelected: (_) async {
      beep();
      if (m == 'مخصص') { await chooseCustomDuration(); return; }
      setState(() { mode = m; final parts = m.split(' + '); target = parts.length == 2 ? int.parse(parts[0]) * 60 : null; });
      await persist();
    })).toList()),
    const SizedBox(height: 12),
    panel(child: Row(children: [Icon(Icons.stars_rounded, color: accent), const SizedBox(width: 10), Expanded(child: Text('رصيدك: $points نقطة', style: const TextStyle(fontWeight: FontWeight.bold)))])),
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
          final rows = totals.values.toList()..sort((a,b) => (b['seconds'] as int).compareTo(a['seconds'] as int));
          final myIndex = rows.indexWhere((e) => e['uid'] == user.uid);
          final rank = myIndex < 0 ? null : myIndex + 1;
          if (rank != null && previousRank != null && rank < previousRank!) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('مبروك! تقدمت إلى المركز $rank 🏆')));
            });
          }
          if (rank != null) previousRank = rank;
          if (rows.isEmpty) return panel(child: const Text('لا توجد جلسات مسجلة في هذه الفترة بعد. ابدأ أول جلسة!', textAlign: TextAlign.center));
          return Column(children: [
            if (rank != null) panel(child: Text('ترتيبك الحالي: المركز $rank', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
            ...List.generate(rows.length, (i) {
              final row = rows[i];
              final place = i + 1;
              final medal = place == 1 ? '🥇' : place == 2 ? '🥈' : place == 3 ? '🥉' : '$place.';
              final mine = row['uid'] == user.uid;
              return panel(child: Row(children: [
                SizedBox(width: 42, child: Text(medal, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                Expanded(child: Text('${row['username']}${mine ? ' 🔨' : ''}', style: TextStyle(fontWeight: FontWeight.bold, color: mine ? violet : ink))),
                Text(fmt(row['seconds'] as int), style: const TextStyle(fontWeight: FontWeight.bold)),
              ]));
            }),
          ]);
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
  ]);
  Widget shop() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('متجر النقاط', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
    const SizedBox(height: 6),
    Row(children: [const Icon(Icons.stars_rounded, color: Color(0xFFFFB703)), const SizedBox(width: 7), Text('رصيدك: $points نقطة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))]),
    const SizedBox(height: 8),
    const Text('اكسب نقطة عن كل 10 دقائق مذاكرة. اشترِ ثيمًا وفعّله من هنا.', style: TextStyle(color: Colors.black54)),
    const SizedBox(height: 14),
    ...products.map((product) {
      final id = product['id'] as String;
      final owned = inventory.contains(id);
      final selected = activeTheme == id;
      final color = Color(product['color'] as int);
      return panel(child: Row(children: [
        CircleAvatar(backgroundColor: color.withOpacity(.13), child: Icon(product['icon'] as IconData, color: color)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(product['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(owned ? 'تمتلك هذا العنصر' : (product['price'].toString() + ' نقطة'), style: const TextStyle(color: Colors.black54)),
        ])),
        FilledButton.tonal(
          onPressed: selected ? null : () => buyProduct(product),
          child: Text(selected ? 'مفعّل' : owned ? 'استخدم' : 'شراء'),
        ),
      ]));
    }),
  ]);
  Widget profile() {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(padding: const EdgeInsets.all(18), children: [
    panel(child: Column(children: [
      CircleAvatar(radius: 42, backgroundColor: accent.withOpacity(.13), child: Icon(activeTheme == 'crown' ? Icons.workspace_premium : Icons.person, size: 44, color: accent)),
      const SizedBox(height: 12),
      Text('$username 🔨', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const Text('اسمك الظاهر داخل التطبيق'),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        Column(children: [Text('$points', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('النقاط')]),
        Column(children: [Text(fmt(totalSeconds + (running ? elapsed - baseSeconds : 0)), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Text('إجمالي المذاكرة')]),
        Column(children: [Text(history.length.toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('جلسة')]),
      ]),
    ])),
    const SizedBox(height: 12),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('حساب Google', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 8),
      if (user == null) ...[
        const Text('سجّل الدخول واختر اسم مستخدم فريد للمشاركة في لوحة المتصدرين.', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: signInWithGoogle,
          icon: const Icon(Icons.login),
          label: const Text('تسجيل الدخول باستخدام Google'),
        )),
      ] else ...[
        Text(user.displayName ?? 'تم تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(user.email ?? '', style: const TextStyle(color: Colors.black54)),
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
  void dispose() { ticker?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) persist(); }
  @override
  Widget build(BuildContext context) {
    final pages = [timerPage(), leaderboard(), systems(), shop(), profile()];
    return Scaffold(
      appBar: AppBar(title: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.bolt_rounded, color: violet), SizedBox(width: 6), Text('STUDY RACE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5))]), centerTitle: true),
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
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) { beep(); setState(() => tab = v); }, destinations: const [
        NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'الرئيسية'),
        NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'المتصدرون'),
        NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: 'الأنظمة'),
        NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store), label: 'المتجر'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ]),
    );
  }
}).hasMatch(normalized)) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب 3 إلى 18 حرفًا أو رقمًا أو _')));
        continue;
      }
      try {
        await db.runTransaction((tx) async {
          final nameRef = db.collection('usernames').doc(normalized);
          final nameDoc = await tx.get(nameRef);
          if (nameDoc.exists) throw StateError('username-taken');
          tx.set(nameRef, {'uid': user.uid});
          tx.set(profileRef, {'uid': user.uid, 'username': value, 'usernameLower': normalized,
            'displayName': user.displayName ?? value, 'createdAt': FieldValue.serverTimestamp(), 'totalSeconds': 0});
        });
        chosen = value;
      } on StateError {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسم المستخدم مستخدم بالفعل. اختر اسمًا آخر.')));
      } catch (_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الاسم. تأكد من إعداد Firestore ثم حاول مجددًا.')));
        break;
      }
    }
    controller.dispose();
    if (chosen != null && mounted) setState(() => username = chosen!);
  }

  Future<void> saveCloudSession(int seconds) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || seconds <= 0) return;
    try {
      final db = FirebaseFirestore.instance;
      final profileRef = db.collection('profiles').doc(user.uid);
      await db.collection('study_sessions').add({'uid': user.uid, 'username': username,
        'seconds': seconds, 'createdAt': FieldValue.serverTimestamp()});
      await profileRef.set({'uid': user.uid, 'username': username,
        'totalSeconds': FieldValue.increment(seconds), 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    } catch (_) {
      if (mounted && !cloudErrorShown) {
        cloudErrorShown = true;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حُفظت الجلسة على جهازك، لكن تعذرت مزامنتها سحابيًا. تحقق من إعداد Firestore.')));
      }
    }
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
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
    if (points < price) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نقاطك غير كافية. واصل المذاكرة لجمع نقاط أكثر.')));
      return;
    }
    setState(() { spentPoints += price; inventory.add(id); activeTheme = id; });
    await persist();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('مبروك! اشتريت ' + (product['title'] as String))));
  }

  Future<void> chooseCustomDuration() async {
    final controller = TextEditingController(text: '45');
    final minutes = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('جلسة مخصصة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'مدة التركيز بالدقائق', suffixText: 'دقيقة'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, int.tryParse(controller.text)), child: const Text('حفظ')),
        ],
      ),
    );
    controller.dispose();
    if (minutes == null || minutes < 1 || minutes > 600) return;
    setState(() { mode = 'مخصص'; target = minutes * 60; });
    await persist();
  }
  Future<void> completeFocus() async {
    await pause();
    if (!mounted) return;
    setState(() => baseSeconds = 0);
    await persist();
    final parts = mode.split(' + ');
    final rest = parts.length == 2 ? parts[1] : '5';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('أحسنت! اكتملت الجلسة 🎉'),
        content: Text('أنهيت وقت التركيز. خذ استراحة مقترحة لمدة $rest دقائق ثم ابدأ جلسة جديدة.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('تمام'))],
      ),
    );
  }
  void start() {
    if (running) return;
    startFeedback();
    setState(() { running = true; startedAt = DateTime.now().millisecondsSinceEpoch; });
    ticker?.cancel();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (target != null && elapsed >= target!) completeFocus();
    });
    persist();
  }
  Future<void> pause() async {
    if (!running) return;
    pauseFeedback();
    final now = DateTime.now();
    final add = elapsed - baseSeconds;
    ticker?.cancel();
    setState(() {
      baseSeconds += add; totalSeconds += add; running = false; startedAt = null;
      if (add > 0) history.add({'date': now.toIso8601String(), 'seconds': add});
    });
    await persist();
  }
  Future<void> reset() async {
    if (running) await pause();
    resetFeedback();
    setState(() { baseSeconds = 0; target = null; });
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
        const SizedBox(height: 16),
        const Text('وقت المذاكرة', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: Tween<double>(begin: .94, end: 1).animate(animation), child: child),
          ),
          child: Text(fmt(elapsed), key: ValueKey(fmt(elapsed)),
            style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w800, letterSpacing: 1)),
        ),
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: mint, foregroundColor: ink, padding: const EdgeInsets.symmetric(vertical: 14)),
            onPressed: running ? pause : start, icon: Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
            label: Text(running ? 'إيقاف مؤقت' : 'ابدأ المذاكرة', style: const TextStyle(fontWeight: FontWeight.bold)))),
          const SizedBox(width: 10),
          IconButton.filledTonal(style: IconButton.styleFrom(backgroundColor: Colors.white24, foregroundColor: Colors.white, padding: const EdgeInsets.all(14)), onPressed: reset, icon: const Icon(Icons.refresh_rounded)),
        ]),
      ])),
    const SizedBox(height: 16),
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
    Wrap(spacing: 8, runSpacing: 8, children: modes.map((m) => ChoiceChip(label: Text(m), selected: mode == m, onSelected: (_) async {
      beep();
      if (m == 'مخصص') { await chooseCustomDuration(); return; }
      setState(() { mode = m; final parts = m.split(' + '); target = parts.length == 2 ? int.parse(parts[0]) * 60 : null; });
      await persist();
    })).toList()),
    const SizedBox(height: 12),
    panel(child: Row(children: [Icon(Icons.stars_rounded, color: accent), const SizedBox(width: 10), Expanded(child: Text('رصيدك: $points نقطة', style: const TextStyle(fontWeight: FontWeight.bold)))])),
    const SizedBox(height: 10),
    panel(child: const Row(children: [Icon(Icons.save_outlined, color: violet), SizedBox(width: 10), Expanded(child: Text('يُحفظ وقتك على هذا الجهاز تلقائيًا، حتى بعد إغلاق التطبيق.'))])),
  ]);
  Widget leaderboard() {
    final score = periodSeconds();
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('المتصدرون', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
      const Text('تابع إنجازك خلال الفترات المختلفة', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 16),
      SegmentedButton<String>(segments: const [ButtonSegment(value: 'اليوم', label: Text('اليوم')), ButtonSegment(value: 'الأسبوع', label: Text('الأسبوع')), ButtonSegment(value: 'الشهر', label: Text('الشهر'))],
        selected: {period}, onSelectionChanged: (v) { beep(); setState(() => period = v.first); }),
      const SizedBox(height: 18),
      panel(child: Column(children: [
        const CircleAvatar(radius: 32, backgroundColor: Color(0xFFEDE9FF), child: Icon(Icons.person, color: violet, size: 34)),
        const SizedBox(height: 10),
        Text('$username 🔨', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        Text('وقت المذاكرة في ${period}', style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 8),
        Text(fmt(score), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: violet)),
      ])),
      const SizedBox(height: 14),
      panel(child: const Column(children: [
        Icon(Icons.groups_2_outlined, size: 38, color: violet), SizedBox(height: 8),
        Text('إحصائياتك الحالية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        SizedBox(height: 6),
        Text('هذه أرقامك على هذا الجهاز فقط. ترتيب كل المستخدمين وتحديهم المباشر يحتاجان تسجيل دخول وقاعدة بيانات مشتركة، وهما غير مفعّلين حاليًا.',
          textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, height: 1.5)),
      ])),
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
  ]);
  Widget shop() => ListView(padding: const EdgeInsets.all(18), children: [
    const Text('متجر النقاط', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
    const SizedBox(height: 6),
    Row(children: [const Icon(Icons.stars_rounded, color: Color(0xFFFFB703)), const SizedBox(width: 7), Text('رصيدك: $points نقطة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17))]),
    const SizedBox(height: 8),
    const Text('اكسب نقطة عن كل 10 دقائق مذاكرة. اشترِ ثيمًا وفعّله من هنا.', style: TextStyle(color: Colors.black54)),
    const SizedBox(height: 14),
    ...products.map((product) {
      final id = product['id'] as String;
      final owned = inventory.contains(id);
      final selected = activeTheme == id;
      final color = Color(product['color'] as int);
      return panel(child: Row(children: [
        CircleAvatar(backgroundColor: color.withOpacity(.13), child: Icon(product['icon'] as IconData, color: color)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(product['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
          Text(owned ? 'تمتلك هذا العنصر' : (product['price'].toString() + ' نقطة'), style: const TextStyle(color: Colors.black54)),
        ])),
        FilledButton.tonal(
          onPressed: selected ? null : () => buyProduct(product),
          child: Text(selected ? 'مفعّل' : owned ? 'استخدم' : 'شراء'),
        ),
      ]));
    }),
  ]);
  Widget profile() {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(padding: const EdgeInsets.all(18), children: [
    panel(child: Column(children: [
      CircleAvatar(radius: 42, backgroundColor: accent.withOpacity(.13), child: Icon(activeTheme == 'crown' ? Icons.workspace_premium : Icons.person, size: 44, color: accent)),
      const SizedBox(height: 12),
      const Text('YOUSEF 🔨', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const Text('اسمك الظاهر داخل التطبيق'),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        Column(children: [Text('$points', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('النقاط')]),
        Column(children: [Text(fmt(totalSeconds + (running ? elapsed - baseSeconds : 0)), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const Text('إجمالي المذاكرة')]),
        Column(children: [Text(history.length.toString(), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const Text('جلسة')]),
      ]),
    ])),
    const SizedBox(height: 12),
    panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('حساب Google', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      const SizedBox(height: 8),
      if (user == null) ...[
        const Text('سجّل الدخول لحسابك لربط هويتك بالتطبيق.', style: TextStyle(color: Colors.black54)),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: signInWithGoogle,
          icon: const Icon(Icons.login),
          label: const Text('تسجيل الدخول باستخدام Google'),
        )),
      ] else ...[
        Text(user.displayName ?? 'تم تسجيل الدخول', style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(user.email ?? '', style: const TextStyle(color: Colors.black54)),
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
  void dispose() { ticker?.cancel(); WidgetsBinding.instance.removeObserver(this); super.dispose(); }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) persist(); }
  @override
  Widget build(BuildContext context) {
    final pages = [timerPage(), leaderboard(), systems(), shop(), profile()];
    return Scaffold(
      appBar: AppBar(title: const Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.bolt_rounded, color: violet), SizedBox(width: 6), Text('STUDY RACE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5))]), centerTitle: true),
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
      bottomNavigationBar: NavigationBar(selectedIndex: tab, onDestinationSelected: (v) { beep(); setState(() => tab = v); }, destinations: const [
        NavigationDestination(icon: Icon(Icons.timer_outlined), selectedIcon: Icon(Icons.timer), label: 'الرئيسية'),
        NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'المتصدرون'),
        NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school), label: 'الأنظمة'),
        NavigationDestination(icon: Icon(Icons.store_outlined), selectedIcon: Icon(Icons.store), label: 'المتجر'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ]),
    );
  }
}