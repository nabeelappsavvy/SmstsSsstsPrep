import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'services/services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Services.init();
  runApp(const App());
}

class Q {
  final String id, topic, question, explanation;
  final List<String> tracks, options;
  final int answer;
  Q.fromJson(Map<String, dynamic> j)
      : id = j['id'], topic = j['topic'], question = j['question'],
        explanation = j['explanation'],
        tracks = List<String>.from(j['tracks']),
        options = List<String>.from(j['options']), answer = j['answer'];
}

Future<List<Q>> loadBank() async {
  final raw = await rootBundle.loadString('assets/questions.json');
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return (j['questions'] as List).map((e) => Q.fromJson(e)).toList();
}

const navy = Color(0xFF0B1F4B), red = Color(0xFFC8102E);
class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext c) => MaterialApp(
        title: 'SMSTS SSSTS Test Prep',
        theme: ThemeData(colorSchemeSeed: navy, useMaterial3: true),
        home: const Home(),
      );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  List<Q> bank = [];
  bool bankError = false;
  String track = 'smsts';
  Map<String, int> answered = {}, correct = {}, bestMock = {};
  @override
  void initState() {
    super.initState();
    loadBank().then((b) { if (mounted) setState(() => bank = b); })
        .catchError((_) { if (mounted) setState(() => bankError = true); });
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final t in ['smsts', 'sssts', 'refresher']) {
        answered[t] = p.getInt('ans_$t') ?? 0;
        correct[t] = p.getInt('cor_$t') ?? 0;
        bestMock[t] = p.getInt('best_$t') ?? 0;
      }
    });
  }

  List<Q> get pool => bank.where((q) => q.tracks.contains(track)).toList();
  String label(String t) =>
      {'smsts': 'SMSTS', 'sssts': 'SSSTS', 'refresher': 'Refresher'}[t]!;

  void _go(Widget w) => Navigator.push(c(), MaterialPageRoute(builder: (_) => w))
      .then((_) => _loadProgress());
  BuildContext c() => context;

  @override
  Widget build(BuildContext context) {
    final a = answered[track] ?? 0, co = correct[track] ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('SMSTS + SSSTS Test Prep'),
          actions: [IconButton(icon: const Icon(Icons.settings),
              onPressed: () => _go(const Settings()))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('UK site safety practice', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        if (bankError) const Card(child: ListTile(title: Text('Questions failed to load'), subtitle: Text('Please restart the app.'))),
        const SizedBox(height: 12),
        SegmentedButton<String>(
          segments: ['smsts', 'sssts', 'refresher']
              .map((t) => ButtonSegment(value: t, label: Text(label(t)))).toList(),
          selected: {track},
          onSelectionChanged: (s) => setState(() => track = s.first),
        ),
        const SizedBox(height: 16),
        Card(child: ListTile(
          title: Text('${pool.length} questions • $a answered'),
          subtitle: Text(a == 0 ? 'Start practising below'
              : '${(100 * co / a).round()}% correct • Best mock ${bestMock[track]}%'),
        )),
        const SizedBox(height: 12),
        FilledButton(onPressed: bank.isEmpty ? null
            : () => _go(Quiz(pool: pool, track: track, mock: false)),
            child: const Text('Practice 10 questions')),
        const SizedBox(height: 8),
        FilledButton.tonal(onPressed: bank.isEmpty ? null
            : () => _go(Quiz(pool: pool, track: track, mock: true)),
            child: const Text('Timed mock exam (25 questions, 45 min)')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: bank.isEmpty ? null
            : () => _go(Flashcards(pool: pool)),
            child: const Text('Flashcards')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: () => _go(const Paywall()),
            child: const Text('Go Premium — no ads, unlimited mocks')),
        // Adaptive banner mounts here once AdMob prod units land (free only).
        const Padding(padding: EdgeInsets.only(top: 24),
            child: Text(AppConfig.disclaimer, style: TextStyle(fontSize: 12))),
      ]),
    );
  }
}

