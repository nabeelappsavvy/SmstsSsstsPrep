import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'config.dart';
import 'services/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // First frame first (L12): service init runs after runApp is scheduled,
  // never blocking the first frame on SDK/network work.
  runApp(const App());
  unawaited(Services.init());
}

class Q {
  final String id, topic, question, explanation;
  final List<String> tracks, options;
  final int answer;
  final bool focus; // CITB seven focus areas (SMSTS two-mark questions)
  Q._(this.id, this.topic, this.question, this.explanation, this.tracks,
      this.options, this.answer, [this.focus = false]);
  factory Q.fromJson(Map<String, dynamic> j) {
    // String-typed entries only (QA 2026-12-19): stringifying a JSON
    // null option produced the literal option text "null" in the UI.
    final rawOptions = j['options'];
    final rawTracks = j['tracks'];
    // Normalise padding at the boundary (QA 2026-12-20): fields are
    // stored trimmed, and id gets the same non-empty validation every
    // other field already had — a whitespace-only id survived before,
    // and padded ids/topics split dedupe and topic grouping.
    final options = rawOptions is List &&
            rawOptions.every((e) => e is String)
        ? rawOptions.cast<String>().map((e) => e.trim()).toList()
        : null;
    final tracks = rawTracks is List && rawTracks.every((e) => e is String)
        ? rawTracks.cast<String>()
        : null;
    final answer = j['answer'];
    final rawId = j['id'];
    final id = rawId is String ? rawId.trim() : null;
    final rawTopic = j['topic'];
    final topic = rawTopic is String ? rawTopic.trim() : null;
    final rawQuestion = j['question'];
    final question = rawQuestion is String ? rawQuestion.trim() : null;
    final rawExplanation = j['explanation'];
    final explanation =
        rawExplanation is String ? rawExplanation.trim() : null;
    // Validate (QA 2026-12-16): a malformed entry must be rejected here so
    // loadBank can skip it instead of crashing results (options[answer]).
    const knownTracks = {'smsts', 'sssts', 'refresher'};
    if (options == null || options.length != 4 ||
        options.any((o) => o.isEmpty) ||
        options.toSet().length != 4 ||
        tracks == null || tracks.isEmpty ||
        !tracks.every(knownTracks.contains) ||
        answer is! int || answer < 0 || answer > 3 ||
        question == null || question.isEmpty ||
        id == null || id.isEmpty ||
        topic == null || topic.isEmpty ||
        explanation == null || explanation.isEmpty) {
      throw FormatException('invalid question entry: ${j['id']}');
    }
    return Q._(id, topic, question, explanation, tracks,
        options, answer, j['focus'] == true);
  }
  Q shuffled(Random r) {
    final order = [0, 1, 2, 3]..shuffle(r);
    return Q._(id, topic, question, explanation, tracks,
        [for (final i in order) options[i]], order.indexOf(answer), focus);
  }
}

/// Parse a bank payload, skipping invalid/duplicate entries so one corrupt
/// question can never kill the whole bank (QA 2026-12-16).
List<Q> parseBank(String raw) {
  final j = jsonDecode(raw) as Map<String, dynamic>;
  final seen = <String>{};
  final out = <Q>[];
  for (final e in (j['questions'] as List? ?? const [])) {
    try {
      final q = Q.fromJson((e as Map).cast<String, dynamic>());
      if (seen.add(q.id)) out.add(q);
    } catch (_) {/* skip corrupt entry */}
  }
  if (out.isEmpty) throw const FormatException('question bank empty');
  return out;
}

/// Format-true mock shapes (CITB Site Safety Plus scheme rules, 2026:
/// SMSTS Appendix G Feb 2026; SSSTS Appendix C Sep 2026). SMSTS: 25 Q,
/// 32 marks (18x1 + 7x2 focus-area), 26 to pass, 35 min. SSSTS: 25 Q,
/// 30 marks, 24 to pass, 30 min (CITB does not publish the per-question
/// split; our practice split is 20x1 + 5x2). Refresher practice mock
/// follows the SSSTS-R shape; the real refresher exam matches the
/// candidate's original course (SMSTS-R = SMSTS shape).
class MockShape {
  final int questions, minutes, totalMarks, passMarks, twoMark;
  const MockShape(this.questions, this.minutes, this.totalMarks,
      this.passMarks, this.twoMark);
  String get summary =>
      '$questions questions • $totalMarks marks • $minutes min • '
      '$passMarks to pass';
}

