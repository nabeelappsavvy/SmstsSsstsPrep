// QA probes round 3 — 2026-12-19 run 2355. NEW probes only (not in
// qa_probes_test.dart / qa_probes2_test.dart). Assertions state DESIRED
// behaviour; a failure is a reproduced defect. Scratch-only file.
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smsts_sssts/main.dart';
import 'package:smsts_sssts/services/services.dart';
import 'package:timezone/timezone.dart' as tz;

Q mkQ3(String id, {int answer = 0, String topic = 'Topic'}) => Q.fromJson({
      'id': id, 'topic': topic, 'tracks': ['smsts'],
      'question': 'Question $id?',
      'options': ['Correct $id', 'Wrong A $id', 'Wrong B $id', 'Wrong C $id'],
      'answer': answer, 'explanation': 'Because $id.',
    });
List<Q> pool3(int n) => [for (var i = 0; i < n; i++) mkQ3('q$i', topic: 'Topic $i')];

String bankJson3(List<Object?> qs) =>
    jsonEncode({'version': 2, 'count': qs.length, 'questions': qs});
Map<String, dynamic> entry3(String id,
        {Object? answer = 0,
        List<Object?> options = const ['a one', 'b two', 'c three', 'd four'],
        List<Object?> tracks = const ['smsts'],
        Object? topic = 'T',
        Object? explanation = 'why',
        Object? question = 'Q?',
        Object? focus}) =>
    {
      'id': id, 'topic': topic, 'tracks': tracks, 'question': question,
      'options': options, 'answer': answer, 'explanation': explanation,
      if (focus != null) 'focus': focus,
    };

