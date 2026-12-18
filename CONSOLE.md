# CONSOLE RUNBOOK — SMSTS + SSSTS (com.rs.smsts, AppSavvy)

State 2026-12-17: 1.0.2+3 committed locally (0d69872, tag v1.0.2).
— SUPERSEDED 2026-12-18 by the bench build-out section at the end of
this file (fold 1.0.3+4, all consoles, SDK wiring). The "owed" lists
below are history; the live state is the final section.
QA staged patch folded, bank bias 195/216 (90.3%) -> 56/216 (25.9%),
format-true mocks (SMSTS 25Q/32/35min/26, SSSTS 25Q/30/30min/24,
Refresher 25Q/30/30), Gary keywords 100/100. flutter test 65/65,
analyze info-only, Asset Guard scanner exit 0 (no smsts drift).
NO store submission. Nothing deleted. Push still blocked: deploy key
~/.ssh/smsts_deploy_ed25519 ls-remote = Permission denied (publickey)
2026-12-17 — repo SmstsSsstsPrep creation + deploy-key add still owed
(GitHub web/sudo, do not trigger codes).

## Identity
- Bundle/package `com.rs.smsts` — Asset Guard registry checked, no
  collision. TODO: add to registry.json at console creation.
- GitHub: repo `SmstsSsstsPrep` (private, nabeelappsavvy) OWED.
  Deploy key generated on VM (pubkey in BENCH-GITHUB-PUSH append / final
  report). Blocker: repo creation + deploy-key add need GitHub web UI
  (browser/sudo) — do not trigger codes. Once added:
  `cd ~/workspace/apps/smsts-sssts && GIT_SSH_COMMAND="ssh -i ~/.ssh/smsts_deploy_ed25519 -o IdentitiesOnly=yes" git push -u origin HEAD --tags`
  Verify ls-remote HEAD = local HEAD.

## Console steps owed (in order)
1. ASC + Play app records (AppSavvy), en-GB primary, Advertising = Yes.
2. AdMob app + adaptive banner + interstitial units → swap TEST IDs,
   set `usingTestAdIds=false`, verify prod units in exact build.
3. RevenueCat project: entitlement `premium`, products
   `premium_monthly_smsts` £7.99/mo, `premium_lifetime_smsts` £19.99,
   offering `smsts premium`, win-back offer (launch gate).
4. Firebase project: google-services.json (trimmed to com.rs.smsts only)
   + GoogleService-Info.plist; analytics/Crashlytics/Remote Config
   `min_build_number`.
5. Signing, Xcode Cloud workflow first (fleet standard), Codemagic second.
6. Gary ASO spec + hard pass; Pixel pass; hard visual zoom proof
   (smallest+largest, en-GB); QA exact-build pass (purchase, restore,
   ATT, ads cap 1/180s, premium zero ads, force-update, retention
   fail-closed, offline).
7. Policy sweep verdicts recorded here; GitHub SHA + version tag match
   submitted build = submission gate. Automatic release.

## Policy notes
Nominative SMSTS/SSSTS only, no CITB branding, disclaimer in listing +
app. No copied questions. No rating reset. Crown rules N/A.

- Asset Guard 2026-12-16: identity verified vs this record, registered
  in apps/asset-guard/registry.json, scanner exit 0 (33 apps). Registry-
  update gate applies same-run on any source/icon/ID change; no submit
  on scanner exit != 0.

## Legal URLs fixed — 2026-12-18 (fleet-standard lane)