const mockShapes = {
  'smsts': MockShape(25, 35, 32, 26, 7),
  'sssts': MockShape(25, 30, 30, 24, 5),
  'refresher': MockShape(25, 30, 30, 24, 5),
};

/// Build a mock paper: [MockShape.twoMark] two-mark questions (focus-area
/// topics first for SMSTS) + the rest one-mark, shuffled order, options
/// shuffled. Returns questions with parallel marks. Degrades gracefully
/// on a small pool (tests): takes what exists, marks still sum honestly.
(List<Q>, List<int>) selectMock(List<Q> pool, String track, Random r) {
  final shape = mockShapes[track] ?? mockShapes['sssts']!;
  final focus = pool.where((q) => q.focus).toList()..shuffle(r);
  final rest = pool.where((q) => !q.focus).toList()..shuffle(r);
  final two = <Q>[], one = <Q>[];
  // Two-mark slots prefer focus topics; top up from the rest if needed.
  for (final q in [...focus, ...rest]) {
    if (two.length < shape.twoMark) { two.add(q); } else { one.add(q); }
  }
  final picked = <(Q, int)>[
    for (final q in two) (q, 2),
    for (final q in one.take(shape.questions - two.length)) (q, 1),
  ]..shuffle(r);
  return (
    [for (final e in picked) e.$1.shuffled(r)],
    [for (final e in picked) e.$2],
  );
}

Future<List<Q>> loadBank() async =>
    parseBank(await rootBundle.loadString('assets/questions.json', cache: false));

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

