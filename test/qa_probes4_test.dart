// QA probes round 4 — 2026-12-20 run 1755. NEW probes only.
// Assertions state DESIRED behaviour; a failure is a reproduced defect
// unless the probe is marked CONTROL (pinned contract from prior rounds).
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smsts_sssts/main.dart';
import 'package:smsts_sssts/services/services.dart';

Q mkQ4(String id, {int answer = 0, String topic = 'Topic'}) => Q.fromJson({
      'id': id, 'topic': topic, 'tracks': ['smsts'],
      'question': 'Question $id?',
      'options': ['Correct $id', 'Wrong A $id', 'Wrong B $id', 'Wrong C $id'],
      'answer': answer, 'explanation': 'Because $id.',
    });
List<Q> pool4(int n) =>
    [for (var i = 0; i < n; i++) mkQ4('q$i', topic: 'Topic $i')];
String bankJson4(List<Object?> qs) =>
    jsonEncode({'version': 2, 'count': qs.length, 'questions': qs});
Map<String, dynamic> entry4(String id,
        {Object? answer = 0,
        List<Object?> options = const ['a one', 'b two', 'c three', 'd four'],
        List<Object?> tracks = const ['smsts'],
        Object? topic = 'T',
        Object? explanation = 'why',
        Object? question = 'Q?'}) =>
    {
      'id': id, 'topic': topic, 'tracks': tracks, 'question': question,
      'options': options, 'answer': answer, 'explanation': explanation,
    };