SMSTS QA 2026-12-18 found `lib/config.dart` pointing at
`https://appsavvy.ca/terms` + `https://appsavvy.ca/privacy` — both 404
live (same defect shape as Airtech's 18th Edition, 2026-12-18).

Live fleet check (source-read + live fetch, 2026-12-18 ~08:12 UTC):
- B1 SELT, HSK 3.0, Spanish DMV, Pakistan Radio ALL link to
  `https://www.appsavvy.ca/terms.html` + `https://www.appsavvy.ca/privacy.html`.
- www .html pair: LIVE, real Terms of Use / Privacy Policy pages.
- Extensionless pair (www and non-www): 404. Non-www .html serves the
  www .html page.
- **AppSavvy fleet standard recorded: ~/workspace/apps/APPSAVVY-LEGAL-URLS.md**

Fix: `lib/config.dart` termsUrl/privacyUrl → the standard .html pair,
committed locally `667e68b` (push still blocked on the known deploy-key
issue above — repo creation + key add owed, unchanged). Staged only;
SMSTS stays parked, nothing submitted. No website publish needed — the
working pair already exists on appsavvy.ca.
Prevention: new-app configs copy legal URLs from a live sibling's source
(B1/HSK config.dart), never from memory — recorded in APPSAVVY-LEGAL-URLS.md.

## Bench build-out — 2026-12-18 (Gary EXECUTE 11:55 packet; slot-open only, NO submit)

### Fold + version
- QA 10:55 staged patch applied AS A PATCH onto 667e68b (the staged
  tree still carried the old 404 legal URLs — applying the tree would
  have reverted the .html fix; both changes verified present after).
  In-app GOV Sources tile (Settings → "Official source", tappable
  citb.co.uk), mock-abandon gate S01, flash_known drift R10, bank
  validation Q01–Q04, negative mock_done R09, double-tap guards
  S03/S04, force-update enforcement F01.
- Version 1.0.3+4. Commit `6cdd290049499a5e13cfe9003381e96bdb454133`,
  tag `v1.0.3+4`. Fold re-QA: 107/107, analyze 0 errors.
- Known alignment item for the build lane: `AppConfig.buildNumber`
  still reads 3 while pubspec is +4 (QA probe R07 encodes build+100
  = 103). Align both together at build time. Settings version text
  already corrected to 1.0.3+4.

### GOV-SOURCE-LINK gate — PASS both halves
- Store: scanner exit 0 on LISTING.md AND on the exact ASC read-back
  text (`asc-description-enGB.txt`, in tree). CITB URL
  https://www.citb.co.uk/ live GET 200. Legal URLs live 200 (.html).
- In-app: Settings "Official source" tile + `officialSourceUrl` in
  the folded build, covered by the probe suite.

### GitHub — gate closed with one owner item left
- Repo `nabeelappsavvy/SmstsSsstsPrep` created via the signed-in
  ChromeASA GitHub session. Push route that works: account key over
  ssh.github.com:443 — `GIT_SSH_COMMAND="ssh -i ~/.ssh/id_ed25519
  -o IdentitiesOnly=yes" git push` (the repo-local core.sshCommand
  was stripped once by the git wrapper; use the env form). The
  deploy-key command in the Identity section above is SUPERSEDED.
- Remote main = `a905492` (SDK-wiring build), tag `v1.0.3+4` peels
  to the folded build `6cdd290` — ls-remote verified.
- OWNER ITEM: repo is currently PUBLIC (GitHub /new default).
  Switching to Private and adding the smsts deploy key both stop at
  GitHub's sudo "Confirm access — Verify via email". Do NOT trigger
  the code; owner does the one verification in the ChromeASA
  session, then both flips take a minute.

### App Store Connect — record + monetisation ready (no build uploaded)
- Bundle ID `FBDLLM372G` (com.rs.smsts, AppSavvy team) +
  IN_APP_PURCHASE capability, via API.
- App `6849043185` "SMSTS SSSTS Test Prep UK", SKU SMSTSPREP,
  primary locale en-GB (record created on the website — API 403s).
- Subtitle "Supervisor & Manager Practice", primary category
  EDUCATION, free price schedule, availability 175 territories,
  privacy URL set, age rating **Advertising=Yes read back**.
  Version 1.0.0 (en-GB) prepared: description = LISTING + CITB
  source line, keywords 100/100 read back.
- Subscription group "Premium": `premium_monthly_smsts`
  (id 6849045726) £7.99 GBR anchor + 175/175 equalizations;
  state MISSING_METADATA — only the review screenshot is missing.
  Lifetime IAP `premium_lifetime_smsts` (id 6849050453) £19.99 GBR
  price schedule set + verified. Win-back offer POST → 409
  STATE_ERROR.NON_APPROVED_SUBSCRIPTION: retry after the
  subscription is approved (fleet rule, not a defect).

### RevenueCat — done, key attached
- Shared AppSavvy project projc51ffe9f. Apps appf6dcefe64c (iOS) /
  app375025af9c (Play). Products prod3f9d9e9f25 (iOS monthly),
  prod4847e0ed6b (Play monthly p1m), prod1d2db812ff (iOS lifetime),
  prod61118c43d2 (Play lifetime); entitlement `premium`
  (entlf11f42ec5a) with all 4 attached (read-back verified);
  offering `smsts premium` (ofrng341c2526e4) with $rc_monthly +
  $rc_lifetime packages; SDK probes return it as current on both
  platforms. Public keys in lib/config.dart (hashes 3f039b8191ca /
  cabf0ff9f79f).
- ASC subscription key L7WUXB8NJG attached via the RC dashboard
  ("Select existing key") 2026-12-18; API read-back
  **subscription_key_configured=true**.

### AdMob — done, UMP published
- Publisher pub-8563560653288486 (ChromeASA). iOS app
  `ca-app-pub-8563560653288486~4870015739`, banner `/6814807743`,
  interstitial `/2963192646`. Android app
  `ca-app-pub-8563560653288486~5365994709`, banner `/9739199034`,
  interstitial `/3022581590`. Floors: All prices. Privacy URL
  https://www.appsavvy.ca/privacy.html set on both app records.
- UMP message "European regulations message - SMSTS SSSTS Test
  Prep UK" **PUBLISHED** (2 apps, English + 31 languages, Consent
  On, Manage options On, Do not consent Off, Close Off).