class _HomeState extends State<Home> with WidgetsBindingObserver {
  List<Q> bank = [];
  bool bankError = false, bankLoading = true, _navLock = false;
  String track = 'smsts';
  Map<String, int> answered = {}, correct = {}, bestMock = {};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBank();
    _loadProgress();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // L6: background purchase/redemption unlocks without cold relaunch.
    if (state == AppLifecycleState.resumed) {
      Services.refreshOnForeground().then((_) {
        if (mounted) setState(() {});
      });
      _loadProgress();
    }
  }

  void _loadBank() {
    setState(() { bankLoading = true; bankError = false; });
    loadBank().then((b) {
      if (mounted) setState(() { bank = b; bankLoading = false; });
    }).catchError((_) {
      if (mounted) setState(() { bankError = true; bankLoading = false; });
    });
  }

  Future<void> _loadProgress() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      for (final t in ['smsts', 'sssts', 'refresher']) {
        // Type-drift safe + clamped (QA 2026-12-16): corrupt prefs can
        // neither crash home nor show >100% / negative progress.
        final a = Services.safeInt(p, 'ans_$t').clamp(0, 1 << 30);
        answered[t] = a;
        correct[t] = Services.safeInt(p, 'cor_$t').clamp(0, a);
        bestMock[t] = Services.safeInt(p, 'best_$t').clamp(0, 100);
      }
    });
  }

  List<Q> get pool => bank.where((q) => q.tracks.contains(track)).toList();
  String label(String t) =>
      {'smsts': 'SMSTS', 'sssts': 'SSSTS', 'refresher': 'Refresher'}[t]!;

  void _go(Widget w) {
    if (_navLock) return; // double-tap pushes one route (QA 2026-12-16)
    _navLock = true;
    Navigator.push(context, MaterialPageRoute(builder: (_) => w))
        .then((_) => _loadProgress())
        .whenComplete(() => _navLock = false);
  }

  /// Free tier: 1 mock per track (SPEC); premium unlimited. Unknown
  /// entitlement never walls a possible payer (L1/L3).
  Future<void> _goMock() async {
    if (_navLock) return;
    final p = await SharedPreferences.getInstance();
    final rawUsed = Services.safeInt(p, 'mock_done_$track');
    // Corrupt negative counter is drift, not credit: fail closed on the
    // free-tier counter only (premium/unknown paths below unaffected).
    final used = rawUsed < 0 ? 1 : rawUsed;
    if (!mounted) return;
    if (Services.premiumKnown && !Services.isPremium && used >= 1) {
      _go(const Paywall());
    } else if (Services.premiumKnown && !Services.isPremium) {
      // Count the free mock when it STARTS, not only on submit:
      // abandon-and-restart must not refund the allowance (QA 2026-12-18).
      await p.setInt('mock_done_$track', used + 1);
      if (!mounted) return;
      _go(Quiz(pool: pool, track: track, mock: true, mockCounted: true));
    } else if (!Services.premiumKnown && used >= 1) {
      // Entitlement unknown: refresh once; still unknown -> allow rather
      // than wall a possible payer on an outage.
      await Services.refreshOnForeground();
      if (!mounted) return;
      if (Services.premiumKnown && !Services.isPremium) {
        _go(const Paywall());
        return;
      }
      _go(Quiz(pool: pool, track: track, mock: true));
    } else {
      _go(Quiz(pool: pool, track: track, mock: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = answered[track] ?? 0, co = correct[track] ?? 0;
    final premium = Services.premiumKnown && Services.isPremium;
    return Scaffold(
      appBar: AppBar(title: const Text('SMSTS + SSSTS Test Prep'),
          actions: [IconButton(icon: const Icon(Icons.settings),
              onPressed: () => _go(const Settings()))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('UK site safety practice', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        if (Services.forceUpdateRequired)
          const Card(child: ListTile(
              title: Text('Update required'),
              subtitle: Text('Please update the app to continue.'))),
        if (bankError) Card(child: ListTile(
            title: const Text('Questions failed to load'),
            subtitle: const Text('Check your connection and try again.'),
            trailing: TextButton(onPressed: _loadBank, child: const Text('Retry')))),
        const SizedBox(height: 12),
        // Wrap chips instead of a fixed segmented row: no overflow at
        // 320pt / large text scales (hard visual gate, QA 2026-12-16).
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in ['smsts', 'sssts', 'refresher'])
            ChoiceChip(label: Text(label(t)), selected: track == t,
                onSelected: (_) => setState(() => track = t)),
        ]),
        const SizedBox(height: 16),
        Card(child: ListTile(
          leading: bankLoading
              ? const SizedBox(width: 20, height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : null,
          title: Text(bankLoading
              ? 'Loading questions…'
              : '${pool.length} questions • $a answered'),
          subtitle: Text(a == 0 ? 'Start practising below'
              : '${(100 * co / a).round()}% correct • Best mock ${bestMock[track]}%'),
        )),
        const SizedBox(height: 12),
        FilledButton(onPressed: bank.isEmpty || Services.forceUpdateRequired
                ? null
                : () => _go(Quiz(pool: pool, track: track, mock: false)),
            child: const Text('Practice 10 questions')),
        const SizedBox(height: 8),
        FilledButton.tonal(
            onPressed:
                bank.isEmpty || Services.forceUpdateRequired ? null : _goMock,
            child: Text('Timed mock exam (${mockShapes[track]!.summary})')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: bank.isEmpty || Services.forceUpdateRequired
                ? null
                : () => _go(Flashcards(pool: pool)),
            child: const Text('Flashcards')),
        if (!premium) ...[
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => _go(const Paywall()),
              child: const Text('Go Premium — no ads, unlimited mocks')),
        ],
        // Adaptive banner (free only, and only once entitlement is
        // definitively known non-premium; premium never loads ads).
        if (!premium) const BannerSlot(),
        const Padding(padding: EdgeInsets.only(top: 24),
            child: Text(AppConfig.disclaimer, style: TextStyle(fontSize: 12))),
      ]),
    );
  }
}

class Quiz extends StatefulWidget {
  final List<Q> pool; final String track; final bool mock;
  final bool mockCounted; // free allowance already consumed at start
  const Quiz({super.key, required this.pool, required this.track,
      required this.mock, this.mockCounted = false});
  @override
  State<Quiz> createState() => _QuizState();
}

