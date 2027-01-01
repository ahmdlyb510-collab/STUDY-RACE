import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await GoogleSignIn.instance.initialize(serverClientId: '889287287333-a6kukc8j02c78bquomq5bssbrgt73i04.apps.googleusercontent.com');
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
        pageBuilder: (_, animation, __) => const HomePage(),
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
  String username = 'YOUSEF';
  int? previousRank;
  bool cloudErrorShown = false;
  final AudioPlayer audioPlayer = AudioPlayer();
  final modes = ['25 + 5', '30 + 5', '50 + 10', '90 + 15', 'مخصص'];
  int get elapsed => running && startedAt != null ? baseSeconds + (DateTime.now().millisecondsSinceEpoch - startedAt!) ~/ 1000 : baseSeconds;
  int get earnedPoints => (totalSeconds + (running ? elapsed - baseSeconds : 0)) ~/ 600;
  int get points => earnedPoints + bonusPoints;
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
    final nameController = TextEditingController();
    int hours = 24;
    final result = await showDialog<Map<String, dynamic>>(context: context, builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: const Text('تحدي لاعب'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameController, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(value: hours, decoration: const InputDecoration(labelText: 'مدة التحدي'), items: const [
            DropdownMenuItem(value: 1, child: Text('ساعة واحدة')),
            DropdownMenuItem(value: 24, child: Text('يوم واحد')),
            DropdownMenuItem(value: 168, child: Text('أسبوع')),
          ], onChanged: (v) => setDialog(() => hours = v ?? 24)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, {'username': nameController.text.trim(), 'hours': hours}), child: const Text('إرسال الدعوة')),
        ],
      ),
    ));
    nameController.dispose();
    if (result == null) return;
    final normalized = (result['username'] as String).toLowerCase();
    if (!RegExp(r'^[a-z0-9_]{3,18}$').hasMatch(normalized)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اسم المستخدم غير صحيح.')));
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      final targetName = await db.collection('usernames').doc(normalized).get();
      final targetUid = targetName.data()?['uid'] as String?;
      if (!targetName.exists || targetUid == null || targetUid == user.uid) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم يتم العثور على لاعب بهذا الاسم.')));
        return;
      }
      await db.collection('challenges').add({
        'fromUid': user.uid,
        'toUid': targetUid,
        'fromUsername': username,
        'toUsername': result['username'],
        'members': [user.uid, targetUid],
        'status': 'pending',
        'durationHours': result['hours'],
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال التحدي.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إرسال التحدي: $error')));
    }
  }

  final List<Map<String, dynamic>> products = [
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
    bonusPoints = p.getInt('bonusPoints') ?? 0;
    chestClaimedDay = p.getString('chestClaimedDay') ?? '';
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
    await p.setInt('bonusPoints', bonusPoints);
    await p.setString('chestClaimedDay', chestClaimedDay);
    await p.setStringList('inventory', inventory);
    await p.setString('activeTheme', activeTheme);
    await p.setString('mode', mode);
    await p.setInt('targetSeconds', target ?? -1);
    await p.setBool('running', running);
    await p.setBool('soundOn', soundOn);
    if (startedAt == null) { await p.remove('startedAt'); } else { await p.setInt('startedAt', startedAt!); }
    await p.setString('history', jsonEncode(history));
  }
  Future<void> playEffect(String file) async {
    if (!soundOn) return;
    try {
      await audioPlayer.stop();
      await audioPlayer.play(AssetSource('audio/$file.wav'), volume: .85);
    } catch (_) {}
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
    playEffect('complete');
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


  Future<void> showPlayerProfile(String uid, String playerName) async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('profiles').doc(uid).get();
      final data = snapshot.data() ?? <String, dynamic>{};
      final seconds = (data['totalSeconds'] as num?)?.toInt() ?? 0;
      final level = levelForPoints(seconds ~/ 600);
      final badges = achievementBadges(data);
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context, isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (ctx) => Directionality(textDirection: TextDirection.rtl, child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: CircleAvatar(radius: 34, backgroundColor: accent.withOpacity(.13), child: Icon(Icons.person, size: 36, color: accent))),
            const SizedBox(height: 10),
            Center(child: Text(playerName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
            Center(child: Text('المستوى $level • ${titleForLevel(level)}', style: TextStyle(color: accent, fontWeight: FontWeight.bold))),
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              Column(children: [Text(fmt(seconds), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('إجمالي المذاكرة')]),
              Column(children: [Text('${data['sessionCount'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('جلسة')]),
              Column(children: [Text('${data['challengeWins'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)), const Text('فوز')]),
            ]),
            const SizedBox(height: 16),
            const Text('الإنجازات', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            if (badges.isEmpty) const Text('لم يفتح إنجازات بعد.', style: TextStyle(color: Colors.black54)),
            Wrap(spacing: 8, runSpacing: 8, children: badges.map((badge) => Chip(label: Text(badge))).toList()),
          ]),
        )),
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر فتح ملف اللاعب.')));
    }
  }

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
      const SizedBox(height: 6),
      panel(child: Row(children: [const Icon(Icons.military_tech, color: Color(0xFFFFB703), size: 30), const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('رتبتك في الموسم الحالي', style: TextStyle(fontWeight: FontWeight.bold)), Text('${seasonRank} • آخر 30 يومًا', style: TextStyle(color: accent))]))])),
      const SizedBox(height: 14),
      SegmentedButton<String>(segments: const [
        ButtonSegment(value: 'اليوم', label: Text('اليوم')),
        ButtonSegment(value: 'الأسبوع', label: Text('الأسبوع')),
        ButtonSegment(value: 'الشهر', label: Text('الشهر')),
        ButtonSegment(value: 'الموسم', label: Text('الموسم')),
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
                 : period == 'الموسم'
                ? !date.isAfter(now) && now.difference(date).inDays < 30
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
          if (rank != null && previousRank != null && rank != previousRank) {
            final improved = rank < previousRank!;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(improved ? 'مبروك! تقدمت إلى المركز $rank 🏆' : 'أحد المنافسين تجاوزك! أصبحت في المركز $rank. ارجع للمنافسة 💪')));
            });
          }
          if (rank != null) previousRank = rank;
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
                  return panel(child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => showPlayerProfile(uid, row['username'] as String? ?? 'لاعب'),
                    child: Row(children: [
                      SizedBox(width: 42, child: Text(medal, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${row['username']}${mine ? ' 🔨' : ''}', style: TextStyle(fontWeight: FontWeight.bold, color: mine ? violet : ink)),
                        Text('المستوى $playerLevel • ${titleForLevel(playerLevel)}', style: TextStyle(fontSize: 11, color: mine ? violet : Colors.black54)),
                        if (badges.isNotEmpty) Wrap(spacing: 4, runSpacing: 2, children: badges.map((badge) => Text(badge, style: const TextStyle(fontSize: 10, color: Colors.black54))).toList()),
                      ])),
                      Text(fmt(row['seconds'] as int), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ]),
                  ));
                }),
              ]);
            },
          );
        },
      ),
    ]);
  }

  Widget missions() {
    final today = dayKey(DateTime.now());
    final claimed = chestClaimedDay == today;
    final tasks = [
      {'title': 'ابدأ يومك', 'subtitle': 'ذاكر 30 دقيقة اليوم', 'done': todaySeconds >= 1800, 'icon': Icons.timer},
      {'title': 'جلسات متتالية', 'subtitle': 'أكمل جلستين اليوم', 'done': todaySessions >= 2, 'icon': Icons.repeat},
      {'title': 'ساعة إنجاز', 'subtitle': 'اجمع 60 دقيقة مذاكرة', 'done': todaySeconds >= 3600, 'icon': Icons.bolt},
    ];
    final completed = tasks.where((task) => task['done'] == true).length;
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('المهام اليومية', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
      const Text('مهام بسيطة تساعدك تحافظ على تقدمك.', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 14),
      panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('تقدم اليوم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          Text('$completed / 3', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: completed / 3, minHeight: 9, borderRadius: BorderRadius.circular(12), color: accent),
        const SizedBox(height: 8),
        Text('وقت اليوم: ${fmt(todaySeconds)} • الجلسات: $todaySessions'),
      ])),
      const SizedBox(height: 12),
      ...tasks.map((task) => panel(child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(backgroundColor: (task['done'] as bool) ? mint.withOpacity(.18) : accent.withOpacity(.12),
          child: Icon(task['done'] as bool ? Icons.check : task['icon'] as IconData, color: (task['done'] as bool) ? Colors.green : accent)),
        title: Text(task['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(task['subtitle'] as String),
        trailing: Icon(task['done'] as bool ? Icons.check_circle : Icons.lock_clock, color: (task['done'] as bool) ? Colors.green : Colors.grey),
      ))),
      const SizedBox(height: 12),
      panel(child: Column(children: [
        const Icon(Icons.card_giftcard_rounded, size: 48, color: Color(0xFFFFB703)),
        const SizedBox(height: 8),
        const Text('صندوق مكافأة اليوم', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Text('أكمل جلستين واجمع ساعة مذاكرة لتحصل على 20 نقطة إضافية.'),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: FilledButton.icon(
          onPressed: dailyChestReady && !claimed ? claimDailyChest : null,
          icon: Icon(claimed ? Icons.check : Icons.redeem),
          label: Text(claimed ? 'تم استلام المكافأة' : dailyChestReady ? 'افتح الصندوق' : 'أكمل المهام لفتح الصندوق'),
        )),
      ])),
    ]);
  }
  Widget progressMap() {
    final stages = [
      ['🌱 بداية الطريق', 'المستويات 1–10', 1, 10],
      ['📘 وادي المعرفة', 'المستويات 11–25', 11, 25],
      ['⚔️ قلعة التركيز', 'المستويات 26–50', 26, 50],
      ['💎 قمة العباقرة', 'المستويات 51–75', 51, 75],
      ['👑 مملكة الأساطير', 'المستويات 76–100', 76, 100],
    ];
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('خريطة التقدم', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
      const Text('كل مرحلة تفتح مع تطور مستواك.', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 14),
      ...stages.map((stage) {
        final unlocked = currentLevel >= (stage[2] as int);
        final complete = currentLevel >= (stage[3] as int);
        return panel(child: Row(children: [
          CircleAvatar(radius: 25, backgroundColor: unlocked ? accent.withOpacity(.13) : Colors.black.withOpacity(.05),
            child: Text((stage[0] as String).split(' ').first, style: const TextStyle(fontSize: 22))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(stage[0] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(stage[1] as String, style: const TextStyle(color: Colors.black54, fontSize: 12)),
          ])),
          Icon(complete ? Icons.verified : unlocked ? Icons.lock_open : Icons.lock_outline, color: unlocked ? accent : Colors.grey),
        ]));
      }),
      panel(child: Text('مستواك الحالي: $currentLevel • $currentTitle', style: const TextStyle(fontWeight: FontWeight.bold))),
    ]);
  }

  Widget teamLeaderboard() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance.collection('teams').snapshots(),
    builder: (context, teamSnapshot) {
      if (teamSnapshot.hasError) return panel(child: const Text('تعذر تحميل ترتيب الفرق.'));
      if (!teamSnapshot.hasData) return const Center(child: CircularProgressIndicator());
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('study_sessions').orderBy('createdAt', descending: true).limit(500).snapshots(),
        builder: (context, sessionSnapshot) {
          final now = DateTime.now();
          final secondsByUser = <String, int>{};
          for (final doc in sessionSnapshot.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
            final data = doc.data(); final stamp = data['createdAt']; final uid = data['uid'] as String? ?? '';
            if (stamp is Timestamp && !stamp.toDate().isAfter(now) && now.difference(stamp.toDate()).inDays < 30) {
              secondsByUser[uid] = (secondsByUser[uid] ?? 0) + ((data['seconds'] as num?)?.toInt() ?? 0);
            }
          }
          final rows = teamSnapshot.data!.docs.map((doc) {
            final data = doc.data();
            final members = (data['members'] as List? ?? []).whereType<String>();
            final score = members.fold<int>(0, (sum, uid) => sum + (secondsByUser[uid] ?? 0));
            return {'name': data['name'] as String? ?? 'فريق', 'score': score, 'count': members.length};
          }).toList()..sort((a,b) => (b['score'] as int).compareTo(a['score'] as int));
          if (rows.isEmpty) return panel(child: const Text('لا توجد فرق بعد. أنشئ أول فريق!'));
          return Column(children: rows.take(10).toList().asMap().entries.map((entry) {
            final row = entry.value;
            final index = entry.key;
            return panel(child: Row(children: [
              SizedBox(width: 34, child: Text(index == 0 ? '🏆' : '${index + 1}.', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18))),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${row['count']} أعضاء', style: const TextStyle(color: Colors.black54, fontSize: 11)),
              ])),
              Text(fmt(row['score'] as int), style: const TextStyle(fontWeight: FontWeight.bold)),
            ]));
          }).toList());
        },
      );
    },
  );

  Widget competitions() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('التحديات والفرق', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
      panel(child: Column(children: [
        const Icon(Icons.groups_rounded, size: 44, color: violet),
        const Text('سجّل الدخول للمنافسة مع أصدقائك.'),
        FilledButton(onPressed: () => setState(() => tab = 4), child: const Text('الذهاب للحساب')),
      ])),
    ]);
    return ListView(padding: const EdgeInsets.all(18), children: [
      const Text('التحديات والفرق', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink)),
      const Text('نافس أصحابك وكون فريقك.', style: TextStyle(color: Colors.black54)),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: openChallengeDialog, icon: const Icon(Icons.flag), label: const Text('تحدي لاعب'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(onPressed: createTeam, icon: const Icon(Icons.group_add), label: const Text('إنشاء فريق'))),
      ]),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: joinTeam, icon: const Icon(Icons.login), label: const Text('الانضمام برمز فريق')),
      const SizedBox(height: 14),
      const Text('دعوات ومبارياتك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('challenges').where('members', arrayContains: user.uid).limit(50).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return panel(child: const Text('تعذر تحميل التحديات. تحقق من نشر قواعد Firestore.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return panel(child: const Text('لا توجد تحديات حتى الآن. أرسل أول دعوة!'));
          final docs = snapshot.data!.docs.toList()..sort((a,b) {
            final ad = a.data()['createdAt']; final bd = b.data()['createdAt'];
            final at = ad is Timestamp ? ad.millisecondsSinceEpoch : 0;
            final bt = bd is Timestamp ? bd.millisecondsSinceEpoch : 0;
            return bt.compareTo(at);
          });
          return Column(children: docs.map((doc) {
            final data = doc.data();
            final incoming = data['toUid'] == user.uid;
            final status = data['status'] as String? ?? 'pending';
            final other = incoming ? data['fromName'] : data['toName'];
            return panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('تحدي مع $other', style: const TextStyle(fontWeight: FontWeight.bold)),
              Text('المدة: ${data['durationHours']} ساعة • الحالة: ${status == 'pending' ? 'بانتظار الرد' : status == 'accepted' ? 'مقبول' : status == 'declined' ? 'مرفوض' : status}'),
              if (incoming && status == 'pending') Row(children: [
                TextButton(onPressed: () => answerChallenge(doc.id, 'declined'), child: const Text('رفض')),
                const SizedBox(width: 8),
                FilledButton(onPressed: () => answerChallenge(doc.id, 'accepted'), child: const Text('قبول')),
              ]),
              if (status == 'accepted') const Text('التحدي مقبول. نتيجة الفوز تحتاج تحققًا موثوقًا من جلسات الطرفين.', style: TextStyle(color: Colors.black54, fontSize: 12)),
            ]));
          }).toList());
        },
      ),
      const SizedBox(height: 12),
      const Text('ترتيب الفرق • آخر 30 يومًا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      teamLeaderboard(),
      const SizedBox(height: 12),
      const Text('فريقي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('teams').where('members', arrayContains: user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return panel(child: const Text('تعذر تحميل الفرق. تحقق من قواعد Firestore.'));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.docs.isEmpty) return panel(child: const Text('لم تنضم إلى فريق بعد. أنشئ فريقًا أو استخدم رمز دعوة.'));
          return Column(children: snapshot.data!.docs.map((doc) {
            final data = doc.data();
            final memberIds = (data['members'] as List? ?? []).whereType<String>().toSet();
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance.collection('study_sessions').orderBy('createdAt', descending: true).limit(500).snapshots(),
              builder: (context, sessionSnapshot) {
                final scores = <String, int>{};
                final now = DateTime.now();
                for (final session in sessionSnapshot.data?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[]) {
                  final entry = session.data();
                  final stamp = entry['createdAt'];
                  final uid = entry['uid'] as String? ?? '';
                  if (stamp is Timestamp && memberIds.contains(uid) && !stamp.toDate().isAfter(now) && now.difference(stamp.toDate()).inDays < 30) {
                    scores[uid] = (scores[uid] ?? 0) + ((entry['seconds'] as num?)?.toInt() ?? 0);
                  }
                }
                final sorted = scores.entries.toList()..sort((a,b) => b.value.compareTo(a.value));
                return panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const CircleAvatar(child: Icon(Icons.groups)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(data['name'] as String? ?? 'فريق', style: const TextStyle(fontWeight: FontWeight.bold))),
                    Text('${memberIds.length} أعضاء', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                  ]),
                  const SizedBox(height: 6),
                  Text('رمز الانضمام: ${data['inviteCode'] ?? '------'}', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
                  const Divider(),
                  const Text('ترتيب أعضاء الفريق • آخر 30 يومًا', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  if (sorted.isEmpty) const Text('ابدأوا المذاكرة لتظهر النتائج.'),
                  ...sorted.take(5).toList().asMap().entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(children: [
                      Text('${entry.key + 1}. '),
                      Expanded(child: Text(entry.value.key == user.uid ? '${username} 🔨' : entry.value.key)),
                      Text(fmt(entry.value.value), style: const TextStyle(fontWeight: FontWeight.bold)),
                    ]),
                  )),
                ]));
              },
            );
          }).toList());
        },
      ),
      panel(child: const Text('نظام الفرق والتحديات الأساسي جاهز للدعوات والعضوية. إعلان الفائزين وترتيب الفرق يحتاج تحققًا من جهة الخادم لمنع التلاعب.')),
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
      const SizedBox(height: 14),
      panel(child: Row(children: [const Icon(Icons.map, color: violet), const SizedBox(width: 8), const Expanded(child: Text('اكتشف خريطة المراحل الخمس وتقدمك نحو القمة.')), TextButton(onPressed: () => setState(() => tab = 7), child: const Text('افتح الخريطة'))])),
      const SizedBox(height: 8),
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

  Widget profile() {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(padding: const EdgeInsets.all(18), children: [
    panel(child: Column(children: [
      CircleAvatar(radius: 42, backgroundColor: accent.withOpacity(.13), child: Icon(activeTheme == 'crown' ? Icons.workspace_premium : Icons.person, size: 44, color: accent)),
      const SizedBox(height: 12),
      Text('$username 🔨', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      Text('المستوى $currentLevel • $currentTitle', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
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
      const Text('إنجازاتك', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      Text('رتبتك الموسمية: $seasonRank', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
      Text('أطول سلسلة مذاكرة: ${longestStudyStreak(history.map((e) { final d = DateTime.tryParse(e['date'] as String? ?? ''); return d == null ? '' : dayKey(d); }).where((e) => e.isNotEmpty).toList())} يوم'),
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
      const Text('إنجازات سرية تُفتح عند تحقيق شروط خاصة:', style: TextStyle(fontWeight: FontWeight.bold)),
      ...[
        if (history.any((e) { final d = DateTime.tryParse(e['date'] as String? ?? ''); return d != null && d.hour >= 5 && d.hour < 7; })) '🌅 مستيقظ الفجر',
        if (history.any((e) { final d = DateTime.tryParse(e['date'] as String? ?? ''); return d != null && d.hour >= 22; })) '🌙 حارس الليل',
        if (history.any((e) => ((e['seconds'] as num?)?.toInt() ?? 0) >= 10800)) '🧠 جلسة الماراثون',
        if (todaySessions >= 5) '🔥 يوم لا يُنسى',
      ].map((badge) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text(badge))),
      if (!history.any((e) { final d = DateTime.tryParse(e['date'] as String? ?? ''); return d != null && (d.hour < 7 || d.hour >= 22); })) const Text('🔒 ألقاب الوقت المبكر والمتأخر ما زالت سرية.', style: TextStyle(color: Colors.black54, fontSize: 12)),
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
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) persist(); }
  @override
  void dispose() { ticker?.cancel(); WidgetsBinding.instance.removeObserver(this); audioPlayer.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final pages = [timerPage(), leaderboard(), systems(), shop(), profile(), missions(), competitions(), progressMap()];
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
        NavigationDestination(icon: Icon(Icons.workspace_premium_outlined), selectedIcon: Icon(Icons.workspace_premium), label: 'الألقاب'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
        NavigationDestination(icon: Icon(Icons.task_alt), selectedIcon: Icon(Icons.task_alt), label: 'المهام'),
        NavigationDestination(icon: Icon(Icons.sports_esports_outlined), selectedIcon: Icon(Icons.sports_esports), label: 'المنافسات'),
        NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'الخريطة'),
      ]),
    );
  }
}).hasMatch(normalized)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسم مستخدم صحيحًا.')));
      return;
    }
    try {
      final db = FirebaseFirestore.instance;
      final nameDoc = await db.collection('usernames').doc(normalized).get();
      final targetUid = nameDoc.data()?['uid'] as String?;
      if (targetUid == null || targetUid == user.uid) throw StateError('invalid-player');
      final targetProfile = await db.collection('profiles').doc(targetUid).get();
      final targetName = targetProfile.data()?['username'] as String? ?? normalized;
      await db.collection('challenges').add({
        'fromUid': user.uid, 'fromName': username,
        'toUid': targetUid, 'toName': targetName,
        'members': [user.uid, targetUid],
        'durationHours': result['hours'],
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال دعوة التحدي! 🏁')));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لم نتمكن من إرسال الدعوة. تأكد من اسم اللاعب وإعدادات Firestore.')));
    }
  }
  Future<void> answerChallenge(String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection('challenges').doc(id).update({
        'status': status,
        'acceptedAt': FieldValue.serverTimestamp(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status == 'accepted' ? 'قبلت التحدي! بالتوفيق 🏁' : 'تم رفض الدعوة.')));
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
  void initState() { super.initState(); WidgetsBinding.instance.addObserver(this); load(); }
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    try { history = (jsonDecode(p.getString('history') ?? '[]') as List).map((e) => Map<String,dynamic>.from(e)).toList(); } catch (_) { history = []; }
    baseSeconds = p.getInt('baseSeconds') ?? 0;
    totalSeconds = p.getInt('totalSeconds') ?? 0;
    spentPoints = p.getInt('spentPoints') ?? 0;
    bonusPoints = p.getInt('bonusPoints') ?? 0;
    chestClaimedDay = p.getString('chestClaimedDay') ?? '';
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
    await p.setInt('bonusPoints', bonusPoints);
    await p.setString('chestClaimedDay', chestClaimedDay);
    await p.setStringList('inventory', inventory);
    await p.setString('activeTheme', activeTheme);
    await p.setString('mode', mode);
    await p.setInt('targetSeconds', target ?? -1);
    await p.setBool('running', running);
    await p.setBool('soundOn', soundOn);
    if (startedAt == null) { await p.remove('startedAt'); } else { await p.setInt('startedAt', startedAt!); }
    await p.setString('history', jsonEncode(history));
  }
  Future<void> playEffect(String file) async {
    if (!soundOn) return;
    try {
      await audioPlayer.stop();
      await audioPlayer.play(AssetSource('audio/$file.wav'), volume: .85);
    } catch (_) {}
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
    playEffect('complete');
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
                  return panel(child: Row(children: [
                    SizedBox(width: 42, child: Text(medal, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${row['username']}${mine ? ' 🔨' : ''}', style: TextStyle(fontWeight: FontWeight.bold, color: mine ? violet : ink)),
                      Text('المستوى $playerLevel • ${titleForLevel(playerLevel)}', style: TextStyle(fontSize: 11, color: mine ? violet : Colors.black54)),
                      if (badges.isNotEmpty) Wrap(spacing: 4, runSpacing: 2, children: badges.map((badge) => Text(badge, style: const TextStyle(fontSize: 10, color: Colors.black54))).toList()),
                    ])),
                    Text(fmt(row['seconds'] as int), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]));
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
      const SizedBox(height: 14),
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

  Widget profile() {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(padding: const EdgeInsets.all(18), children: [
    panel(child: Column(children: [
      CircleAvatar(radius: 42, backgroundColor: accent.withOpacity(.13), child: Icon(activeTheme == 'crown' ? Icons.workspace_premium : Icons.person, size: 44, color: accent)),
      const SizedBox(height: 12),
      Text('$username 🔨', style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      Text('المستوى $currentLevel • $currentTitle', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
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
      const Text('إنجازاتك', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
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
  void didChangeAppLifecycleState(AppLifecycleState state) { if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) persist(); }
  @override
  void dispose() { ticker?.cancel(); WidgetsBinding.instance.removeObserver(this); audioPlayer.dispose(); super.dispose(); }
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
        NavigationDestination(icon: Icon(Icons.workspace_premium_outlined), selectedIcon: Icon(Icons.workspace_premium), label: 'الألقاب'),
        NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'حسابي'),
      ]),
    );
  }
}