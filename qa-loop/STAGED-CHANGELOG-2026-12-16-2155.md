# STAGED CHANGELOG — SMSTS+SSSTS QA 2026-12-16 21:55 (AppSavvy com.rs.smsts 1.0.1+2, HEAD 57895ab)

Staged only: `qa-loop/staged-2026-12-16-2155/` +
`qa-loop/staged-fix-2026-12-16-2155.patch` (5 files, applies clean to
pristine HEAD, verified `git apply --check` + applied tree identical
except one empty untracked `Assets.xcassets` dir). Nothing committed,
pushed or submitted. Pristine tree byte-unchanged (md5 verified;
pre-existing `CONSOLE.md` modification left as found).

Verification: `flutter analyze lib test/qa_probes_test.dart` info-only
(2 deprecation infos); probes+existing **59 pass / 1 skip** (P01
longest-answer content bias skipped — bank rewrite owed, see report).

## lib/main.dart
- First frame first: `runApp` before `Services.init()` (L12).
- `Q.fromJson` validates (4 non-empty options, answer 0–3, non-empty
  question/tracks/id/topic/explanation) and throws `FormatException`;
  new `parseBank` skips corrupt/duplicate entries so one bad question
  cannot kill the bank or crash results via `options[answer]`;
  `loadBank` uses `cache: false`.
- Options shuffled per question (`Q.shuffled`) — bank answer position
  is no longer learnable. (Longest-answer bias is content, not fixed.)
- Home: loading state (spinner + "Loading questions…", never
  "0 questions"), bank-error Retry, Wrap ChoiceChips instead of fixed
  SegmentedButton, progress type-drift-safe + clamped (no crash, no
  >100%/negative), force-update card when Remote Config requires it,
  premium users no longer re-sold "Go Premium", navigation lock
  (double-tap pushes one route), foreground entitlement refresh (L6).
- Free-mock gate (SPEC: 1 free mock/track, premium unlimited):
  known-free user who used their mock goes to paywall; unknown
  entitlement refreshes once and is allowed rather than walled (L1/L3).
  Mock completion increments `mock_done_<track>`.
- Quiz: double-tap Next/Back moves one question; practice answers
  locked once revealed incl. via Back (no post-reveal cheating);
  mock submit with unanswered questions asks confirm (timer expiry
  bypasses); flagged count + tap-to-review chip; wall-clock deadline
  timer (background suspension cannot extend the exam); finish guard
  set before any await (double-submit counts once); interstitial only
  after results are shown; results show ~80% pass-mark estimate +
  per-topic breakdown.
- Flashcards: "Know it" persists (`flash_known`) with known-count
  progress; scrollable layout + Wrap buttons (was RenderFlex overflow
  104/350/620px at 320pt ts1/2/3).
- Paywall: stacked cards (trailing button squeezed title to one
  character/line at 320pt), fallback prices £7.99/mo + £19.99 shown,
  premium active state (no re-sell), double-tap buy/restore guard,
  legal-link failure feedback with timeout (was silent).
- Settings: premium not re-sold Upgrade; stacked layout fixes ts3
  "trailing consumes entire tile width" layout assertion.

## lib/services/services.dart
- `safeInt` type-drift-safe prefs reads.
- Entitlement cache contract (L3): cached premium trusted 30 days,
  expired/absent = unknown (never walls, ads/retention fail-closed).
  RevenueCat writer still owed at console step.
- Remote Config `rc_min_build` validated/clamped (L8): only
  build+1..build+100 may force-update; absurd typo values ignored.
- `refreshOnForeground()` (L6 seam for RC listener at console step).

## ios/Runner/PrivacyInfo.xcprivacy + Info.plist
- `NSPrivacyTracking` true→false and collected-data tracking
  true→false: no tracking SDK in this build; tracking=true without
  `NSPrivacyTrackingDomains` is the ITMS-91064 invalid-binary shape.
  Flip both + add domains when AdMob lands (comment left in file).
- ATT usage string removed while no ads/tracking SDK exists (L2);
  re-add with AdMob/UMP wiring (comment left in file).

## test/qa_probes_test.dart (new)
- 58 probes (P01–P47, visual expanded) covering bank bias/key/shuffle,
  corrupt bank/prefs, entitlement cache/foreground, paywall
  gate/prices/re-sell/restore/legal links, ads gating/cap, reminder
  truthfulness, quiz double-tap/cheat/confirm/flagged/results,
  flashcards persistence, privacy manifest, overflow at 320×568
  ts1/2/3 + 1024×1366. P01 skipped with reason (content rewrite owed).

## NOT fixed here (owed, see QA report)
Longest-answer bank bias 195/216 (90.3%) — content rewrite; all
console wiring (ASC/Play, AdMob prod IDs + UMP + SKAdNetwork, RC
offering/products/win-back, Firebase/RC fetch, notifications),
sandbox purchase/restore/ATT, Gary/Pixel real-font zoom, real-UI
screenshots, GitHub repo push + tag, signing/Xcode Cloud.