class _QuizState extends State<Quiz> {
  late List<Q> qs;
  late List<int> marks; // parallel to qs; 1 each in practice
  int i = 0, seconds = 0;
  MockShape get shape => mockShapes[widget.track] ?? mockShapes['sssts']!;
  int get totalMarks => marks.fold(0, (a, b) => a + b);
  int get earnedMarks => qs.asMap().entries
      .where((e) => picks[e.key] == e.value.answer)
      .fold(0, (a, e) => a + marks[e.key]);
  final Map<int, int> picks = {};
  final Set<int> flagged = {}, revealedSet = {};
  bool done = false, _finishing = false, _navLock = false;
  Timer? timer;
  DateTime? _deadline;
  bool get revealed => revealedSet.contains(i);
  @override
  void initState() {
    super.initState();
    final r = Random();
    // Options shuffled per question (QA 2026-12-16): answer position in
    // the bank must never be learnable. (Longest-answer content bias is
    // a separate bank-rewrite item; shuffling does not fix that.)
    if (widget.mock) {
      final paper = selectMock(widget.pool, widget.track, r);
      qs = paper.$1;
      marks = paper.$2;
      seconds = shape.minutes * 60;
    } else {
      qs = (List.of(widget.pool)..shuffle(r))
          .take(10)
          .map((q) => q.shuffled(r))
          .toList();
      marks = List.filled(qs.length, 1);
    }
    if (widget.mock) {
      // Wall-clock deadline (QA 2026-12-16): backgrounding/timer throttling
      // cannot silently extend the exam; remaining derives from deadline.
      _deadline = DateTime.now().add(Duration(minutes: shape.minutes));
      timer = Timer.periodic(const Duration(seconds: 1), (_) {
        final left = _deadline!.difference(DateTime.now()).inSeconds;
        if (left <= 0) {
          seconds = 0;
          _finish(force: true);
        } else if (mounted) {
          // Tick down, but never show more than the wall-clock deadline
          // allows (background suspension jumps straight to true left).
          setState(() => seconds = left < seconds - 1 ? left : seconds - 1);
        }
      });
    }
  }

  @override
  void dispose() { timer?.cancel(); super.dispose(); }

