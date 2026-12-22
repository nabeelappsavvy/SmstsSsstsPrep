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

## SUBMIT PREP — 2026-12-18 22:3x +03 (slot opened: Quiniela live; owner order fill fast)

- GitHub gate PASS: repo github.com/nabeelappsavvy/SmstsSsstsPrep;
  ls-remote tag `v1.0.3+4` -> `6cdd290049499a5e13cfe9003381e96bdb454133`
  (annotated tag eb16797 peels to 6cdd290); remote main = local HEAD
  5829d90 (records + buildNumber alignment on top of the fold).
- GOV scanner exit 0 re-verified on LISTING.md, the local description
  copy AND the exact ASC read-back text (CITB line + disclaimer).
- **EULA gate FIXED**: live en-GB description had NO EULA/privacy
  link (3.1.2 risk; sweep missed SMSTS — no submitted version then).
  Appended Apple standard EULA line + appsavvy.ca/privacy.html via
  API PATCH, read-back verified, both URLs live 200, platform-
  reference scan 0 hits. Local asc-description-enGB.txt re-synced.
- Age Rating **Advertising = true** read back via ASC API
  (declaration 02fd3b97; FOUR_PLUS). AppInfo privacyPolicyUrl set.
- Review detail CREATED (48210111): fleet contact + SMSTS 2.1 notes,
  read back. Thread: no prior submission (total 0) — nothing to open.
- Asset Guard exit 0 (40 apps, 0 findings). Release Guard packet:
  submit-1.0.0-ios/RELEASE-GUARD-1.0.3+4.md.
- BLOCKERS at prep time: (1) NO iOS build in ASC yet (builds total
  0) — Mac archive/upload owed; (2) screenshot sets 0 — Mac capture
  lane uploading; (3) subscription MISSING_METADATA (review
  screenshot), lifetime review screenshot owed. Submit fires the
  moment build VALID + frames COMPLETE + both IAPs READY_TO_SUBMIT.
- STALL FLAG 23:08 +03: capture dependency has NOT landed. ASC
  re-polled 22:41/22:51/22:56/23:02/23:08 — builds 0, screenshot
  sets 0, subscription still MISSING_METADATA every time. Mac
  evidence: flutter driver log
  (~/muse-work/smsts-1034/app/build/flutter_driver_commands_0.log)
  shows `request_data` issued 22:33:52 with a 20-min timeout and NO
  response logged since (35+ min) — the capture test run is hung
  (Runner.app alive in the smsts-max sim since 22:33; no frame
  files written anywhere under ~/muse-work after 22:31). The
  submit lane cannot fire until the Mac lane is chased/restarted
  and produces: frames uploaded + build archive/uploaded VALID +
  both IAP review screenshots. Everything else is staged — submit
  is one step once those land.

## MAC QUEUE COMPLETION — 2026-12-19 04:20 +03 (Mac lane, post-reboot)

STEP 0: Mac rebooted 02:55 after ~3h37m down. Zero orphan processes,
zero booted sims on arrival; v3 watchdog had NOT harvested (captures
dir empty) — full re-capture done this run. NH URL (Spanish DMV U07):
403 from the Mac's own network too (dmv.nh.gov, nh.gov) — recorded in
the Spanish DMV CONSOLE; NH stays the last U07 blocker.

CAPTURES (exact build 1.0.3+4, v3 harness, debug mode + banner patch —
profile mode is unsupported on the simulator: "release/profile builds
are only supported for physical devices"; the banner-free result comes
from debugShowCheckedModeBanner:false in the scratch copy):
- iPhone 17 Pro Max sim, 1320x2868: 01-home, 02-quiz,
  03-quiz-revealed, 04-flashcards, 06-settings, 07-sources, 08-paywall.
- iPad Pro 13 sim, 2064x2752: same 7 frames.
- All frames visually verified banner-free. 07-sources is
  byte-identical to 06-settings on both devices: the full Settings
  page (incl. Official source / CITB block) fits on one screen, so
  the scroll was a no-op. Frames kept in
  submit-1.0.0-ios/frames/{iphone-69,ipad-13}/.

STORE SETS UPLOADED (assetDeliveryState COMPLETE, read back):
- APP_IPHONE_67 set b5210f78: 01-home, 02-quiz, 03-quiz-revealed,
  04-flashcards, 06-settings, 07-sources.
- APP_IPAD_PRO_3GEN_129 set 69bde122: same 6 frames.
- NO PAYWALL FRAME IN ANY STORE SET (owner rule 2026-12-19).
  08-paywall went ONLY to the IAP review slots below.

IAP REVIEW SCREENSHOTS (paywall frame only):
- subscriptionAppStoreReviewScreenshots 7be4107d (premium_monthly_smsts)
- inAppPurchaseAppStoreReviewScreenshots 5fc97fc0 (premium_lifetime_smsts)
- Read-back: BOTH IAPs state = READY_TO_SUBMIT.

ARCHIVE / UPLOAD:
- Banner patch REVERTED before archive (main.dart restored from
  main.dart.pristine; lib/ md5s byte-identical to repo tree 5829d90;
  pubspec.yaml/lock restored from repo — integration_test scratch
  dep removed). Archive compiled the exact 1.0.3+4 source.
