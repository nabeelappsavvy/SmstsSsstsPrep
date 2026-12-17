# CONSOLE RUNBOOK — SMSTS + SSSTS (com.rs.smsts, AppSavvy)

State 2026-12-17: 1.0.2+3 committed locally (0d69872, tag v1.0.2).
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
