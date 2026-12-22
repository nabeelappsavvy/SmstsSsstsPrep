import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smsts_sssts/main.dart';
import 'package:smsts_sssts/services/services.dart';

Q mkQ(String id, {int answer = 0, String topic = 'Topic'}) => Q.fromJson({
      'id': id, 'topic': topic, 'tracks': ['smsts'],
      'question': 'Question $id?',
      'options': ['Correct $id', 'Wrong A $id', 'Wrong B $id', 'Wrong C $id'],
      'answer': answer, 'explanation': 'Because $id.',
    });
List<Q> pool(int n) => [for (var i = 0; i < n; i++) mkQ('q$i', topic: 'Topic $i')];

Future<void> pumpAt(WidgetTester t, Widget w,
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
  });

  // ---- content bank ----
  test('P01 longest-answer bias <=40%', () {
    final qs = (jsonDecode(File('assets/questions.json').readAsStringSync())
        as Map)['questions'] as List;
    var longest = 0;
    for (final q in qs) {
      final opts = (q['options'] as List).cast<String>();
      final li = opts.indexWhere(
          (o) => o.length == opts.map((e) => e.length).reduce((a, b) => a > b ? a : b));
      if (li == q['answer']) longest++;
    }
    // ignore: avoid_print
    print('longest $longest/${qs.length}');
    expect(longest / qs.length, lessThanOrEqualTo(0.35));
  });
  test('P01b placeholder', () {
  });
  test('P02 key distribution balanced', () {
    final qs = (jsonDecode(File('assets/questions.json').readAsStringSync())
        as Map)['questions'] as List;
    for (var k = 0; k < 4; k++) {
      final frac = qs.where((q) => q['answer'] == k).length / qs.length;
      expect(frac, inInclusiveRange(0.15, 0.35), reason: 'key $k');
    }
  });
  testWidgets('P03 options shuffled (correct position varies)', (t) async {
    final positions = <int>{};
    for (var run = 0; run < 20; run++) {
      await pumpAt(t, Quiz(pool: [mkQ('x')], track: 'smsts', mock: false),
          size: const Size(800, 1200));
      final texts = t
          .widgetList<ListTile>(find.byType(ListTile))
          .map((e) => (e.title as Text).data)
          .toList();
      positions.add(texts.indexOf('Correct x'));
      await t.pumpWidget(const SizedBox());
    }
    expect(positions.length, greaterThan(1), reason: 'positions=$positions');
  });
  test('P04 invalid answer index rejected', () {
    expect(() => mkQ('bad', answer: 9), throwsA(anything));
  });
  test('P05 wrong option count rejected', () {
    expect(
        () => Q.fromJson({
              'id': 'b', 'topic': 'T', 'tracks': ['smsts'], 'question': 'Q?',
              'options': ['a', 'b'], 'answer': 0, 'explanation': 'e'
            }),
        throwsA(anything));
  });
  test('P06 empty question/tracks rejected', () {
    expect(
        () => Q.fromJson({
              'id': 'b', 'topic': 'T', 'tracks': <String>[], 'question': '',
              'options': ['a', 'b', 'c', 'd'], 'answer': 0, 'explanation': 'e'
            }),
        throwsA(anything));
  });

  // ---- entitlement / paywall ----
  testWidgets('P07 free mock allowance exhausted -> paywall gate', (t) async {
    SharedPreferences.setMockInitialValues({'mock_done_smsts': 1});
    Services.premiumKnown = true; Services.isPremium = false;
    await pumpAt(t, const App(), size: const Size(800, 1400));
    for (var k = 0; k < 15 && find.textContaining('144 questions').evaluate().isEmpty; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
    }
    await t.tap(find.textContaining('Timed mock'));
    for (var k = 0; k < 8; k++) { await t.pump(const Duration(milliseconds: 100)); }
    expect(find.byType(Paywall), findsOneWidget);
    expect(find.byType(Quiz), findsNothing);
  });
  testWidgets('P08 premium not re-sold on home', (t) async {
    Services.premiumKnown = true; Services.isPremium = true;
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Go Premium'), findsNothing);
  });
  testWidgets('P09 premium not re-sold in settings', (t) async {
    Services.premiumKnown = true; Services.isPremium = true;
    await pumpAt(t, const Settings(), size: const Size(800, 1400));
    expect(find.text('Upgrade'), findsNothing);
    expect(find.textContaining('Premium active'), findsOneWidget);
  });
  testWidgets('P10 paywall shows active state to premium', (t) async {
    Services.premiumKnown = true; Services.isPremium = true;
    await pumpAt(t, const Paywall(), size: const Size(800, 1400));
    expect(find.text('Subscribe'), findsNothing);
    expect(find.textContaining('active'), findsWidgets);
  });
  testWidgets('P11 paywall shows prices', (t) async {
    await pumpAt(t, const Paywall(), size: const Size(800, 1400));
    expect(find.textContaining('7.99'), findsWidgets);
    expect(find.textContaining('19.99'), findsWidgets);
  });
  testWidgets('P12 restore honest when unavailable', (t) async {
    await pumpAt(t, const Paywall(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.text('Restore purchases'), 100);
    await t.tap(find.text('Restore purchases'));
    await t.pump();
    expect(find.textContaining('not available'), findsWidgets);
  });
  testWidgets('P13 double-tap buy = one action/snackbar', (t) async {
    await pumpAt(t, const Paywall(), size: const Size(800, 1400));
    await t.tap(find.text('Subscribe'));
    await t.tap(find.text('Subscribe'));
    await t.pump();
    expect(find.byType(SnackBar), findsOneWidget);
  });
  testWidgets('P14 legal links present', (t) async {
    await pumpAt(t, const Paywall(), size: const Size(800, 1400));
    expect(find.text('Terms'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    expect(find.text('Apple EULA'), findsOneWidget);
  });
  testWidgets('P15 dead legal link gives feedback', (t) async {
    await pumpAt(t, const Paywall(), size: const Size(800, 1400));
    await t.scrollUntilVisible(find.text('Terms'), 100);
    await t.tap(find.text('Terms'));
    await t.pump(const Duration(seconds: 5));
    expect(find.byType(SnackBar), findsOneWidget);
  });
  test('P16 cached premium trusted on init (30d)', () async {
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at': DateTime.now().millisecondsSinceEpoch,
    });
    await Services.init();
    expect(Services.isPremium, isTrue);
    expect(Services.premiumKnown, isTrue);
  });
  test('P17 expired premium cache not trusted forever', () async {
    SharedPreferences.setMockInitialValues({
      'premium_cached': true,
      'premium_cached_at':
          DateTime.now().subtract(const Duration(days: 90)).millisecondsSinceEpoch,
    });
    await Services.init();
    expect(Services.isPremium, isFalse);
  });
  testWidgets('P18 foreground refresh picks up entitlement change', (t) async {
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    final p = await SharedPreferences.getInstance();
    await p.setBool('premium_cached', true);
    await p.setInt('premium_cached_at', DateTime.now().millisecondsSinceEpoch);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Go Premium'), findsNothing);
  });
  testWidgets('P19 sane Remote Config min_build forces update', (t) async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 8} /* build+1 */);
    await Services.init();
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Update'), findsWidgets);
  });
  testWidgets('P20 absurd Remote Config value cannot wall fleet', (t) async {
    SharedPreferences.setMockInitialValues({'rc_min_build': 999999});
    await Services.init();
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Update required'), findsNothing);
  });

  // ---- ads / retention gating ----
  test('P21 ads off when entitlement unknown', () {
    expect(Services.shouldShowAds, isFalse);
    expect(Services.tryShowInterstitial(), isFalse);
  });
  test('P22 ads off for premium, cap not burned', () {
    Services.premiumKnown = true; Services.isPremium = true;
    expect(Services.tryShowInterstitial(), isFalse);
    Services.isPremium = false;
    expect(Services.tryShowInterstitial(), isTrue);
  });
  test('P23 interstitial cap 1/180s', () {
    Services.premiumKnown = true; Services.isPremium = false;
    // first may already be burned by P22 in same process; second must fail
    Services.tryShowInterstitial();
    expect(Services.tryShowInterstitial(), isFalse);
  });
  testWidgets('P24 reminder toggle truthful (stays off, explains)', (t) async {
    await pumpAt(t, const Settings(), size: const Size(800, 1400));
    await t.tap(find.byType(Switch));
    await t.pump();
    expect(t.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(find.textContaining('not available'), findsWidgets);
  });

  // ---- prefs corruption ----
  testWidgets('P25 prefs type-drift does not crash home', (t) async {
    SharedPreferences.setMockInitialValues(
        {'ans_smsts': 'oops', 'cor_smsts': 1.5, 'best_smsts': true});
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    expect(find.textContaining('questions'), findsWidgets);
  });
  testWidgets('P26 corrupt progress clamped (no >100%)', (t) async {
    SharedPreferences.setMockInitialValues(
        {'ans_smsts': 10, 'cor_smsts': 99, 'best_smsts': 250});
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('990%'), findsNothing);
    expect(find.textContaining('250%'), findsNothing);
  });
  testWidgets('P27 negative progress clamped', (t) async {
    SharedPreferences.setMockInitialValues(
        {'ans_smsts': -5, 'cor_smsts': -2, 'best_smsts': -10});
    await pumpAt(t, const App(), size: const Size(800, 1400));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('-5 answered'), findsNothing);
  });

  // ---- quiz engine ----
  testWidgets('P28 double-tap Next does not skip a question', (t) async {
    await pumpAt(t, Quiz(pool: pool(10), track: 'smsts', mock: true),
        size: const Size(800, 1400));
    await t.tap(find.text('Next'));
    await t.tap(find.text('Next'));
    await t.pump();
    expect(find.textContaining('Mock 2/'), findsOneWidget);
  });
  testWidgets('P29 double-tap Submit counts progress once', (t) async {
    await pumpAt(t, Quiz(pool: [mkQ('a')], track: 'smsts', mock: true),
        size: const Size(800, 1400));
    await t.tap(find.text('Correct a'));
    await t.pump();
    await t.tap(find.text('Submit'));
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    final p = await SharedPreferences.getInstance();
    expect(p.getInt('ans_smsts'), 1);
    expect(p.getInt('cor_smsts'), 1);
  });
  testWidgets('P30 practice answer locked after reveal (Back cannot cheat)',
      (t) async {
    await pumpAt(t, Quiz(pool: pool(10), track: 'smsts', mock: false),
        size: const Size(800, 1400));
    // pick a wrong option (any not starting Correct), check, next, back
    await t.tap(find.textContaining('Wrong A').first);
    await t.pump();
    await t.tap(find.text('Check answer'));
    await t.pump();
    await t.tap(find.text('Next'));
    await t.pump();
    await t.tap(find.text('Back'));
    await t.pump();
    // explanation still revealed and options disabled
    expect(find.textContaining('Because'), findsWidgets);
    final tiles = t.widgetList<ListTile>(find.byType(ListTile)).toList();
    expect(tiles.every((e) => e.onTap == null), isTrue);
  });
  testWidgets('P31 mock submit with unanswered asks confirm', (t) async {
    await pumpAt(t, Quiz(pool: pool(3), track: 'smsts', mock: true),
        size: const Size(800, 1400));
    await t.tap(find.text('Next')); await t.pump();
    await t.tap(find.text('Next')); await t.pump();
    await t.tap(find.text('Submit')); await t.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
  });
  testWidgets('P32 flagged questions reviewable (count/jump)', (t) async {
    await pumpAt(t, Quiz(pool: pool(10), track: 'smsts', mock: true),
        size: const Size(800, 1400));
    await t.tap(find.byIcon(Icons.flag_outlined));
    await t.pump();
    expect(find.textContaining('Flagged'), findsWidgets);
  });
  testWidgets('P33 results show pass-mark estimate + topic breakdown',
      (t) async {
    await pumpAt(t, Quiz(pool: [mkQ('a')], track: 'smsts', mock: true),
        size: const Size(800, 1400));
    await t.tap(find.text('Correct a')); await t.pump();
    await t.tap(find.text('Submit')); await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('26 of'), findsWidgets); // SMSTS pass mark
    expect(find.textContaining('Topic'), findsWidgets);
  });
  testWidgets('P34 flashcards Know-it persists/progresses', (t) async {
    await pumpAt(t, Flashcards(pool: pool(5)), size: const Size(800, 1400));
    await t.tap(find.text('Know it'));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('known'), findsWidgets);
  });
  testWidgets('P35 home shows loading state while bank loads', (t) async {
    await pumpAt(t, const App(), size: const Size(800, 1400));
    // first frame before asset resolves OR bank already there with count>0
    final loading = find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
    final loaded = find.textContaining('144 questions').evaluate().isNotEmpty;
    expect(loading || loaded, isTrue);
    expect(find.textContaining('0 questions •'), findsNothing);
  });
  testWidgets('P36 double-tap Practice pushes one quiz', (t) async {
    await pumpAt(t, const App(), size: const Size(800, 1400));
    for (var k = 0; k < 15 && find.textContaining('144 questions').evaluate().isEmpty; k++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump();
    }
    await t.ensureVisible(find.textContaining('Practice 10'));
    await t.pump();
    await t.tap(find.textContaining('Practice 10'));
    await t.tap(find.textContaining('Practice 10'));
    for (var k = 0; k < 8; k++) { await t.pump(const Duration(milliseconds: 100)); }
    expect(find.byType(Quiz), findsOneWidget);
  });
  testWidgets('P37 empty quiz/flashcards honest', (t) async {
    await pumpAt(t, const Quiz(pool: [], track: 'smsts', mock: false),
        size: const Size(800, 1400));
    expect(find.textContaining('No questions'), findsOneWidget);
    await pumpAt(t, const Flashcards(pool: []), size: const Size(800, 1400));
    expect(find.textContaining('No flashcards'), findsOneWidget);
  });
  testWidgets('P38 mock timer counts down', (t) async {
    await pumpAt(t, Quiz(pool: pool(3), track: 'smsts', mock: true),
        size: const Size(800, 1400));
    expect(find.textContaining('35:00'), findsWidgets); // SMSTS shape
    await t.pump(const Duration(seconds: 3));
    expect(find.textContaining('34:57'), findsWidgets);
  });

  // ---- privacy manifest ----
  test('P39 PrivacyInfo tracking declaration valid', () {
    final f = File('ios/Runner/PrivacyInfo.xcprivacy');
    final s = f.readAsStringSync();
    final tracking = s.contains('<key>NSPrivacyTracking</key>\n<key>') ||
        RegExp(r'NSPrivacyTracking</key>\s*<true/>').hasMatch(s);
    if (tracking) {
      expect(s, contains('NSPrivacyTrackingDomains'),
          reason: 'tracking=true without domains = ITMS-91064');
    }
  });
  test('P40 no ATT copy while no ads/tracking SDK in build', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final pub = File('pubspec.yaml').readAsStringSync();
    if (!pub.contains('\n  google_mobile_ads:')) {
      expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
    }
  });

  // ---- visual gate ----
  for (final ts in [1.0, 2.0, 3.0]) {
    testWidgets('P41 home 320x568 ts$ts no overflow', (t) async {
      await pumpAt(t, const App(), ts: ts);
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
    });
    testWidgets('P42 paywall 320x568 ts$ts no overflow', (t) async {
      await pumpAt(t, const Paywall(), ts: ts);
      expect(t.takeException(), isNull);
    });
    testWidgets('P43 settings 320x568 ts$ts no overflow', (t) async {
      await pumpAt(t, const Settings(), ts: ts);
      expect(t.takeException(), isNull);
    });
    testWidgets('P44 quiz 320x568 ts$ts no overflow', (t) async {
      await pumpAt(t, Quiz(pool: pool(10), track: 'smsts', mock: true), ts: ts);
      expect(t.takeException(), isNull);
    });
    testWidgets('P45 flashcards 320x568 ts$ts no overflow', (t) async {
      await pumpAt(t, Flashcards(pool: pool(5)), ts: ts);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('P46 largest 1024x1366 home+paywall no overflow', (t) async {
    await pumpAt(t, const App(), size: const Size(1024, 1366));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
    await pumpAt(t, const Paywall(), size: const Size(1024, 1366));
    expect(t.takeException(), isNull);
  });
  testWidgets('P47 results 320x568 ts3 no overflow', (t) async {
    await pumpAt(t, Quiz(pool: [mkQ('a')], track: 'smsts', mock: true), ts: 3);
    await t.scrollUntilVisible(find.text('Correct a'), 200);
    await t.tap(find.text('Correct a'));
    await t.pump();
    // submit may be below fold at ts3
    await t.scrollUntilVisible(find.text('Submit'), 200);
    await t.tap(find.text('Submit'));
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
  });
}