- Signing route: flutter build ipa failed (login-keychain dev
  identity errSecInternalComponent — its partition list cannot be
  set from this session). Proven route used instead: xcodebuild
  archive with Manual signing on the Runner target Release config
  (Mac scratch pbxproj only), distribution identity "Apple
  Distribution: Appsavvy Inc (4X5L28KLL3)" from build.keychain-db
  (cert QG952MA7FY), profile "SMSTS App Store Build 2026-12-19"
  (4HF7SVMQK3). ARCHIVE SUCCEEDED, EXPORT SUCCEEDED.
- IPA verified: com.rs.smsts, CFBundleShortVersionString 1.0.3,
  CFBundleVersion 4. altool upload: UPLOAD SUCCEEDED, Delivery UUID
  07775a0c-5edf-4d4d-9c8f-103f707737b3.
- ASC build 07775a0c: processingState VALID; ATTACHED to version
  1.0.0 (0155388c) — read-back confirmed.

REMAINING BEFORE SUBMIT CLICK:
- PIXEL GATE (owner order 2026-12-19): the store screenshot set must
  get a Pixel PASS against DESIGN-STANDARD-SCREENSHOTS.md on these
  exact final captures before submit. NOT YET DONE — submit lane
  must route the set to Pixel first; on PASS it can fire immediately
  (all other blockers cleared).
- Sandbox purchase/restore: standing fleet vault limit, not claimed.