class Quiz extends StatefulWidget {
  final List<Q> pool; final String track; final bool mock;
  const Quiz({super.key, required this.pool, required this.track, required this.mock});
  @override
  State<Quiz> createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  late List<Q> qs;
  int i = 0, seconds = 45 * 60;
  final Map<int, int> picks = {};
  final Set<int> flagged = {};
  bool revealed = false, done = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    qs = List.of(widget.pool)..shuffle(Random());
    qs = qs.take(widget.mock ? 25 : 10).toList();
    if (widget.mock) {
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (seconds <= 0) { _finish(); } else { setState(() => seconds--); }
      });
    }
  }

  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  Future<void> _finish() async {
    if (done) return;
    timer?.cancel();
    final score = qs.asMap().entries.where((e) => picks[e.key] == e.value.answer).length;
    final p = await SharedPreferences.getInstance();
    await p.setInt('ans_${widget.track}', (p.getInt('ans_${widget.track}') ?? 0) + picks.length);
    await p.setInt('cor_${widget.track}', (p.getInt('cor_${widget.track}') ?? 0) + score);
    if (widget.mock) {
      final pct = (100 * score / qs.length).round();
      if (pct > (p.getInt('best_${widget.track}') ?? 0)) {
        await p.setInt('best_${widget.track}', pct);
      }
    }
    Services.tryShowInterstitial();
    if (mounted) setState(() => done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (done) {
      final score = qs.asMap().entries.where((e) => picks[e.key] == e.value.answer).length;
      return Scaffold(appBar: AppBar(title: const Text('Results')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text('Score: $score/${qs.length} (${(100 * score / qs.length).round()}%)',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const Text('Practice estimate only — not a guarantee of passing.'),
          ...qs.asMap().entries.map((e) => ExpansionTile(
            title: Text('${picks[e.key] == e.value.answer ? "✓" : "✗"} ${e.value.topic}'),
            children: [ListTile(title: Text(e.value.question),
              subtitle: Text('Correct: ${e.value.options[e.value.answer]}\n${e.value.explanation}'))])),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ]));
    }
    if (qs.isEmpty) {
      return Scaffold(appBar: AppBar(title: const Text('Practice')),
        body: const Center(child: Text('No questions available for this track yet.')));
    }
    final q = qs[i];
    return Scaffold(
      appBar: AppBar(title: Text(widget.mock
          ? 'Mock ${i + 1}/${qs.length} • ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
          : 'Practice ${i + 1}/${qs.length}'),
        actions: [IconButton(icon: Icon(flagged.contains(i) ? Icons.flag : Icons.flag_outlined),
            onPressed: () => setState(() => flagged.contains(i) ? flagged.remove(i) : flagged.add(i)))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Chip(label: Text(q.topic)),
        const SizedBox(height: 12),
        Text(q.question, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        ...q.options.asMap().entries.map((e) {
          Color? bg;
          if (revealed && e.key == q.answer) bg = Colors.green.shade100;
          if (revealed && picks[i] == e.key && e.key != q.answer) bg = Colors.red.shade100;
          return Card(color: bg, child: ListTile(
            title: Text(e.value),
            leading: Icon(picks[i] == e.key ? Icons.radio_button_checked : Icons.radio_button_off),
            onTap: revealed ? null : () => setState(() => picks[i] = e.key)));
        }),
        if (revealed) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(q.explanation)),
        Row(children: [
          if (i > 0) OutlinedButton(onPressed: () => setState(() { i--; revealed = false; }),
              child: const Text('Back')),
          const Spacer(),
          if (!widget.mock && !revealed)
            FilledButton(onPressed: picks[i] == null ? null : () => setState(() => revealed = true),
                child: const Text('Check answer')),
          if (widget.mock || revealed)
            FilledButton(
              onPressed: i + 1 < qs.length
                  ? () => setState(() { i++; revealed = false; }) : _finish,
              child: Text(i + 1 < qs.length ? 'Next' : 'Submit')),
        ]),
      ]),
    );
  }
}