Future<void> pumpAt3(WidgetTester t, Widget w,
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Services.premiumKnown = false;
    Services.isPremium = false;
    Services.forceUpdateRequired = false;
    Services.storeAvailable = false;
  });

  // ---------- D: prefs type-drift variants NOT covered before ----------
  testWidgets('D01 flash_known stored as int does not crash flashcards',
      (t) async {
    SharedPreferences.setMockInitialValues({'flash_known': 7});
    await pumpAt3(t, Flashcards(pool: pool3(3)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    expect(find.textContaining('0/3 topics known'), findsOneWidget);
  });
  testWidgets('D02 flash_known list of ints does not crash flashcards',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'flash_known': [1, 2]
    });
    await pumpAt3(t, Flashcards(pool: pool3(3)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    expect(find.text('Flashcards'), findsOneWidget);
  });
  test('D03 premium_cached_at as double (1 day old) still trusted', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': (now - 86400000).toDouble(),
    });
    await Services.init();
    expect(Services.premiumKnown, isTrue);
    expect(Services.isPremium, isTrue);
  });
  test('D04 premium_cached_at as non-numeric string is unknown, no crash',
      () async {
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': 'yesterday',
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
  });
  test('D05 mock_done stored as bool falls back to 0 via safeInt', () async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': true});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'mock_done_smsts'), 0);
  });
  testWidgets('D06 home progress clamps absurd counters to <=100%',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'ans_smsts': 1 << 40,
      'cor_smsts': 1 << 40,
    });
    await pumpAt3(t, const App(), size: const Size(800, 1400));
    for (var k = 0;
        k < 15 && find.textContaining('questions').evaluate().isEmpty;
        k++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
    }
    expect(t.takeException(), isNull);
    expect(find.textContaining('100% correct'), findsOneWidget);
  });
  testWidgets('D07 settings reminder switch reflects persisted opt-in',
      (t) async {
    SharedPreferences.setMockInitialValues({'reminder_opt_in': true});
    await pumpAt3(t, const Settings(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    final sw = t.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Daily study reminder (19:00)'));
    expect(sw.value, isTrue,
        reason: 'a user who opted in earlier must see the switch ON');
  });
  testWidgets('D08 flash_known foreign topics cannot exceed pool count',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'flash_known': ['Ghost 1', 'Ghost 2', 'Ghost 3', 'Ghost 4', 'Ghost 5']
    });
    await pumpAt3(t, Flashcards(pool: pool3(2)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('5/2 topics known'), findsNothing,
        reason: 'known count must be capped at the current pool topics');
    expect(find.textContaining('/2 topics known'), findsOneWidget);
  });

  // ---------- C: content parse drift NOT covered before ----------
  test('C01 numeric options are corrupt entries, skipped (post-C09 rule)',
      () {
    // Pristine stringified numbers (and null -> "null", see C09). The
    // staged rule is uniform: non-string options reject the entry.
    final out = parseBank(bankJson3([
      entry3('ok'),
      entry3('n', options: [1, 2, 3, 4])
    ]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('C02 focus as string "true" is not focus, question survives', () {
    final out = parseBank(bankJson3([entry3('f', focus: 'true')]));
    expect(out.single.focus, isFalse);
  });
  test('C03 non-string track entry rejects the question', () {
    final out = parseBank(bankJson3([
      entry3('ok'),
      entry3('bad', tracks: [42])
    ]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('C04 boolean answer rejects the question', () {
    final out = parseBank(bankJson3([
      entry3('ok'),
      entry3('bad', answer: true)
    ]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('C05 duplicate ids: first entry wins, bank deduped', () {
    final out = parseBank(bankJson3([
      entry3('dup', question: 'First version?'),
      entry3('dup', question: 'Second version?'),
    ]));
    expect(out.length, 1);
    expect(out.single.question, 'First version?');
  });
  test('C06 non-map entries skipped, valid entries survive', () {
    final out = parseBank(bankJson3(['garbage', 42, entry3('ok')]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('C07 questions payload as string throws honestly (no fake bank)', () {
    expect(() => parseBank('{"questions": "nope"}'), throwsA(anything));
  });
  test('C08 whitespace-only question stem rejected', () {
    final out = parseBank(bankJson3([
      entry3('ok'),
      entry3('bad', question: '   ')
    ]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('C09 null option must not become the literal text "null"', () {
    final out = parseBank(bankJson3([
      entry3('ok'),
      entry3('bad', options: [null, 'b two', 'c three', 'd four'])
    ]));
    expect(out.map((q) => q.id), ['ok'],
        reason: 'a JSON null option renders as the string "null" to users');
  });
  test('C10 non-string id rejects the question', () {
    final raw = jsonEncode({
      'questions': [
        entry3('ok'),
        {
          'id': 9, 'topic': 'T', 'tracks': ['smsts'], 'question': 'Q?',
          'options': ['a', 'b', 'c', 'd'], 'answer': 0, 'explanation': 'why'
        }
      ]
    });
    expect(parseBank(raw).map((q) => q.id), ['ok']);
  });

  // ---------- F: double-tap / race paths NOT covered before ----------
  testWidgets('F01 mock submit double-tap with unanswered counts once',
      (t) async {
    await pumpAt3(t, Quiz(pool: pool3(3), track: 'smsts', mock: true),
        size: const Size(800, 1400));
    await t.tap(find.textContaining('Correct q'));
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pump();
    await t.tap(find.text('Submit'));
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    final dialogs = find.byType(AlertDialog);
    expect(dialogs, findsOneWidget,
        reason: 'double-tap opened stacked submit dialogs');
    await t.tap(find.descendant(
        of: dialogs, matching: find.widgetWithText(FilledButton, 'Submit')));
    await t.pumpAndSettle();
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'ans_smsts'), 1,
        reason: 'one answered question must be counted exactly once');
    expect(Services.safeInt(p, 'mock_done_smsts'), 1);
  });
  testWidgets('F02 flashcards Still-learning double-tap advances one card',
      (t) async {
    await pumpAt3(t, Flashcards(pool: pool3(5)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Still learning'));
    await t.tap(find.text('Still learning'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Topic 1'), findsWidgets);
    expect(find.textContaining('Topic 2'), findsNothing);
  });
  testWidgets('F03 mock tap then practice tap must not burn the free mock',
      (t) async {
    Services.premiumKnown = true;
    Services.isPremium = false;
    await pumpAt3(t, const App(), size: const Size(800, 1400));
    for (var k = 0;
        k < 15 && find.textContaining('144 questions').evaluate().isEmpty;
        k++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
    }
    expect(find.textContaining('144 questions'), findsOneWidget);
    await t.tap(find.textContaining('Timed mock exam'));
    await t.tap(find.text('Practice 10 questions'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump();
    final p = await SharedPreferences.getInstance();
    final onPractice = find.textContaining('Practice 1/').evaluate().isNotEmpty;
    if (onPractice) {
      expect(Services.safeInt(p, 'mock_done_smsts'), 0,
          reason: 'allowance consumed but the mock never started');
    } else {
      expect(Services.safeInt(p, 'mock_done_smsts'), 1);
    }
  });
  testWidgets('F04 paywall restore double-tap (store down) = one snackbar',
      (t) async {
    await pumpAt3(t, const Paywall(), size: const Size(800, 1400));
    await t.tap(find.text('Restore purchases'));
    await t.tap(find.text('Restore purchases'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
  });
  testWidgets('F05 practice check-answer double-tap reveals once, stays put',
      (t) async {
    await pumpAt3(t, Quiz(pool: pool3(3), track: 'smsts', mock: false),
        size: const Size(800, 1400));
    await t.tap(find.byType(ListTile).first);
    await t.pump();
    await t.tap(find.text('Check answer'));
    await t.tap(find.text('Check answer'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Because '), findsOneWidget);
    expect(find.textContaining('Practice 1/3'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  // ---------- B: buy/restore guards NOT covered before ----------
  testWidgets('B01 paywall subscribe double-tap (store down) = one snackbar',
      (t) async {
    await pumpAt3(t, const Paywall(), size: const Size(800, 1400));
    await t.tap(find.text('Subscribe'));
    await t.tap(find.text('Subscribe'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
  });
  testWidgets('B02 settings restore triple-tap = one snackbar', (t) async {
    await pumpAt3(t, const Settings(), size: const Size(800, 1400));
    await t.tap(find.text('Restore purchases'));
    await t.tap(find.text('Restore purchases'));
    await t.tap(find.text('Restore purchases'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('Restoring purchases…'), findsOneWidget);
  });
  testWidgets('B03 premium user paywall shows active state, no buy buttons',
      (t) async {
    Services.premiumKnown = true;
    Services.isPremium = true;
    await pumpAt3(t, const Paywall(), size: const Size(800, 1400));
    expect(find.text('Premium active'), findsOneWidget);
    expect(find.text('Subscribe'), findsNothing);
    expect(find.text('Buy'), findsNothing);
  });

  // ---------- R: Remote Config clamp variants NOT covered before ----------
  test('R13 rc_min_build equal to build does not force update', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 7});
    await Services.init();
    expect(Services.forceUpdateRequired, isFalse);
  });
  test('R14 rc_min_build negative does not force update', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': -999});
    await Services.init();
    expect(Services.forceUpdateRequired, isFalse);
  });
  test('R15 rc_min_build as double build+1 forces update', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 8.0});
    await Services.init();
    expect(Services.forceUpdateRequired, isTrue);
  });
  test('R16 rc_min_build as bool does not force update', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': true});
    await Services.init();
    expect(Services.forceUpdateRequired, isFalse);
  });

  // ---------- T: retention timezone / DST ----------
  test('T03 pinned reminder zone must stay correct across DST', () async {
    await Services.init();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final ny = tz.getLocation('America/New_York');
    final summerLocal = tz.TZDateTime(tz.local, 2027, 7, 1, 19);
    final summerNy = tz.TZDateTime(ny, 2027, 7, 1, 19);
    expect(summerLocal.timeZoneOffset, summerNy.timeZoneOffset,
        reason:
            'reminder zone is frozen at the offset in effect at init; after '
            'a DST change 19:00 fires an hour early/late until relaunch');
  });
  test('T04 pinned reminder zone matches device offset today', () async {
    await Services.init();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(tz.local.currentTimeZone.offset,
        DateTime.now().timeZoneOffset.inMilliseconds);
  });
  test('T05 scheduleRetention(opt-in, unknown entitlement) persists opt-in '
      'and schedules nothing', () async {
    await Services.scheduleRetentionIfEligible(true);
    final p = await SharedPreferences.getInstance();
    expect(p.getBool('reminder_opt_in'), isTrue);
  });

  // ---------- G: GOV-SOURCE-LINK in-app (fold verification) ----------
  testWidgets('G03 settings carries tappable official CITB source',
      (t) async {
    await pumpAt3(t, const Settings(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.text('Official source'), 200);
    expect(find.text('Official source'), findsOneWidget);
    expect(find.textContaining('https://www.citb.co.uk/'), findsOneWidget);
  });
  testWidgets('G04 paywall carries disclaimer + legal links', (t) async {
    await pumpAt3(t, const Paywall(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.text('Terms'), 200);
    expect(find.text('Terms'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Apple EULA'), findsOneWidget);
    expect(find.textContaining('Not affiliated with or endorsed by CITB'),
        findsWidgets);
  });

  // ---------- V: visual configs NOT captured before ----------
  Future<void> vis3(WidgetTester t, Widget w, Size size, double ts) async {
    await pumpAt3(t, w, size: size, ts: ts);
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull, reason: 'overflow at $size ts$ts');
  }

  testWidgets('V08 results 320 ts3 no overflow', (t) async {
    await pumpAt3(t, Quiz(pool: [mkQ3('a')], track: 'smsts', mock: true),
        size: const Size(320, 568), ts: 3);
    await t.scrollUntilVisible(find.text('Correct a'), 200);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Correct a'));
    await t.pump();
    await t.scrollUntilVisible(find.text('Submit'), 200);
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Results'), findsWidgets);
    expect(t.takeException(), isNull);
  });
  testWidgets('V09 results tablet ts3 no overflow', (t) async {
    await pumpAt3(t, Quiz(pool: [mkQ3('a')], track: 'smsts', mock: true),
        size: const Size(1024, 1366), ts: 3);
    await t.tap(find.text('Correct a'));
    await t.pump();
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Results'), findsWidgets);
    expect(t.takeException(), isNull);
  });
  testWidgets('V10 home tablet ts3 no overflow', (t) async {
    await vis3(t, const App(), const Size(1024, 1366), 3);
  });
  testWidgets('V11 quiz landscape ts3 no overflow', (t) async {
    await vis3(t, Quiz(pool: pool3(3), track: 'smsts', mock: true),
        const Size(568, 320), 3);
  });
  testWidgets('V12 paywall landscape ts2 no overflow', (t) async {
    await vis3(t, const Paywall(), const Size(568, 320), 2);
  });
  testWidgets('V13 settings tablet ts3 no overflow', (t) async {
    await vis3(t, const Settings(), const Size(1024, 1366), 3);
  });
}
