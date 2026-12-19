// QA probes round 2 — 2026-12-18 run 1055. NEW probes only (not in Dec-16
// qa_probes_test.dart). Assertions state DESIRED behaviour; a failure is a
// reproduced defect. Scratch-only file.
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smsts_sssts/main.dart';
import 'package:smsts_sssts/services/services.dart';

Q mkQ2(String id, {int answer = 0, String topic = 'Topic'}) => Q.fromJson({
      'id': id, 'topic': topic, 'tracks': ['smsts'],
      'question': 'Question $id?',
      'options': ['Correct $id', 'Wrong A $id', 'Wrong B $id', 'Wrong C $id'],
      'answer': answer, 'explanation': 'Because $id.',
    });
List<Q> pool2(int n) => [for (var i = 0; i < n; i++) mkQ2('q$i', topic: 'Topic $i')];

String bankJson(List<Map<String, dynamic>> qs) =>
    jsonEncode({'version': 2, 'count': qs.length, 'questions': qs});
Map<String, dynamic> entry(String id,
        {Object? answer = 0,
        List<String> options = const ['a one', 'b two', 'c three', 'd four'],
        List<String> tracks = const ['smsts'],
        String topic = 'T',
        String explanation = 'why',
        String question = 'Q?'}) =>
    {
      'id': id, 'topic': topic, 'tracks': tracks, 'question': question,
      'options': options, 'answer': answer, 'explanation': explanation,
    };