class Flashcards extends StatefulWidget {
  final List<Q> pool;
  const Flashcards({super.key, required this.pool});
  @override
  State<Flashcards> createState() => _FlashcardsState();
}

class _FlashcardsState extends State<Flashcards> {
  int i = 0; bool flipped = false;
  @override
  Widget build(BuildContext context) {
    final topics = {for (final q in widget.pool) q.topic: q}.values.toList();
    if (topics.isEmpty) {
      return Scaffold(appBar: AppBar(title: const Text('Flashcards')),
        body: const Center(child: Text('No flashcards available yet.')));
    }
    final q = topics[i % topics.length];
    return Scaffold(appBar: AppBar(title: const Text('Flashcards')),
      body: Padding(padding: const EdgeInsets.all(16), child: Column(children: [
        Expanded(child: GestureDetector(
          onTap: () => setState(() => flipped = !flipped),
          child: Card(child: Center(child: Padding(padding: const EdgeInsets.all(24),
            child: Text(flipped ? q.explanation : '${q.topic}\n\nTap to reveal key facts',
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 18))))))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          OutlinedButton(onPressed: () => setState(() { i++; flipped = false; }),
              child: const Text('Still learning')),
          FilledButton(onPressed: () => setState(() { i++; flipped = false; }),
              child: const Text('Know it')),
        ]),
      ])));
  }
}

Future<void> _open(String url) async {
  final u = Uri.parse(url);
  if (await canLaunchUrl(u)) await launchUrl(u, mode: LaunchMode.externalApplication);
}

void _premiumUnavailable(BuildContext context) =>
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Premium is not available yet. Practice stays free.')));
class Paywall extends StatelessWidget {
  const Paywall({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Premium')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Unlimited mocks. Zero ads.', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      Card(child: ListTile(title: const Text('Monthly premium'),
          subtitle: const Text('Auto-renews until cancelled in store settings.'),
          trailing: FilledButton(onPressed: () => _premiumUnavailable(context), child: const Text('Subscribe')))),
      Card(child: ListTile(title: const Text('Lifetime premium'),
          subtitle: const Text('One payment, premium forever.'),
          trailing: FilledButton(onPressed: () => _premiumUnavailable(context), child: const Text('Buy')))),
      TextButton(onPressed: () => _premiumUnavailable(context), child: const Text('Restore purchases')),
      const Text('Your store will show the localised price before you confirm. '
          'Payment charged to your store account. Manage or cancel anytime in store settings.'),
      Wrap(children: [
        TextButton(onPressed: () => _open(AppConfig.termsUrl), child: const Text('Terms')),
        TextButton(onPressed: () => _open(AppConfig.privacyUrl), child: const Text('Privacy')),
        TextButton(onPressed: () => _open(AppConfig.eulaUrl), child: const Text('Apple EULA')),
      ]),
      const Text(AppConfig.disclaimer, style: TextStyle(fontSize: 12)),
    ]));
}

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool reminder = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(children: [
      ListTile(title: Text(Services.isPremium ? 'Premium active' : 'Free plan'),
          trailing: TextButton(onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const Paywall())), child: const Text('Upgrade'))),
      SwitchListTile(title: const Text('Daily study reminder (19:00)'), value: reminder,
          onChanged: (v) {
            // Fail-closed: never claim a reminder is set until the
            // notification service + premium state are wired.
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Daily reminders are not available yet.')));
          }),
      ListTile(title: const Text('Terms'), onTap: () => _open(AppConfig.termsUrl)),
      ListTile(title: const Text('Privacy'), onTap: () => _open(AppConfig.privacyUrl)),
      ListTile(title: const Text('Restore purchases'), onTap: () => _premiumUnavailable(context)),
      const ListTile(title: Text('About SMSTS / SSSTS'),
          subtitle: Text('SSSTS is for site supervisors; SMSTS is for site managers; '
              'refresher courses update both. ${AppConfig.disclaimer}')),
      const ListTile(title: Text('Version 1.0.1+2')),
    ]));
}