  void _step(int delta) {
    if (_navLock) return; // double-tap Next/Back moves one question
    _navLock = true;
    setState(() => i = (i + delta).clamp(0, qs.length - 1));
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _navLock = false);
  }

  Future<void> _finish({bool force = false}) async {
    if (done || _finishing) return;
    final unanswered = qs.length - picks.length;
    if (!force && widget.mock && unanswered > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Submit mock?'),
          content: Text('$unanswered question(s) unanswered. '
              'Unanswered questions score zero.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false),
                child: const Text('Keep going')),
            FilledButton(onPressed: () => Navigator.pop(c, true),
                child: const Text('Submit')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    _finishing = true; // set before any await: double-submit counts once
    timer?.cancel();
    final score = qs.asMap().entries.where((e) => picks[e.key] == e.value.answer).length;
    final p = await SharedPreferences.getInstance();
    await p.setInt('ans_${widget.track}',
        Services.safeInt(p, 'ans_${widget.track}') + picks.length);
    await p.setInt('cor_${widget.track}',
        Services.safeInt(p, 'cor_${widget.track}') + score);
    if (widget.mock) {
      // Best score is recorded for EVERY completed mock (QA 2026-12-20):
      // it used to sit inside the !mockCounted branch, so the free
      // user's first mock — counted at start in _goMock — never updated
      // the Home best score. Only the allowance increment is conditional.
      if (!widget.mockCounted) {
        await p.setInt('mock_done_${widget.track}',
            Services.safeInt(p, 'mock_done_${widget.track}') + 1);
      }
      final pct = totalMarks == 0 ? 0 : (100 * earnedMarks / totalMarks).round();
      if (pct > Services.safeInt(p, 'best_${widget.track}')) {
        await p.setInt('best_${widget.track}', pct);
      }
    }
    if (mounted) setState(() => done = true);
    // Interstitial only after results are on screen (SPEC), never before.
    Services.tryShowInterstitial();
  }

  @override
  Widget build(BuildContext context) {
    if (done) {
      final score = qs.asMap().entries.where((e) => picks[e.key] == e.value.answer).length;
      final pct = totalMarks == 0 ? 0 : (100 * earnedMarks / totalMarks).round();
      final byTopic = <String, List<int>>{};
      for (final e in qs.asMap().entries) {
        final v = byTopic.putIfAbsent(e.value.topic, () => [0, 0]);
        v[1]++;
        if (picks[e.key] == e.value.answer) v[0]++;
      }
      return Scaffold(appBar: AppBar(title: const Text('Results')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text(widget.mock
                  ? 'Score: $earnedMarks/$totalMarks marks ($pct%)'
                  : 'Score: $score/${qs.length} ($pct%)',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(widget.mock
              ? 'Practice estimate only — not a guarantee of passing. '
                  'The real exam needs ${shape.passMarks} of '
                  '${shape.totalMarks} marks; you scored $earnedMarks '
                  '($score/${qs.length} questions correct).'
              : 'Practice estimate only — not a guarantee of passing.'),
          const SizedBox(height: 8),
          for (final e in byTopic.entries)
            ListTile(dense: true, title: Text(e.key),
                trailing: Text('${e.value[0]}/${e.value[1]}')),
          const Divider(),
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
        Wrap(spacing: 8, runSpacing: 8, children: [
          Chip(label: Text(q.topic)),
          if (widget.mock)
            Chip(label: Text(marks[i] == 2 ? '2 marks' : '1 mark')),
          if (flagged.isNotEmpty)
            ActionChip(
              label: Text('Flagged (${flagged.length}) — review'),
              onPressed: () => setState(() => i = flagged.first),
            ),
        ]),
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
            // Revealed practice answers stay locked, incl. via Back
            // (QA 2026-12-16: no changing an answer after seeing it).
            onTap: revealed ? null : () => setState(() => picks[i] = e.key)));
        }),
        if (revealed) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(q.explanation)),
        Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 8,
            children: [
          if (i > 0) OutlinedButton(onPressed: () => _step(-1),
              child: const Text('Back')),
          if (!widget.mock && !revealed)
            FilledButton(onPressed: picks[i] == null ? null
                : () => setState(() => revealedSet.add(i)),
                child: const Text('Check answer')),
          if (widget.mock || revealed)
            FilledButton(
              onPressed: i + 1 < qs.length ? () => _step(1) : () => _finish(),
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
  int i = 0; bool flipped = false, _marking = false;
  Set<String> known = {};
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        // Type-drift safe (QA 2026-12-18): a drifted flash_known value
        // must never crash flashcards; treat as no known topics.
        final raw = p.get('flash_known');
        setState(() => known =
            raw is List ? raw.map((e) => '$e').toSet() : <String>{});
      }
    });
  }

  Future<void> _mark(String topic, bool isKnown) async {
    if (_marking) return; // double-tap advances one card (QA 2026-12-18)
    _marking = true;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _marking = false);
    setState(() { i++; flipped = false; });
    // Still learning must revoke a previously-known topic (QA
    // 2026-12-20): before, the known set only ever grew, so a topic
    // marked known stayed "known" forever in-session and persisted.
    if (isKnown) {
      known.add(topic);
    } else {
      known.remove(topic);
    }
    final p = await SharedPreferences.getInstance();
    await p.setStringList('flash_known', known.toList());
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final topics = {for (final q in widget.pool) q.topic: q}.values.toList();
    if (topics.isEmpty) {
      return Scaffold(appBar: AppBar(title: const Text('Flashcards')),
        body: const Center(child: Text('No flashcards available yet.')));
    }
    final q = topics[i % topics.length];
    // Count only topics in the current pool (QA 2026-12-19): persisted
    // known topics from another track made the header read e.g. "5/2".
    final knownCount =
        topics.where((tq) => known.contains(tq.topic)).length;
    return Scaffold(appBar: AppBar(title: const Text('Flashcards')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('$knownCount/${topics.length} topics known',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SizedBox(height: 340, child: GestureDetector(
          onTap: () => setState(() => flipped = !flipped),
          child: Card(child: Center(child: Padding(padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(child: Text(
                flipped ? q.explanation : '${q.topic}\n\nTap to reveal key facts',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18)))))))),
        const SizedBox(height: 8),
        // Expanded buttons: no RenderFlex overflow at 320pt / large text
        // scales (hard visual gate, QA 2026-12-16).
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(
              onPressed: () => _mark(q.topic, false),
              child: const Text('Still learning')),
          FilledButton(
              onPressed: () => _mark(q.topic, true),
              child: const Text('Know it')),
        ]),
      ]));
  }
}

