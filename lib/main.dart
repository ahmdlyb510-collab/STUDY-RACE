import 'dart:async';
import 'package:flutter/material.dart';

void main() => runApp(const StudyRaceApp());

class StudyRaceApp extends StatelessWidget {
  const StudyRaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'STUDY RACE',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF6658D3), useMaterial3: true),
      home: const Directionality(textDirection: TextDirection.rtl, child: HomePage()),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int tab = 0;
  int seconds = 0;
  int? target;
  Timer? timer;
  bool running = false;
  String mode = '50 + 10';
  final List<String> modes = ['25 + 5', '30 + 5', '50 + 10', '90 + 15', 'مخصص'];

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String format(int value) {
    final h = value ~/ 3600;
    final m = (value % 3600) ~/ 60;
    final s = value % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void start() {
    if (running) return;
    setState(() => running = true);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (target != null && seconds >= target!) {
          timer?.cancel();
          running = false;
        } else {
          seconds++;
        }
      });
    });
  }

  void pause() {
    timer?.cancel();
    setState(() => running = false);
  }

  void reset() {
    timer?.cancel();
    setState(() { running = false; seconds = 0; target = null; });
  }

  Widget timerPage() => ListView(padding: const EdgeInsets.all(20), children: [
    const SizedBox(height: 12),
    const Text('جاهز تحقق إنجاز جديد؟', textAlign: TextAlign.center,
      style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
    const SizedBox(height: 28),
    Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(children: [
      const Text('وقت المذاكرة', style: TextStyle(fontSize: 17)),
      const SizedBox(height: 12),
      Text(format(seconds), style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, fontFeatures: [])),
      const SizedBox(height: 20),
      Wrap(alignment: WrapAlignment.center, spacing: 10, children: [
        FilledButton.icon(onPressed: running ? pause : start,
          icon: Icon(running ? Icons.pause : Icons.play_arrow),
          label: Text(running ? 'إيقاف مؤقت' : 'ابدأ المذاكرة')),
        OutlinedButton.icon(onPressed: reset, icon: const Icon(Icons.refresh), label: const Text('إعادة')),
      ]),
    ]))),
    const SizedBox(height: 18),
    const Text('نظام المذاكرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
    const SizedBox(height: 8),
    Wrap(spacing: 8, children: modes.map((m) => ChoiceChip(
      label: Text(m), selected: mode == m, onSelected: (_) {
        setState(() {
          mode = m;
          final parts = m.split(' + ');
          target = parts.length == 2 ? int.tryParse(parts[0])! * 60 : null;
          seconds = 0;
        });
      })).toList()),
    const SizedBox(height: 12),
    const Text('ابدأ جلسة مذاكرة وسجّل وقتك. الأنظمة هنا واجهة أولية، ولا تتم مزامنة النتائج بين الأجهزة بعد.')
  ]);

  Widget leaderboard() {
    final people = [
      ['SALMA', '12:45:10', '🥇'],
      ['OMAR', '10:20:05', '🥈'],
      ['NOUR', '08:15:40', '🥉'],
      ['YOUSEF', format(seconds), '🔨'],
      ['ALI', '04:10:00', ''],
    ];
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text('لوحة المتصدرين', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      SegmentedButton<String>(segments: const [
        ButtonSegment(value: 'اليوم', label: Text('اليوم')),
        ButtonSegment(value: 'الأسبوع', label: Text('الأسبوع')),
        ButtonSegment(value: 'الشهر', label: Text('الشهر')),
      ], selected: const {'اليوم'}, onSelectionChanged: (_) {}),
      const SizedBox(height: 12),
      ...List.generate(people.length, (i) => Card(child: ListTile(
        leading: Text(people[i][2], style: const TextStyle(fontSize: 24)),
        title: Text(people[i][0], style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: Text(people[i][1]),
      ))),
      const Text('الترتيب المعروض تجريبي؛ يلزم ربط قاعدة بيانات لحساب ترتيب حقيقي.')
    ]);
  }

  Widget systems() => ListView(padding: const EdgeInsets.all(16), children: [
    const Text('أنظمة المذاكرة', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
    ...modes.map((m) => Card(child: ListTile(
      leading: const Icon(Icons.timer_outlined),
      title: Text(m),
      subtitle: Text(m == 'مخصص' ? 'اضبط نظامك لاحقاً' : 'مذاكرة + راحة بالدقائق'),
      trailing: const Icon(Icons.chevron_left),
      onTap: () => setState(() { mode = m; tab = 0; }),
    )))
  ]);

  Widget shop() => const Center(child: Padding(
    padding: EdgeInsets.all(24),
    child: Text('متجر النقاط\nسيتم تفعيله بعد إضافة الحسابات وقاعدة البيانات.',
      textAlign: TextAlign.center, style: TextStyle(fontSize: 20)),
  ));

  Widget profile() => const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    CircleAvatar(radius: 38, child: Icon(Icons.person, size: 42)),
    SizedBox(height: 12),
    Text('YOUSEF 🔨', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
    Text('حساب صاحب التطبيق - واجهة تجريبية'),
    SizedBox(height: 12),
    Text('تسجيل Google والاسم الفريد غير مفعّلين بعد.'),
  ]));

  @override
  Widget build(BuildContext context) {
    final pages = [timerPage(), leaderboard(), systems(), shop(), profile()];
    return Scaffold(
      appBar: AppBar(title: const Text('STUDY RACE'), centerTitle: true),
      body: pages[tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.timer), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.leaderboard), label: 'المتصدرون'),
          NavigationDestination(icon: Icon(Icons.school), label: 'الأنظمة'),
          NavigationDestination(icon: Icon(Icons.store), label: 'المتجر'),
          NavigationDestination(icon: Icon(Icons.person), label: 'حسابي'),
        ],
      ),
    );
  }
}