Future<void> pumpAt4(WidgetTester t, Widget w,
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

  // ---------- E: safeInt drift variants (round-2 follow-up) ----------
  test('E01 CONTROL safeInt float-string "1.0" falls back, no crash',
      () async {
    SharedPreferences.setMockInitialValues({'k': '1.0'});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 0);
  });
  test('E02 CONTROL safeInt padded numeric string " 42 " parses', () async {
    SharedPreferences.setMockInitialValues({'k': ' 42 '});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 42);
  });
  test('E03 CONTROL safeInt signed "+7" parses', () async {
    SharedPreferences.setMockInitialValues({'k': '+7'});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 7);
  });
  test('E04 CONTROL safeInt exponent "1e3" falls back, no crash', () async {
    SharedPreferences.setMockInitialValues({'k': '1e3'});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 0);
  });
  test('E05 CONTROL safeInt "NaN" string falls back', () async {
    SharedPreferences.setMockInitialValues({'k': 'NaN'});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 0);
  });
  test('E06 CONTROL safeInt NaN double falls back, no throw', () async {
    SharedPreferences.setMockInitialValues({'k': double.nan});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 0);
  });
  test('E07 CONTROL safeInt infinite double falls back, no throw', () async {
    SharedPreferences.setMockInitialValues({'k': double.infinity});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'k'), 0);
  });
  test('E08 CONTROL premium_cached_at padded numeric string still trusted',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': ' ${now - 1000} ',
    });
    await Services.init();
    expect(Services.premiumKnown, isTrue);
    expect(Services.isPremium, isTrue);
  });
  test('E09 CONTROL premium_cached_at float-string is unknown (D04 pattern)',
      () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': '${now - 1000}.0',
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
  });
  test('E10 CONTROL premium_cached as string "true" stays unknown '
      '(entitlement reader is fail-closed strict-bool)', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': 'true',
      'premium_cached_at': now - 1000,
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
    expect(Services.isPremium, isFalse);
  });
  test('E11 CONTROL premium_cached_at in the future is unknown', () async {
    final now = DateTime.now().millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': now + 86400000,
    });
    await Services.init();
    expect(Services.premiumKnown, isFalse);
  });
  test('E12 CONTROL rc_min_build string "7" forces update', () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': '7'});
    await Services.init();
    expect(Services.forceUpdateRequired, isTrue);
  });
  test('E13 CONTROL rc_min_build float-string "7.0" does not force',
      () async {
    SharedPreferences.setMockInitialValues({'rc_min_build': '7.0'});
    await Services.init();
    expect(Services.forceUpdateRequired, isFalse);
  });
  test('E14 CONTROL mock_done as double 1.0 reads as 1 via safeInt',
      () async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': 1.0});
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'mock_done_smsts'), 1);
  });

  // ---------- W: reminder_opt_in bool drift (unguarded getBool) ----------
  testWidgets('W01 settings switch survives reminder_opt_in stored as '
      'string "true" and shows ON', (t) async {
    SharedPreferences.setMockInitialValues({'reminder_opt_in': 'true'});
    await pumpAt4(t, const Settings(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull,
        reason: 'drifted reminder_opt_in must not throw on Settings open');
    final sw = t.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Daily study reminder (19:00)'));
    expect(sw.value, isTrue);
  });
  testWidgets('W02 settings switch reads padded string " true " as ON',
      (t) async {
    SharedPreferences.setMockInitialValues({'reminder_opt_in': ' true '});
    await pumpAt4(t, const Settings(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    final sw = t.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Daily study reminder (19:00)'));
    expect(sw.value, isTrue);
  });
  testWidgets('W03 settings switch reads int 1 opt-in as ON, no throw',
      (t) async {
    SharedPreferences.setMockInitialValues({'reminder_opt_in': 1});
    await pumpAt4(t, const Settings(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    final sw = t.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Daily study reminder (19:00)'));
    expect(sw.value, isTrue);
  });
  testWidgets('W04 settings switch reads string "false" as OFF, no throw',
      (t) async {
    SharedPreferences.setMockInitialValues({'reminder_opt_in': 'false'});
    await pumpAt4(t, const Settings(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.takeException(), isNull);
    final sw = t.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Daily study reminder (19:00)'));
    expect(sw.value, isFalse);
  });

  // ---------- K: bank parse drift, round 2 ----------
  test('K01 whitespace-only id must be rejected like other fields', () {
    final out = parseBank(bankJson4([entry4('ok'), entry4('   ')]));
    expect(out.map((q) => q.id), ['ok'],
        reason: 'id is the only field with no non-empty validation');
  });
  test('K02 empty-string id must be rejected', () {
    final out = parseBank(bankJson4([entry4('ok'), entry4('')]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('K03 padded fields are stored trimmed (topic/options/question)',
      () {
    final out = parseBank(bankJson4([
      entry4('p1',
          topic: '  Safety  ',
          question: '  Stem?  ',
          options: [' a one ', 'b two', 'c three', 'd four'])
    ]));
    expect(out.single.topic, 'Safety');
    expect(out.single.question, 'Stem?');
    expect(out.single.options.first, 'a one');
  });
  test('K04 ids differing only by padding dedupe to one entry', () {
    final out = parseBank(bankJson4([
      entry4('dup', question: 'First?'),
      entry4(' dup ', question: 'Second?'),
    ]));
    expect(out.length, 1);
    expect(out.single.question, 'First?');
  });
  test('K05 CONTROL answer as double 1.0 is rejected (strict int pinned)',
      () {
    final out = parseBank(bankJson4(
        [entry4('ok'), entry4('bad', answer: 1.0)]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('K06 CONTROL uppercase track is rejected', () {
    final out = parseBank(bankJson4(
        [entry4('ok'), entry4('bad', tracks: ['SMSTS'])]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('K07 CONTROL padded track is rejected', () {
    final out = parseBank(bankJson4(
        [entry4('ok'), entry4('bad', tracks: [' smsts '])]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('K08 CONTROL duplicate tracks on one entry are harmless', () {
    final out = parseBank(
        bankJson4([entry4('ok', tracks: ['smsts', 'smsts'])]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('K09 CONTROL options duplicate only after trim are rejected', () {
    final out = parseBank(bankJson4([
      entry4('ok'),
      entry4('bad', options: ['same', ' same ', 'c three', 'd four'])
    ]));
    expect(out.map((q) => q.id), ['ok']);
  });
  test('K10 CONTROL top-level list payload throws honestly', () {
    expect(() => parseBank('[{"id":"x"}]'), throwsA(anything));
  });
  test('K11 CONTROL questions-as-map payload throws honestly', () {
    expect(() => parseBank('{"questions": {"a": 1}}'), throwsA(anything));
  });

  // ---------- M: mock scoring / flashcards state ----------
  testWidgets('M01 free mock counted at start still records best score',
      (t) async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': 1});
    await pumpAt4(
        t, Quiz(pool: pool4(3), track: 'smsts', mock: true, mockCounted: true),
        size: const Size(800, 1400));
    // Answer every shown question correctly, advancing to the end.
    for (var step = 0; step < 3; step++) {
      final correct = find.textContaining('Correct ');
      expect(correct, findsOneWidget);
      await t.tap(correct);
      await t.pump();
      if (step < 2) {
        await t.tap(find.text('Next'));
        await t.pump();
      }
    }
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Results'), findsWidgets);
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'best_smsts'), 100,
        reason: 'a completed free mock must update the Home best score '
            'even though its allowance was counted at start');
  });
  testWidgets('M02 CONTROL counted-at-start mock does not double-count '
      'mock_done', (t) async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': 1});
    await pumpAt4(
        t, Quiz(pool: pool4(3), track: 'smsts', mock: true, mockCounted: true),
        size: const Size(800, 1400));
    for (var step = 0; step < 3; step++) {
      await t.tap(find.textContaining('Correct '));
      await t.pump();
      if (step < 2) {
        await t.tap(find.text('Next'));
        await t.pump();
      }
    }
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'mock_done_smsts'), 1);
    expect(Services.safeInt(p, 'ans_smsts'), 3);
  });
  testWidgets('M03 CONTROL uncounted mock increments mock_done and best',
      (t) async {
    await pumpAt4(t, Quiz(pool: pool4(3), track: 'smsts', mock: true),
        size: const Size(800, 1400));
    for (var step = 0; step < 3; step++) {
      await t.tap(find.textContaining('Correct '));
      await t.pump();
      if (step < 2) {
        await t.tap(find.text('Next'));
        await t.pump();
      }
    }
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    final p = await SharedPreferences.getInstance();
    expect(Services.safeInt(p, 'mock_done_smsts'), 1);
    expect(Services.safeInt(p, 'best_smsts'), 100);
  });
  testWidgets('M04 flashcards Still learning revokes a known topic',
      (t) async {
    SharedPreferences.setMockInitialValues({
      'flash_known': ['Topic 0']
    });
    await pumpAt4(t, Flashcards(pool: pool4(2)), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('1/2 topics known'), findsOneWidget);
    await t.tap(find.text('Still learning'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('0/2 topics known'), findsOneWidget,
        reason: 'tapping Still learning on a known topic must un-know it');
    final p = await SharedPreferences.getInstance();
    expect(p.getStringList('flash_known') ?? [], isNot(contains('Topic 0')));
  });
  test('M05 CONTROL selectMock small pool marks sum to marks awarded', () {
    final (qs, marks) = selectMock(pool4(3), 'smsts', Random(7));
    expect(qs.length, 3);
    expect(marks.fold<int>(0, (a, b) => a + b), 6); // 3 x 2-mark top-up
  });

  // ---------- S: version truthfulness ----------
  testWidgets('S01 settings shows the shipped version 1.0.3+5', (t) async {
    await pumpAt4(t, const Settings(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.textContaining('Version'), 200);
    expect(find.text('Version 1.0.3+6'), findsOneWidget,
        reason: 'pubspec is 1.0.3+5; the Settings label must not lag');
  });
}