Future<void> pumpAt2(WidgetTester t, Widget w,
    {Size size = const Size(320, 568), double ts = 1}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(ts)),
          child: child!),
      home: w));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> pumpAppLoaded(WidgetTester t) async {
  await pumpAt2(t, const App(), size: const Size(800, 1400));
  for (var k = 0;
      k < 15 && find.textContaining('144 questions').evaluate().isEmpty;
      k++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump();
  }
  expect(find.textContaining('144 questions'), findsOneWidget);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Services.premiumKnown = false;
    Services.isPremium = false;
    Services.forceUpdateRequired = false;
  });

  // ---------- Q: corrupt / partial bank variants (NEW) ----------
  test('Q01 duplicate options within one question rejected/skipped', () {
    final raw = bankJson([entry('ok'), entry('dup', options: ['same', 'same', 'x', 'y'])]);
    final out = parseBank(raw);
    expect(out.map((q) => q.id), ['ok'],
        reason: 'a question with two identical options is ambiguous');
  });
  test('Q02 empty explanation rejected/skipped', () {
    final raw = bankJson([entry('ok'), entry('noexpl', explanation: '')]);
    expect(parseBank(raw).map((q) => q.id), ['ok']);
  });
  test('Q03 empty topic rejected/skipped', () {
    final raw = bankJson([entry('ok'), entry('notopic', topic: '  ')]);
    // topic whitespace-only currently passes fromJson (only is! String checked)
    expect(parseBank(raw).map((q) => q.id), ['ok']);
  });
  test('Q04 question on unknown track only is not silently banked', () {
    final raw = bankJson([entry('ok'), entry('ghost', tracks: ['nosuch'])]);
    expect(parseBank(raw).map((q) => q.id), ['ok'],
        reason: 'unknown-track question can never appear in any pool');
  });
  test('Q05 answer as double (1.0) skipped, bank survives', () {
    final raw = bankJson([entry('ok'), entry('dbl', answer: 1.0)]);
    expect(parseBank(raw).map((q) => q.id), ['ok']);
  });
  test('Q06 five options rejected', () {
    final raw = bankJson(
        [entry('ok'), entry('five', options: ['a', 'b', 'c', 'd', 'e'])]);
    expect(parseBank(raw).map((q) => q.id), ['ok']);
  });
  test('Q07 missing explanation key skipped', () {
    final bad = entry('noexpl')..remove('explanation');
    expect(parseBank(bankJson([entry('ok'), bad])).map((q) => q.id), ['ok']);
  });
  test('Q08 null question text skipped', () {
    final bad = entry('nq')..['question'] = null;
    expect(parseBank(bankJson([entry('ok'), bad])).map((q) => q.id), ['ok']);
  });
  test('Q09 all-corrupt bank throws (honest empty)', () {
    expect(() => parseBank(bankJson([entry('x', answer: 9)])), throwsA(anything));
  });
  test('Q10 shuffled() preserves answer text', () {
    final q = mkQ2('s', answer: 2);
    for (var seed = 0; seed < 30; seed++) {
      final s = q.shuffled(Random(seed));
      expect(s.options[s.answer], 'Wrong B s');
      expect(s.options.length, 4);
    }
  });

  // ---------- R: prefs / entitlement-cache drift variants (NEW) ----------
  test('R01 premium_cached_at as numeric string still trusted', () async {
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': '${DateTime.now().millisecondsSinceEpoch}',
    });
    await Services.init();
    expect(Services.premiumKnown, isTrue);
    expect(Services.isPremium, isTrue);
  });
  test('R02 premium_cached as string "true" fails closed (unknown)', () async {
    SharedPreferences.setMockInitialValues({
      'premium_cached': 'true',
      'premium_cached_at': DateTime.now().millisecondsSinceEpoch,
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
    expect(Services.shouldShowAds, isFalse);
  });
  test('R03 cache age exactly 30 days is fresh', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': now - const Duration(days: 30).inMilliseconds,
    });
    await Services.init();
    expect(Services.premiumKnown, isTrue);
  });
  test('R04 cache age 30 days + 60s is expired/unknown', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at':
          now - const Duration(days: 30).inMilliseconds - 60000,
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
  });
  test('R05 cache timestamp in the future is unknown, not trusted', () async {
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at':
          DateTime.now().add(const Duration(days: 1)).millisecondsSinceEpoch,
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
  });
  test('R06 rc_min_build as string "999999" ignored', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': '999999'});
    await Services.init();
    expect(Services.forceUpdateRequired, isFalse);
  });
  test('R07 rc_min_build at build+100 forces, build+101 ignored', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 105});
    await Services.init();
    expect(Services.forceUpdateRequired, isTrue);
    SharedPreferences.setMockInitialValues({'rc_min_build': 106});
    await Services.init();
    expect(Services.forceUpdateRequired, isFalse);
  });
  testWidgets('R08 mock_done stored as string "1" still gates free user',
      (t) async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': '1'});
    Services.premiumKnown = true;
    Services.isPremium = false;
    await pumpAppLoaded(t);
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Paywall), findsOneWidget);
  });
  testWidgets('R09 negative mock_done must not grant extra free mocks',
      (t) async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': -3});
    Services.premiumKnown = true;
    Services.isPremium = false;
    await pumpAppLoaded(t);
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Paywall), findsOneWidget,
        reason: 'negative drift should clamp to >=1 used, not -3');
  });
  testWidgets('R10 flash_known type-drift (String) does not crash flashcards',
      (t) async {
    SharedPreferences.setMockInitialValues({'flash_known': 'Topic 0'});
    await pumpAt2(t, Flashcards(pool: pool2(5)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.textContaining('topics known'), findsOneWidget);
  });
  test('R11 ans stored as double truncates via safeInt', () async {
    SharedPreferences.setMockInitialValues({'ans_smsts': 10.9});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'ans_smsts'), 10);
  });
  test('R12 bool progress value falls back, never crashes', () async {
    SharedPreferences.setMockInitialValues({'best_smsts': true});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'best_smsts'), 0);
  });

  // ---------- S: gate counting + double-tap races (NEW) ----------
  testWidgets('S01 abandoning a mock must not refund the free mock', (t) async {
    Services.premiumKnown = true;
    Services.isPremium = false;
    await pumpAppLoaded(t);
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Quiz), findsOneWidget);
    await t.tap(find.byType(ListTile).first); // answer Q1
    await t.pump();
    await t.pageBack();
    await t.pump(const Duration(milliseconds: 300));
    // second attempt: free allowance (1) was consumed by starting mock 1
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Paywall), findsOneWidget,
        reason: 'abandon-and-restart gives unlimited free mocks');
  });
  testWidgets('S02 double-tap Timed mock pushes one route', (t) async {
    Services.premiumKnown = true;
    Services.isPremium = true;
    await pumpAppLoaded(t);
    await t.tap(find.textContaining('Timed mock'));
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Quiz), findsOneWidget);
  });
  testWidgets('S03 flashcards double-tap Know-it advances one card', (t) async {
    await pumpAt2(t, Flashcards(pool: pool2(5)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Know it'));
    await t.tap(find.text('Know it'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Topic 1'), findsWidgets,
        reason: 'second rapid tap skipped a card (Topic 2 shown instead)');
    expect(find.textContaining('Topic 2'), findsNothing);
  });
  testWidgets('S04 settings Restore double-tap = one snackbar', (t) async {
    await pumpAt2(t, const Settings(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.text('Restore purchases'), 100);
    await t.tap(find.text('Restore purchases'));
    await t.tap(find.text('Restore purchases'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(SnackBar), findsOneWidget);
    // dismiss the first; a queued duplicate would now appear
    t.state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    for (var k = 0; k < 6; k++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    expect(find.byType(SnackBar), findsNothing,
        reason: 'double-tap queued a duplicate restore snackbar');
  });
  testWidgets('S05 gate is per-track: smsts used, sssts still free', (t) async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': 1});
    Services.premiumKnown = true;
    Services.isPremium = false;
    await pumpAppLoaded(t);
    await t.tap(find.text('SSSTS'));
    await t.pump();
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Quiz), findsOneWidget);
  });

  // ---------- T: timer (NEW angles) ----------
  testWidgets('T01 mock timer ticks down by wall clock seconds', (t) async {
    await pumpAt2(t, Quiz(pool: pool2(3), track: 'sssts', mock: true),
        size: const Size(800, 1400));
    expect(find.textContaining('30:00'), findsWidgets);
    await t.pump(const Duration(seconds: 10));
    expect(find.textContaining('29:50'), findsWidgets);
  });
  testWidgets('T02 practice mode shows no countdown', (t) async {
    await pumpAt2(t, Quiz(pool: pool2(3), track: 'smsts', mock: false),
        size: const Size(800, 1400));
    expect(find.textContaining('Practice 1/'), findsOneWidget);
    expect(find.textContaining(':'), findsNothing);
  });

  // ---------- F: force-update enforcement (NEW) ----------
  testWidgets('F01 force-update actually blocks core actions', (t) async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 6});
    await Services.init();
    expect(Services.forceUpdateRequired, isTrue);
    await pumpAppLoaded(t);
    final practice = t.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Practice 10 questions'));
    expect(practice.onPressed, isNull,
        reason: 'update-required is advisory only; practice still runs');
  });

  // ---------- G: GOV-SOURCE-LINK in-app (NEW) ----------
  testWidgets('G01 in-app official source link present (GOV gate)', (t) async {
    await pumpAt2(t, const Settings(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.textContaining('About SMSTS'), 100);
    await t.pump();
    final texts = t
        .widgetList<Text>(find.byType(Text))
        .map((e) => e.data ?? '')
        .join(' ');
    expect(texts, contains('citb.co.uk'),
        reason: 'no tappable official CITB source anywhere in-app');
  });
  testWidgets('G02 disclaimer text present in-app', (t) async {
    await pumpAt2(t, const Settings(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.textContaining('About SMSTS'), 100);
    expect(find.textContaining('Not affiliated'), findsWidgets);
  });

  // ---------- H: mock shape honesty (NEW angles) ----------
  test('H01 mock total marks match shape on real-sized pool', () {
    final bank = parseBank(bankJson([
      for (var i = 0; i < 40; i++)
        entry('m$i', topic: 'T${i % 8}', explanation: 'e')
    ]));
    final paper = selectMock(bank, 'smsts', Random(7));
    expect(paper.$1.length, 25);
    expect(paper.$2.fold(0, (a, b) => a + b), 32);
  });
  test('H02 two-mark slots are focus questions when focus pool suffices', () {
    final qs = <Map<String, dynamic>>[
      for (var i = 0; i < 10; i++) entry('f$i')..['focus'] = true,
      for (var i = 0; i < 30; i++) entry('n$i'),
    ];
    final bank = parseBank(bankJson(qs));
    final paper = selectMock(bank, 'smsts', Random(3));
    for (var i = 0; i < paper.$1.length; i++) {
      if (paper.$2[i] == 2) expect(paper.$1[i].focus, isTrue);
    }
  });
  test('H03 small pool degrades: marks never exceed paper size honesty', () {
    final bank = parseBank(bankJson([for (var i = 0; i < 5; i++) entry('s$i')]));
    final paper = selectMock(bank, 'smsts', Random(1));
    expect(paper.$1.length, 5);
    expect(paper.$2.length, 5);
  });

  // ---------- V: visual gate, NEW form factors (landscape/tablet/results) --
  Future<void> vis(WidgetTester t, Widget w, Size size, double ts) async {
    await pumpAt2(t, w, size: size, ts: ts);
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull, reason: 'overflow at $size ts$ts');
  }

  testWidgets('V01 home landscape 568x320 + tablet ts2 no overflow', (t) async {
    await vis(t, const App(), const Size(568, 320), 1);
    await vis(t, const App(), const Size(1024, 1366), 2);
  });
  testWidgets('V02 quiz long options 320 ts2/ts3 + landscape no overflow',
      (t) async {
    final longQ = Q.fromJson({
      'id': 'L', 'topic': 'Working at Height Regulations', 'tracks': ['smsts'],
      'question':
          'A very long question stem about the duty holder responsibilities under the regulations that applies on a busy construction site?',
      'options': [
        'The longest correct answer option with a plausible bad-practice tail added to balance its length against the others here',
        'A distractor option that is also quite long because it carries a plausible sounding but incorrect practice tail as well',
        'Short wrong',
        'Another distractor with a medium length tail describing an unsafe shortcut that must never be followed on site at all',
      ],
      'answer': 0, 'explanation': 'Long explanation. ' * 8,
    });
    await vis(t, Quiz(pool: [longQ], track: 'smsts', mock: true),
        const Size(320, 568), 2);
    await vis(t, Quiz(pool: [longQ], track: 'smsts', mock: true),
        const Size(320, 568), 3);
    await vis(t, Quiz(pool: [longQ], track: 'smsts', mock: true),
        const Size(568, 320), 1);
  });
  testWidgets('V03 paywall landscape + tablet ts3 no overflow', (t) async {
    await vis(t, const Paywall(), const Size(568, 320), 1);
    await vis(t, const Paywall(), const Size(1024, 1366), 3);
    Services.premiumKnown = true;
    Services.isPremium = true;
    await vis(t, const Paywall(), const Size(320, 568), 3);
  });
  testWidgets('V04 flashcards landscape + tablet ts2 no overflow', (t) async {
    await vis(t, Flashcards(pool: pool2(5)), const Size(568, 320), 1);
    await vis(t, Flashcards(pool: pool2(5)), const Size(1024, 1366), 2);
  });
  testWidgets('V05 settings landscape + tablet ts2 no overflow', (t) async {
    await vis(t, const Settings(), const Size(568, 320), 1);
    await vis(t, const Settings(), const Size(1024, 1366), 2);
  });
  testWidgets('V06 results 320 ts2 + landscape + tablet no overflow', (t) async {
    for (final cfg in [
      (const Size(320, 568), 2.0),
      (const Size(568, 320), 1.0),
      (const Size(1024, 1366), 1.0),
    ]) {
      await pumpAt2(t, Quiz(pool: [mkQ2('a')], track: 'smsts', mock: true),
          size: cfg.$1, ts: cfg.$2);
      await t.scrollUntilVisible(find.text('Correct a'), 200);
      await t.tap(find.text('Correct a'));
      await t.pump();
      await t.scrollUntilVisible(find.text('Submit'), 200);
      await t.tap(find.text('Submit'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Results'), findsWidgets);
      expect(t.takeException(), isNull, reason: 'results overflow ${cfg.$1}');
      await t.pumpWidget(const SizedBox());
    }
  });
  testWidgets('V07 home force-update card 320 ts3 no overflow', (t) async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 6});
    await Services.init();
    await vis(t, const App(), const Size(320, 568), 3);
  });
}