Future<void> _open(BuildContext context, String url) async {
  final u = Uri.parse(url);
  var ok = false;
  try {
    ok = await canLaunchUrl(u).timeout(const Duration(seconds: 2),
            onTimeout: () => false) &&
        await launchUrl(u, mode: LaunchMode.externalApplication)
            .timeout(const Duration(seconds: 2), onTimeout: () => false);
  } catch (_) { ok = false; }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not open $url')));
  }
}

/// Adaptive AdMob banner. Mounts only when Services says the user is
/// definitively known non-premium; disposes the moment premium lands.
class BannerSlot extends StatefulWidget {
  const BannerSlot({super.key});
  @override
  State<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends State<BannerSlot> {
  BannerAd? _ad;
  bool _loaded = false, _loading = false;

  @override
  void initState() {
    super.initState();
    Services.entitlementVersion.addListener(_sync);
  }

  @override
  void dispose() {
    Services.entitlementVersion.removeListener(_sync);
    _ad?.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  void _sync() {
    if (!Services.shouldShowAds) {
      _ad?.dispose();
      _ad = null;
      if (mounted && _loaded) setState(() => _loaded = false);
      return;
    }
    if (_ad == null) unawaited(_load());
  }

  Future<void> _load() async {
    if (_loading) return;
    _loading = true;
    try {
      final width = MediaQuery.of(context).size.width.truncate();
      final size = await AdSize
          .getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);
      if (size == null || !mounted) return;
      final unit = Theme.of(context).platform == TargetPlatform.iOS
          ? AppConfig.bannerUnitIos
          : AppConfig.bannerUnitAndroid;
      final ad = BannerAd(
        adUnitId: unit,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (a, _) {
            a.dispose();
            if (mounted) setState(() => _loaded = false);
          },
        ),
      );
      _ad = ad;
      await ad.load();
    } catch (_) {/* guarded: no banner until the SDK answers */}
    _loading = false;
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: _ad!.size.width.toDouble(),
      height: _ad!.size.height.toDouble(),
      child: AdWidget(ad: _ad!),
    );
  }
}

class Paywall extends StatefulWidget {
  const Paywall({super.key});
  @override
  State<Paywall> createState() => _PaywallState();
}

class _PaywallState extends State<Paywall> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (Services.monthlyPrice == null || Services.lifetimePrice == null) {
      Services.loadOfferings().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  // Store stack never came up this session: say so at once, exactly
  // one snackbar, double-taps swallowed by the same busy guard.
  void _unavailable() {
    if (_busy) return;
    _busy = true;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:
            Text('Premium is not available yet. Practice stays free.')));
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _busy = false);
  }

  // Double-tap buy/restore = one action (busy guard).
  Future<void> _buy(bool monthly) async {
    if (_busy) return;
    if (!Services.storeAvailable) {
      _unavailable();
      return;
    }
    setState(() => _busy = true);
    final ok = monthly
        ? await Services.purchaseMonthly()
        : await Services.purchaseLifetime();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Premium active. Unlimited mocks and zero ads are on.'
            : 'Purchase could not be completed. Practice stays free.')));
  }

  Future<void> _restore() async {
    if (_busy) return;
    if (!Services.storeAvailable) {
      _unavailable();
      return;
    }
    setState(() => _busy = true);
    final ok = await Services.restorePurchases();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok
            ? 'Purchases restored — Premium active.'
            : 'No purchases found to restore.')));
  }

  @override
  Widget build(BuildContext context) {
    final premium = Services.premiumKnown && Services.isPremium;
    return Scaffold(
    appBar: AppBar(title: const Text('Premium')),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Unlimited mocks. Zero ads.', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      if (premium)
        const Card(child: ListTile(
            title: Text('Premium active'),
            subtitle: Text('Unlimited mocks and zero ads are on. '
                'Manage or cancel anytime in store settings.')))
      else ...[
        // Stacked layout: a trailing button squeezed the title to one
        // character per line at 320pt (hard visual gate, QA 2026-12-16).
        Card(child: Padding(padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          Text('Monthly premium — ${Services.monthlyPrice ?? '£7.99'}/month',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const Text('Auto-renews until cancelled in store settings.'),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : () => _buy(true), child: const Text('Subscribe')),
        ]))),
        Card(child: Padding(padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          Text('Lifetime premium — ${Services.lifetimePrice ?? '£19.99'} once',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const Text('One payment, premium forever.'),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : () => _buy(false), child: const Text('Buy')),
        ]))),
        TextButton(onPressed: _busy ? null : _restore, child: const Text('Restore purchases')),
      ],
      const Text('Your store will show the localised price before you confirm. '
          'Payment charged to your store account. Manage or cancel anytime in store settings.'),
      Wrap(children: [
        TextButton(onPressed: () => _open(context, AppConfig.termsUrl), child: const Text('Terms')),
        TextButton(onPressed: () => _open(context, AppConfig.privacyUrl), child: const Text('Privacy')),
        TextButton(onPressed: () => _open(context, AppConfig.eulaUrl), child: const Text('Apple EULA')),
      ]),
      const Text(AppConfig.disclaimer, style: TextStyle(fontSize: 12)),
    ]));
  }
}