- Prod IDs in tree + `usingTestAdIds=false` (commit ae54485).
  App Store link inside AdMob is a post-live step only.

### Firebase — done (shared project appsavvy-fleet-4)
- Android app `1:226264320797:android:b9a33a625605893dbaeff4`,
  iOS app `1:226264320797:ios:410acbf52e01239abaeff4` registered
  via `tools/firebase_setup_smsts.mjs` (idempotent, service-account
  route). google-services.json in tree trimmed to the single
  com.rs.smsts client; GoogleService-Info.plist in ios/Runner/.
- Remote Config: `min_build_number` already = 1 (template v3) —
  verified by read-back, left unchanged (never touch sibling keys).

### SDK wiring — stubs replaced (commit a905492)
- Deps pinned to the fleet set (google_mobile_ads ^7.0.0,
  purchases_flutter ^11.0.0, firebase_core ^3.15.1, analytics
  ^11.5.2, crashlytics ^4.3.10, remote_config ^5.4.0,
  flutter_local_notifications ^18.0.1, timezone, ATT plugin).
- Services: Firebase/Crashlytics/Analytics init, RC fetch →
  rc_min_build, RevenueCat configure + listener + purchase/restore,
  ATT → UMP → MobileAds, adaptive BannerSlot on Home (known-free
  only), preloaded interstitial under the 1/180s cap, retention
  19:00 local fail-closed. Paywall buys/restores for real with
  store prices; honest "not available" when the store stack never
  configured. Startup runs in a guarded zone (google_mobile_ads
  reports channel errors on internal futures).
- Gradle: google-services 4.4.3 + crashlytics-gradle 3.0.7,
  applied when the config file is present. ATT usage string added.
- Re-QA on the exact tree: analyze 0 errors / 0 warnings; flutter
  test — only the two pre-existing flaky probes fail (R03 30-day
  boundary race; V06 landscape tap-point), both reproduced on the
  unmodified baseline ff3380d. All P/R/S contract probes pass.
- Asset Guard: exit 0, 40 apps, 0 findings.

### Still owed before strict-ready / submit (exact blockers)
1. Real-UI screenshots, all form factors (ASC 6.9" + 13"; Play
   phone + 7" + 10") on the exact build + Gary/Pixel real-font
   zoom PASS — Mac queue after Mardi Gras, Clear Speaker, 18th
   Edition. The 30 store-assets frames are mock UI and cannot pass.
2. IAP + subscription review screenshots from the real paywall
   capture (both ASC products sit in MISSING_METADATA until then).
3. Sandbox purchase/restore + ATT proof on device (fleet-wide
   vault gate — sandbox password is one-way in the Secure Vault).
4. iOS project scaffold: this tree ships without Runner.xcodeproj;
   the Mac build lane generates/verifies it at build time.
5. Win-back offer — after subscription approval (see ASC above).
6. GitHub repo → Private + deploy key — owner sudo verification.
- NO SUBMIT: AppSavvy iOS was 4/4 and Play 9/3 over cap at
  build-out. Slot-open only.