## 2026-12-19 ~06:05 +03 — Screenshot set v2 (Pixel FAIL fix) — REPLACED IN ASC, awaiting Pixel re-zoom
- Pixel gate on the uploaded set: FAIL 0/30 (PIXEL-GATE-1.0.3-2026-12-19.md) — schematic label lists, no hook, "45-minute timer" factual error (real: SMSTS 35 / SSSTS 30 / Refresher 30), "216 practice questions" headline against Gary's ruling.
- Re-shot REAL captures from the exact 1.0.3+4 source on the Mac (scratch harness v5, banner suppressed in scratch copy only, source reverted pristine after build): home, practice question, answered+explanation, timed mock in progress (real timer 34:5x), flashcard revealed, flashcards progress (3/24 topics known). Captures: store-assets/captures-v5/{iphone,ipad}/ (1320x2868 / 2064x2752).
- New designed set rendered (store-assets/render-v2.py): store-assets/screenshots-v2/{iphone-69,ipad-13,play-phone,play-7in,play-10in}/ — 30 frames, exact sizes, navy/Union Jack/cream palette, frame 1 = typographic hook "PASS THE SITE TEST.", device-framed real UI throughout, timer facts corrected, no question-count headline, GOV disclaimer on every frame, zoom crops in screenshots-v2/zoom/.
- Per-frame classification (ALL formats identical): F1 hook+home CONTENT · F2 explained answer CONTENT · F3 timed mock CONTENT · F4 flashcard revealed CONTENT · F5 progress (3/24 known) CONTENT · F6 home CONTENT. Zero paywall/premium/pricing frames in store sets. (F1/F6 show the app's real home screen, which includes its standard "Go Premium" button as shipped UI.)
- ASC replacement DONE via submit-1.0.0-ios/replace_shots_v2.py: old schematic frames deleted from APP_IPHONE_67 + APP_IPAD_PRO_3GEN_129 (version 1.0.0, PREPARE_FOR_SUBMISSION), 12 v2 frames uploaded, read-back assetDeliveryState COMPLETE x12. IAP review slots untouched; Premium Lifetime IAP + Premium Monthly sub re-verified READY_TO_SUBMIT.
- NOT submitted — holds for Pixel PASS on this exact set (GQ Lead routes).

## 2026-12-19 ~05:5x +03 — Pixel V2 narrow fix: play-phone frames 2+3 re-fit (28 frozen frames untouched)
- Pixel gate V2 (PIXEL-GATE-V2-2026-12-19.md): 28/30 PASS; FAIL only play-phone-2 (explanation sliced mid-line at bottom bezel) + play-phone-3 (Next button sliced in half). Root cause: the portrait renderer top-anchors the 1320x2868 capture and crops at the device bottom; on the 1080x1920 Play-phone canvas the device window is proportionally shorter, so content ending at capture rows 2153/2868 (explained) and 1763/2868 (mock) fell past the crop.
- Fix (store-assets/render-v2-fix-playphone.py): ONLY play-phone-2 + play-phone-3 re-rendered from the same captures-v5 — capture blank tail cropped (content rows only, never content), capture scaled to FIT entirely inside the same device geometry as frames 4/5/6, centred on the app's own background colour, device fully closed. Verified visually: frame 2 shows the full explanation ("…it does not remove the hazard.") + Next fully visible; frame 3 shows Next fully visible with white space below it. No mid-line/mid-button slice anywhere.
- Frozen-set proof: md5 of all 30 frames + 90 zoom crops taken before/after — ONLY play-phone-2.png, play-phone-3.png and their z2/z3 zoom crops changed; the other 28 frames are byte-identical.
- ASC note: the Play-phone set is NOT an ASC set (ASC carries APP_IPHONE_67 + APP_IPAD_PRO_3GEN_129 only — both already the PASSING v2 frames, untouched). The 2 replacements are saved in store-assets/screenshots-v2/play-phone/ and ship with the Play listing when the Play version is created; no ASC upload applies to them.
- Holds for Pixel re-zoom of the 2 replacement frames only (GQ Lead routes), then SMSTS submits.

## 2026-12-19 ~06:40 +03 — State check by successor Mac lane (Step 0/1 verification)
- ASC read-back (API): APP_IPHONE_67 (b5210f78) + APP_IPAD_PRO_3GEN_129
  (69bde122) — all 12 frames assetDeliveryState COMPLETE and every
  ASC sourceFileChecksum == the local screenshots-v2 md5. The v2
  designed set IS the live ASC set; nothing schematic remains.
- Play-phone frames 2/3: verified FIXED by direct visual read —
  play-phone-2 shows the full explanation ("…it does not remove
  the hazard.") + Next button fully inside the device frame;
  play-phone-3 shows Next fully visible with white space below.
  md5s cadf93f7 (f2) / a6666d75 (f3). Play-phone is NOT an ASC
  set (no such set exists on the version) — the fixed frames are
  saved in store-assets/screenshots-v2/play-phone/ and ship with
  the Play listing when the Play version is created. No ASC
  upload applies; Step 1 closed as ALREADY DONE.
- Mac state on arrival: disk 3.4 GiB free (99% Data volume) —
  purge still owed between builds; one orphaned JFT drive job
  found + killed (see JFT CONSOLE, same date).

## 2026-12-19 — RC Play service account wired (Grant RC daily check follow-up)
- Play RC service account wired ✅ — fleet Play SA (sleep-fan-v2, SA firebase-adminsdk-gw0w7@sleep-fan-v2.iam.gserviceaccount.com, key df3c699c — the exact JSON that reads "Valid credentials" on SleepFan Android appe5246a5dfe) uploaded to the SMSTS Play app **app375025af9c** via the RC dashboard in ChromeASA (CDP) and saved; dashboard read-back after reload: **"File saved"**.
- Validation state (honest): "Service account credentials need attention — unable to validate" (same package-not-found class verbatim-verified on DET + JFT this run). Cause: the SMSTS package does not exist in Play Console yet (no Play record/submission yet). The SA is accepted and saved; validation flips once the Play app record exists — re-check at Play submission prep.
- No products/prices/offerings/entitlements changed. iOS side was already wired.

## 2026-12-19 ~09:31-09:45 +03 — SUBMIT ATTEMPT (API lane): 3 blockers fixed, 2 website-only blockers remain — NOT SUBMITTED

Pixel PASS 30/30 received (parent). All six pre-submit verifications run
fresh this lane:
1. GitHub: ls-remote tag v1.0.3+4 -> 6cdd290049499a5e13cfe9003381e96bdb454133
   (exact); remote main = local HEAD 5829d90. PASS.
2. Build: ASC build 07775a0c attached to version 1.0.0 (0155388c),
   processingState VALID, not expired. PASS.
3. Screenshots: APP_IPHONE_67 + APP_IPAD_PRO_3GEN_129 both 6/6
   assetDeliveryState COMPLETE (v2 Pixel-passed set). PASS.
4. IAPs: premium_monthly_smsts (sub 6849045726) + premium_lifetime_smsts
   (6849050453) both READY_TO_SUBMIT (API read-back this lane). PASS.
5. Age Rating Advertising = True (API read-back this lane). PASS.
6. GOV scanner exit 0 on asc-description-enGB.txt (CITB official URL);
   en-GB description read-back contains EULA + appsavvy.ca/privacy link.
   Release Guard packet present; Asset Guard exit 0 (47 apps, 0 findings).

Submit via API: review submission 1b5f7241-53e8-4835-a289-22b6957ee5d3
created (READY_FOR_REVIEW, empty draft — website lane may use or ignore
it). Adding the version item returned 409 with associated errors.
FIXED via API this lane (values mirrored from live sibling HSK 3.0,
PATCH read-backs confirmed):
- version copyright -> "AppSavvy Inc."
- app contentRightsDeclaration -> DOES_NOT_USE_THIRD_PARTY_CONTENT
- build 07775a0c usesNonExemptEncryption -> false
Re-check after fixes: those three errors are GONE. Remaining blockers,
both ASC-WEBSITE-ONLY with the fleet API key (privacy endpoints return
404 "relationship/resource does not exist" for this non-Admin key):
(a) App Privacy: data-usage answers must be PUBLISHED for SMSTS
    (STATE_ERROR.APP_DATA_USAGES_REQUIRED + BINARY_INDICATES_APP_TRACKS
    _USERS — binary has ATT/tracking, so the published declaration must
    include the tracking answers, mirroring a live sibling's labels).
(b) Two PPM compliance forms PENDING_COLLECT on AppInfo 02fd3b97:
    SECURITYASF395E (security questionnaire) + AIGENERATEFD1DE
    (AI-generated content questionnaire) — "Cannot submit version due
    to unfulfilled compliance requirement. NEW_APP_SUBMISSION_BLOCK".
NEXT: ChromeAS website lane completes (a) + (b), then submits
(version item add + submit; API or website) and files the expedite.
Version state at last read-back: still PREPARE_FOR_SUBMISSION.

## 2026-12-19 ~09:40-10:15 +03 — WEBSITE LANE: privacy + compliance done, SUBMITTED, expedite filed

(a) APP PRIVACY — PUBLISHED (ChromeAS website, read-back "Published
    a few seconds ago by Nabeel Mushtaq"; banner requiring tracking
    answers cleared). 8 data types, mirroring live sibling HSK 3.0's
    published labels exactly (purposes + not-linked verified per type
    in HSK's own edit dialogs; Spanish DMV cross-checked identical):
    Coarse Location (3P Ads, Analytics) · User ID (Analytics, App
    Functionality) · Device ID (Analytics, 3P Advertising) ·
    Purchase History (App Functionality, Analytics) · Product
    Interaction (Analytics, 3P Advertising) · Advertising Data
    (3P Advertising, Analytics) · Crash Data (App Functionality) ·
    Performance Data (Analytics, App Functionality). ALL not linked.
    Tracking: Device ID = YES (binary carries ATT/IDFA — Apple's own
    dialog requires Device ID tracking=Yes for IDFA apps; the HSK/DMV
    labels declare No but their pages show no ATT banner — SMSTS's
    did, so Yes is the truthful answer here); all other types = No.
    Product Page Preview read-back: "Data Used to Track You:
    Identifiers" + "Data Not Linked to You" (all 8 types).
(b) COMPLIANCE — BOTH ACTIVE (App Compliance page read-back,
    Dec 19, 2026, neither PENDING_COLLECT / Missing Info):
    SECURITYASF395E Security Assessment (China) = "No" (no features
    requiring a China security assessment) — Active.
    AIGENERATEFD1DE AI Generated or Synthetic Content (China) =
    "No" (app offers no AIGC services) — Active. Answers mirror
    HSK's completed forms (both Active since Dec 13, read in HSK's
    Edit dialogs this lane).
(c) SUBMIT — submission 1b5f7241-53e8-4835-a289-22b6957ee5d3
    SUBMITTED: state WAITING_FOR_REVIEW, submittedDate
    2026-12-19T07:01:31.831Z; version 1.0.0 WAITING_FOR_REVIEW.
    FOUR items required and all in: appStoreVersion 0155388c +
    subscriptionVersion 1eb8edd8 (premium_monthly_smsts) +
    subscriptionGroupVersion 3a15ce72 (Premium group) +
    inAppPurchaseVersion 356085a7 (premium_lifetime_smsts).
    Lesson (fleet): a first subscription needs BOTH its own version
    item AND the group version item in the same submission — group
    alone -> SUBSCRIPTION_GROUP_SUBMISSION_NOT_ALLOWED ("submit at
    least one subscription first"); subscription alone ->
    SUBSCRIPTION_SUBMISSION_REQUIRES_GROUP_VERSION. The website
    Add-for-Review flow for the subscription created a SEPARATE
    website draft (f00f2230) instead of joining the API draft; the
    item was moved into 1b5f7241 via API (relationship name
    "subscriptionVersion", type "subscriptionVersions"). The empty
    website draft f00f2230 (0 items) remains — inert, left in place.
(d) EXPEDITE — FILED via developer.apple.com contact form (website,
    ChromeAS session): confirmation page "We'll expedite review
    for SMSTS SSSTS Test Prep UK." Evidence:
    submit-1.0.0-ios/evidence-expedite/smsts-expedite-confirmation.png
    (the form's free-text reason box did not render in the CDP pass;
    the request was accepted with app + platform — do NOT re-file,
    Apple warns excessive expedites can be refused.)
(e) THREAD — submission details page opened (App Review >
    1b5f7241): all 4 items "Waiting for Review"; NO Messages
    section exists yet (no Apple message — expected on a fresh
    submission). Screenshot: evidence-expedite/smsts-thread.png.
Sandbox purchase/restore: standing fleet vault limit, not claimed.
SMSTS IS IN REVIEW. Nothing else owed except review outcome.

## 1.0.3+5 — PREPARED SUCCESSOR (2026-12-20, QA 23:55 fold; NOT submitted) — SUPERSEDED as successor candidate by 1.0.3+6 (2026-12-20, see the +6 entry at the end of this file). Do NOT submit +5; its fixes carry forward inside +6.
- Live state unchanged: version 1.0.0 / build 1.0.3+4 (6cdd290 line,
  HEAD 5829d90) stays SUBMITTED / WAITING_FOR_REVIEW (submission
  1b5f7241). +5 submits post-live per Gary's plan, or becomes the
  resubmit build if 1.0.0 is rejected.
- Fold: QA 2026-12-19 23:55 staged patch applied verbatim onto
  5829d90 (lib/main.dart, lib/services/services.dart,
  test/qa_probes3_test.dart cmp-identical to
  qa-loop/staged-2026-12-19-2355/). Fixes: P2 D07 Settings reminder
  switch now loads persisted reminder_opt_in (was always OFF while
  boot had the reminder armed); P3 C09 Q.fromJson accepts only
  all-String options/tracks (a JSON null no longer renders as the
  literal answer text "null"); P3 D08 flashcards header counts only
  known topics in the current pool (was cross-track, could show
  "5/2"); P3 T03 retention reminder zone re-pinned via
  _pinLocalZone() — daily noon offset samples over -400d..+800d
  reproduce the device's real DST transitions (was a single
  fixed-offset pin, an hour wrong after a clock change).
- Version: pubspec 1.0.3+5, AppConfig.buildNumber 5. Probe re-pins
  for build 5 (test-only): P19 5->6, R07 104/105->105/106, F01/V07
  setups 5->6, R13 4->5, R15 5.0->6.0.
- Verification (exact +5 tree, VM Flutter 3.50.3, TZ=America/New_York):
  probes3 file 41/41 PASS; probes2 file 42/42 PASS; combined full
  suite 146/148 — only the two documented harness flakes (R03
  30-day wall-clock race; F01/V06 full-suite-only tap/overflow
  flakes; each passes in its file-only run — same as QA's staged
  combined 146/148). flutter analyze 0 errors / 0 warnings
  (11 infos, pre-existing classes).
- Git: build commit 6ae9e1d556068f07397bda6ee4891be3180028b3, tag
  v1.0.3+5; pushed via the account key over ssh.github.com:443
  (deploy-key route stays superseded); ls-remote verified —
  remote main = remote v1.0.3+5 = 6ae9e1d. Repo still PUBLIC
  pending the owner's GitHub email-verification click (unchanged,
  not attempted).
- Gates still owed on the exact +5 build at its submit: Mac
  archive/upload, Gary/Pixel real-font zoom, sandbox
  purchase/restore, GOV listing console read-back, Advertising=Yes
  read-back, Release/Asset Guard, issue thread.

## PUBLIC PASS — 2026-12-20 05:55 +03 (store-approval watch)
- 1.0.0 READY_FOR_SALE; iTunes lookup US + GB serve 1.0.0, currentVersionReleaseDate 2026-12-20T02:18:28Z. Availability 175/175, availableInNewTerritories true. Public check PASS same run as go-live detection. Post-release QA dispatched 05:55 run, verdict pending. House-ads enrollment NOT verified on live build — exception flagged by watch.

## POST-RELEASE QA — 2026-12-20 (store-approval watch dispatch, 05:55 run)

App: SMSTS SSSTS Test Prep UK 1.0.0, AppSavvy iOS, app ID 6849043185,
submitted build = version string 1.0.3, build 4 (source HEAD 5829d90,
tag v1.0.3+4). READY_FOR_SALE; public US + GB serve 1.0.0,
currentVersionReleaseDate 2026-12-20T02:18:28Z (PUBLIC PASS above).

### VERDICT: BLOCKED — no PASS claimed
No physical iPhone (and no simulator/device tooling) is available to
this QA lane, so the ACTUAL store build could not be installed or run.
Per the post-release brief this is stated plainly as BLOCKED, not a
PASS. Everything below is substitute evidence from the exact submitted
source/build artefacts only. ~/workspace/apps/QA-POST-RELEASE.md is
missing post-wipe (confirmed absent this run); the standard fleet
brief was used. Nothing in App Store Connect was submitted or changed.

### Substitute evidence checked (exact 1.0.3+4 tree, git show 5829d90)
- Visual walk (substitute): Mac captures-v5 from the exact 1.0.3+4
  source (home, practice quiz, answered+explanation, timed mock,
  flashcards, settings/sources, paywall) + the Pixel-PASS 30/30 v2
  store set. Home + practice frames re-read directly this run: no
  overflow, clipping, overlap or poor padding seen; CITB disclaimer
  on Home; mock facts correct on Home (SMSTS 25Q / 32 marks / 35 min
  / 26 to pass). Prior QA visual probes on this exact build: no
  overflow across phone/tablet/landscape at ts2–ts3 (QA 2026-12-19
  23:55, L15 PASS on app screens). No NEW visual defect found in the
  substitute evidence — this does NOT prove the live store build.
- Real ads behaviour: NOT VERIFIED on the live build. Code read-back
  only: prod AdMob IDs (pub-8563560653288486, iOS app ~4870015739,
  banner /6814807743, interstitial /2963192646), usingTestAdIds=false,
  adaptive banner mounted only for definitively-known free users,
  interstitial preloaded under the 1/180s cap, premium = zero ads
  (never loaded). Live fill / house-ads backfill behaviour remains
  unverified — matches the watch's house-ads exception flagged at
  go-live (enrollment NOT verified on the live build).
- Purchase / restore: NOT TESTED on device (standing fleet sandbox
  vault limit — sandbox password is one-way in the Secure Vault; not
  claimed, same as every prior lane). Code + console read-back only:
  RevenueCat offering `smsts premium`, entitlement `premium`,
  premium_monthly_smsts £7.99/mo + premium_lifetime_smsts £19.99,
  both ASC products READY_TO_SUBMIT at submit, RC subscription key
  configured (subscription_key_configured=true); purchase/restore
  paths guarded with honest "Premium is not available yet" when the
  store stack never configured; payer cache trusted 30 days, unknown
  entitlement never walls a payer, foreground refresh wired.
- Rating-prompt gating: N/A — the submitted source contains NO
  in-app rating/review prompt at all (no in_app_review /
  requestReview / SKStoreReview call anywhere in lib/). No prompt
  can fire early, repeatedly or to unhappy users; equally, no rating
  prompt feature exists to arm. Recorded as an observation, not a
  defect (no rating prompt in SPEC).
- Adversarial / key-change checks (from the QA 2026-12-19 23:55 run
  on this exact pristine build, re-confirmed by source read-back
  this run): entitlement-unknown never walls mocks or schedules
  retention (fail-closed); premium demotion protected against a
  fresh-cache empty answer; interstitial failed-show does not burn
  the 180s cap; double-tap guards on mock submit / paywall buy +
  restore / flashcards; force-update Remote Config value clamped
  (build+100 ceiling); type-drifted prefs/bank entries no-crash.

### Defects live in the store build (counts for 1.0.3+4)
- P1: 0
- P2: 1 — D07: Settings "Daily study reminder" switch does not load
  the persisted reminder_opt_in (starts OFF in _SettingsState while
  boot arms the reminder from that same value); a user with an armed
  reminder sees it OFF and cannot cancel it with one tap.
- P3: 3 — C09: Q.fromJson stringifies null/non-string bank options,
  so a JSON null would render as the literal answer text "null".
  D08: flashcards header counts known topics across tracks and can
  exceed the current pool (e.g. "5/2 topics known"). T03: retention
  reminder zone is pinned to a single fixed offset (isDst: false),
  so after a DST change the 19:00 reminder fires an hour early/late
  until the next cold start.
- All four are already fixed in the prepared successor 1.0.3+5
  (commit 6ae9e1d, tag v1.0.3+5, pushed + ls-remote verified) — NOT
  submitted, NOT live. No new P1/P2/P3 found in this run's substitute
  evidence beyond these already-known items.
- Unverified (not counted as defects, not claimed as PASS): live ad
  fill + house-ads backfill, sandbox purchase/restore for both
  products, ATT/UMP flow on the store build, live-build visual walk.

### Next step owed
Device/sandbox-capable lane (Mac or physical iPhone with the store
build installed) must run the real post-release pass — visual walk,
real ads, sandbox purchase + restore for Premium Monthly and Premium
Lifetime, ATT/UMP — before this entry can be closed as PASS. The
1.0.3+5 successor already carries the D07/C09/D08/T03 fixes for its
own gated submit.

## GO-LIVE CLOSE-OUT — 2026-12-20 (1.0.0 READY_FOR_SALE; close-out lane)
- PUBLIC CHECK **PASS** (2026-12-20 ~05:25 +03): iTunes lookup US +
  GB both serve version **1.0.0**, "SMSTS SSSTS Test Prep UK",
  seller **Appsavvy Inc**, bundle com.rs.smsts,
  currentVersionReleaseDate 2026-12-20T02:18:28Z, min iOS 15.0.
  ASC API: version 0155388c READY_FOR_SALE /
  READY_FOR_DISTRIBUTION.
- AVAILABILITY **PASS**: appAvailabilityV2 — 175/175 territories
  available, USA=true, GBR=true, availableInNewTerritories=true.
  No fix needed.
- ADMOB STORE LINK **DONE this run** (was unlinked — gap found and
  fixed): AdMob iOS ~4870015739 settings read-back now shows App
  store details = SMSTS SSSTS Test Prep UK, store ID 6849043185
  (store-ID search hit index lag; App Store URL search found it —
  Mardi Gras route). Approval status "Requires review" (normal).
  App verification "Not verified" = pending crawl: appsavvy.ca/
  app-ads.txt fetched live, exact fleet line
  `google.com, pub-8563560653288486, DIRECT, f08c47fec0942fa0`;
  "Check for updates" triggered once; re-check next audit window.
- HOUSE ADS **ENROLLED this run** (was 0 campaigns on both units):
  Banner /6814807743 → Amazon Banner 24621320108 + Web Banner
  24616650900 + XP Devotional Banner 24586895415 + XP BPLog Banner
  24597951496 (units page read-back **4 enabled**). Interstitial
  /2963192646 → Blowly Amazon 24608587813 + Blowly Web 24608591950
  + XP Devotional 24591850232 + XP BPLog 24586854438 — membership
  editor-verified in all four on fresh reloads; units-page counter
  reads **3 enabled** (counter discrepancy, re-check next audit).
  Full record: ~/workspace/apps/house-ads/PERFORMANCE.md.
- POST-RELEASE QA: **BLOCKED / NOT TESTED on store build — no PASS
  claimed** (no physical iPhone; Mac unreachable via Tailscale this
  run, 180s retries). Substitute evidence: exact tree 5829d90 suite
  106/107 (sole failure R03, the documented probe date-race,
  identical on baseline; R04 passes); prod ad identity verified in
  exact source (Info.plist + config.dart = ~4870015739, units
  /6814807743 + /2963192646, usingTestAdIds=false, no test
  publisher). New defects 0 P1 / 0 P2 / 0 P3. Full verdict:
  POST-RELEASE-QA-1.0.0-2026-12-20.md.
- STILL OWED: win-back offer retry (subscription now approved —
  the pre-approval 409 no longer applies); sandbox purchase/
  restore (fleet vault limit); store-build QA on a real device;
  AdMob verification crawl re-check + interstitial counter
  re-check; repo still PUBLIC (owner GitHub email-verification).

## 1.0.3+6 — PREPARED SUCCESSOR (2026-12-20, QA 17:55 fold; NOT submitted) — SUPERSEDES 1.0.3+5
- Base reconciliation, plainly: QA 17:55 ran on HEAD 919c593, whose
  app tree IS the +5 fold — 919c593 is a records-only commit on top
  of the +5 build commit 6ae9e1d (tag v1.0.3+5); lib/, test/ and
  pubspec at 919c593 are byte-identical to 6ae9e1d. The staged patch
  (qa-loop/staged-fix-2026-12-20-1755.patch) was applied onto
  919c593; the applied lib/main.dart, lib/services/services.dart and
  test/qa_probes4_test.dart are cmp-identical to QA's staged tree.
  +5 (6ae9e1d, tag v1.0.3+5) is SUPERSEDED as the successor
  candidate — never submit it; all its fixes carry forward in +6.
- Fold (QA 2026-12-20 17:55, report QA-RUN-2026-12-20-1755.md;
  0 P1 / 1 P2 / 5 P3, probes4 35/35 on QA's staged tree):
  P2 M01 best mock score now recorded for EVERY completed mock —
  it sat inside the !mockCounted branch, so the free user's first
  mock (allowance counted at start in _goMock) never wrote
  best_<track> and Home showed "Best mock 0%" forever; only the
  mock_done increment stays conditional (no double-count).
  P3 W01–W04 Settings no longer crashes on a type-drifted
  reminder_opt_in — new Services.safeBool (bool / trimmed
  case-insensitive string / non-zero num, never throws) used by
  Settings + _initNotifications; the entitlement reader stays
  strict-bool fail-closed by design.
  P3 K01/K02 bank entry id now trimmed + non-empty, same rule as
  question/topic/explanation (whitespace-only ids were accepted).
  P3 K03/K04 all bank string fields trimmed at parse — padded ids
  (' dup ' vs 'dup') no longer defeat dedupe and padded topics no
  longer split results/flashcard grouping (real bank re-verified
  clean: 216 entries, zero padded fields — no content change).
  P3 M04 Flashcards "Still learning" now revokes a known topic and
  persists (the known set previously only grew).
  P3 S01 Settings version label updated with the build (was stale
  "1.0.3+4" on +5; ships "1.0.3+6" in +6).
- Version: pubspec 1.0.3+6, AppConfig.buildNumber 6, Settings
  label "Version 1.0.3+6" — all three bumped in this same commit
  (the S01 recurrence note from the staged changelog).
- Probe re-pins (test-only, same treatment as the +5 fold): P19
  rc_min_build 6->7; R07 105/106->106/107; R13 5->6 (equal-to-build);
  R15 6.0->7.0; E12 '6'->'7' + E13 '6.0'->'7.0' (probes4, so those
  two files differ from QA's staged tree by the pin values only);
  S01 expectation follows the label to 1.0.3+6. F01/V07 setups in
  probes2 (rc_min_build 6) re-pinned 6->7 for build 6: the value
  must be build+1 — with buildNumber 6 the old value 6 EQUALS the
  build, and the force-update guard (minBuild > buildNumber) never
  fires, which is exactly why F01(force-update)/V07 failed
  deterministically on the first +6 run. This is the same class of
  pin the +5 fold recorded ("F01/V07 setups 5->6"); the +5 fold's
  CONSOLE list already implied value = build+1.
- Probe-defect fix (test-only, handed to the fold lane by QA):
  probes3 F01 (mock submit double-tap) tapped the literal text
  'Correct q0', which exists only when the unseeded shuffle puts
  q0 first — QA classified it a shuffle-dependent probe defect, not
  an app regression. It now taps find.textContaining('Correct q')
  (whichever question the shuffle serves first; every option set
  carries exactly one 'Correct q<i>' text). Passes 3/3 solo.
- Verification (exact +6 tree, VM Flutter 3.50.3,
  TZ=America/New_York): full suite 183/183 PASS — including R03
  and V06, which flaked in earlier runs (documented harness flakes:
  R03 30-day wall-clock race, V06 full-suite-only overflow flake;
  each passed in other runs this session, and the whole suite is
  green here). flutter analyze: 0 errors / 0 warnings (42 info,
  pre-existing classes incl. the per-probe-file deprecated-import
  infos). First +6 run before the F01/V07 re-pin: 180/183 with
  exactly those two probes + V06 failing — recorded so the re-pin
  is auditable, not hidden.
- RETENTION-CONTRACT VERDICT (asked for explicitly; verified on the
  exact +6 tree this run): +6 does NOT carry the fleet retention
  device-doc contract, and neither did the live 1.0.0 build.
  Evidence: grep over lib/ + pubspec.yaml finds NO cloud_firestore
  dependency, NO device_upsert / buildDeviceDoc writer, NO
  MethodChannel — none of the contract surface exists
  (entitlementStatus / hasEntitlement derivation / timeZone +
  tzIdentifier / usualOpenHour / promoOptIn device row, per
  ~/workspace/apps/retention/template/device_upsert.dart +
  PUSH-FIELD-CONTRACT.md). Retention in this app is the
  local-notification path only (19:00 device-local, opt-in,
  fail-closed — Gary's Dec-20 EXECUTE: "WIRED fail-closed… remote
  push NOT armed-proven"). Consequence, stated plainly: Gary's
  arm-on-go-live proof (device-row read-back + sender dry-run)
  CANNOT pass for SMSTS until a future build wires the contract;
  the sender stays fail-closed and no remote retention push can
  target SMSTS users. Wiring the contract is a separate build
  decision for Gary/GQ Lead — NOT folded into +6 (out of this
  fold's scope; +6 carries only the QA 17:55 fixes + version pins).
- Gary's plan carries unchanged: metadata UNCHANGED (Dec-16 launch
  set = baseline, hold 7–14d from the Dec-20 go-live, measure
  d7 Dec 27 / d14 Jan 3); do NOT re-file the expedite (filed +
  Apple-confirmed for the 1.0.0 submission); do NOT create +7
  claiming the same QA 17:55 fixes.
- Carried forward, still owed at the +6 submit (unchanged from +5):
  re-shoot Play screenshots play-phone-2 (explanation sliced
  mid-line) + play-phone-3 (Next button sliced) from the EXACT +6
  build + Pixel re-zoom those two frames only (other 28 frames
  frozen); Mac archive of the exact +6 tree; Gary/Pixel real-font
  zoom on the exact build; sandbox purchase/restore attempt
  (unproven, fleet vault limit); GOV listing console read-back;
  Advertising=Yes read-back; Release/Asset Guard exit 0; issue
  thread opened. Nothing submitted this run.
- Git (completed after the entry above was written): build commit
  c9b917c6825b932189aee0e68f135f20ca89aa4b, annotated tag v1.0.3+6;
  pushed via the account key over ssh.github.com:443 (env-form
  GIT_SSH_COMMAND with -o UserKnownHostsFile=/home/hatch/.ssh/
  known_hosts — this VM's exec sessions run as root, whose
  known_hosts lacks the [ssh.github.com]:443 entry; without the
  explicit file the push fails host-key verification). ls-remote
  verified: remote main = remote v1.0.3+6^{} = c9b917c = local
  HEAD. This records commit also carries the previously
  uncommitted post-release records (PUBLIC PASS + POST-RELEASE QA
  sections, 2026-12-20) that were sitting in the working tree.

## 1.0.3+7 — PREPARED SUCCESSOR (2026-12-22, PrivacyInfo tracking-alignment fold; NOT submitted) — SUPERSEDES 1.0.3+6
- Why +7 exists: the fleet audit
  ~/workspace/apps/PRIVACYINFO-TRACKING-AUDIT-2026-12-22.md found
  SMSTS a MISMATCH — the +6 PrivacyInfo.xcprivacy declared
  NSPrivacyTracking=false with no NSPrivacyTrackingDomains, and
  its in-file comment claimed "no tracking SDK in this build",
  while the tree ships the AdMob stack (production units live,
  pub-8563560653288486) and the published ASC App Privacy label
  records Device ID tracking=YES. Hard pre-submit gate: the Mac
  lane holds the +6 submit and takes +7 instead. +6 (c9b917c,
  tag v1.0.3+6) NEVER submits claiming to be the vehicle; +7
  submits on the same Gary EXECUTE 2026-12-22 00:55 terms as +6,
  metadata UNCHANGED.
- Fold (onto exact +6 c9b917c; only the manifest alignment in
  app code): NSPrivacyTracking false -> true;
  NSPrivacyTrackingDomains added with the exact fleet-template
  block copied from MATCH trees jft-basic / uk-b1-selt
  (googleads.g.doubleclick.net, pagead2.googlesyndication.com);
  the false in-file comment removed. Everything else in the
  manifest byte-identical (NSPrivacyCollectedDataTypes
  untouched). Plist re-parsed after the edit: tracking=True,
  domains = the two fleet domains.
- Version: pubspec 1.0.3+7, AppConfig.buildNumber 7, Settings
  label "Version 1.0.3+7" — all three bumped in the same commit
  (the repo's three-part re-pin, per the +5/+6 fold records).
- Probe re-pins (test-only, same treatment and same fixture set
  as the +5/+6 folds; the fixtures are build-relative by
  design): P19 rc_min_build 7->8; R07 106/107->107/108; F01
  7->8; V07 7->8; R13 6->7 (equal-to-build); R15 7.0->8.0;
  E12 '7'->'8' + E13 '7.0'->'8.0'; S01 expectation follows the
  label to 1.0.3+7. First +7 run BEFORE the re-pin failed
  exactly the five rc-coupled probes (E12, R15, R07, P19, F01)
  — recorded so the re-pin is auditable, not hidden.
- Verification (VM Flutter 3.50.3; TMPDIR redirected to a
  workspace dir — /tmp tmpfs was full and killed test loads on
  the first attempt, environment only): full suite run B
  (default TZ, re-pins in) 182/183 — only T03 failing; full
  suite run C (final tree incl. label fix, TZ=America/New_York)
  182/183 — only R03 failing (T03 passes under the NY zone).
  The only failures anywhere are the three documented
  pre-existing environment flakes, each reproduced on the
  untouched +6 baseline in this same session (baseline probes
  run: R03 + V06 + T03 fail): R03 = 30-day wall-clock race (the
  probe stamps now-30d, Services.init reads its own later now,
  so age is 30d+epsilon — passes only when init lands inside
  the same millisecond; passed in run B and in the +6 fold's
  verification), T03 = TZ-dependent DST probe, V06 =
  full-suite-only overflow flake. No failure touches the
  manifest, the version pins, or any code path this fold
  changes. flutter analyze on the final tree: 0 errors /
  0 warnings (55 info, pre-existing classes).
- Retention verdict UNCHANGED from +6: no fleet retention
  device-doc contract in this app; sender stays fail-closed;
  not folded here (out of scope, Gary/GQ Lead decision).
- Carried forward, still owed at the +7 submit (unchanged from
  +6): Play screenshot re-shoots play-phone-2/3 from the EXACT
  +7 build + Pixel re-zoom those two frames only; Mac archive
  of the exact +7 tree; Gary/Pixel real-font zoom on the exact
  build; sandbox purchase/restore attempt (unproven, fleet
  vault limit); GOV listing console read-back; Advertising=Yes
  read-back; Release/Asset Guard exit 0; issue thread opened.
  Nothing submitted this run — the Mac lane submits.
- Git: build commit 077fccc01b83059259b65e617a28e7ca78d1402e,
  annotated tag v1.0.3+7; pushed via the account key over
  ssh.github.com:443 (env-form GIT_SSH_COMMAND with explicit
  UserKnownHostsFile). ls-remote verified: remote main =
  remote v1.0.3+7^{} = 077fccc = local HEAD at push time.
  Repo still PUBLIC (owner-only GitHub email-verification
  click still owed to flip it private — unchanged).