class Settings extends StatefulWidget {
  const Settings({super.key});
  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  bool reminder = false;
  DateTime? _restoreAt;
  @override
  void initState() {
    super.initState();
    // Reflect the persisted opt-in (QA 2026-12-19): boot schedules the
    // reminder from reminder_opt_in, so the switch must show that state
    // instead of always starting OFF (L7: toggle state truthful).
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => reminder = Services.safeBool(p, 'reminder_opt_in'));
      }
    });
  }
  Future<void> _restore() async {
    // Double-tap restore = one action: 3s debounce (a frame-only guard
    // re-arms before the queued snackbar even shows).
    final now = DateTime.now();
    if (_restoreAt != null &&
        now.difference(_restoreAt!) < const Duration(seconds: 3)) {
      return;
    }
    _restoreAt = now;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    // Exactly one snackbar per restore tap (QA S04): acknowledge now;
    // the result lands in the plan tile above via setState when the
    // store answers — never as a second, queued snackbar.
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Restoring purchases…')));
    await Services.restorePurchases();
    if (!mounted) return;
    setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final premium = Services.premiumKnown && Services.isPremium;
    return Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(children: [
      ListTile(title: Text(premium ? 'Premium active' : 'Free plan'),
          subtitle: premium ? null : Align(alignment: Alignment.centerLeft,
              child: TextButton(onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const Paywall())),
                  child: const Text('Upgrade')))),
      SwitchListTile(title: const Text('Daily study reminder (19:00)'), value: reminder,
          onChanged: (v) async {
            setState(() => reminder = v);
            await Services.scheduleRetentionIfEligible(v);
            if (!mounted) return;
            if (v && !(Services.premiumKnown && !Services.isPremium)) {
              // Fail-closed: premium/unknown never gets a reminder, and
              // the switch must not claim one is set.
              setState(() => reminder = false);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Daily reminders are not available yet.')));
            } else if (v) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Daily reminder set for 19:00.')));
            }
          }),
      ListTile(title: const Text('Terms'), onTap: () => _open(context, AppConfig.termsUrl)),
      ListTile(title: const Text('Privacy'), onTap: () => _open(context, AppConfig.privacyUrl)),
      ListTile(title: const Text('Restore purchases'), onTap: _restore),
      ListTile(title: const Text('Official source'),
          subtitle: const Text(AppConfig.officialSourceLabel),
          onTap: () => _open(context, AppConfig.officialSourceUrl)),
      const ListTile(title: Text('About SMSTS / SSSTS'),
          subtitle: Text('SSSTS is for site supervisors; SMSTS is for site managers; '
              'refresher courses update both. ${AppConfig.disclaimer}')),
      const ListTile(title: Text('Version 1.0.3+6')),
    ]));
  }
}
