import 'dart:async';
import '../config.dart';

/// Guarded service placeholders. Each init is try/catch so the app runs
/// before console configs land. Wire real SDKs at console step (CONSOLE.md):
/// AdMob (UMP consent first, adaptive banner, interstitial cap 1/180s,
/// premium = zero ads not loaded), RevenueCat (entitlement premium, payer
/// trusted 30d offline, outage never walls payer), Firebase
/// analytics/Crashlytics/Remote Config force-update (min_build_number),
/// retention local notification 19:00 opt-in fail-closed (only when
/// non-premium definitively known; premium/unknown cancels).
class Services {
  static bool premiumKnown = false;
  static bool isPremium = false;
  static DateTime? _lastInterstitial;

  static Future<void> init() async {
    try {
      // TODO: UMP consent -> MobileAds.initialize(); Firebase.initializeApp();
      // Purchases.configure(...); check entitlement + 30d cache;
      // Remote Config min_build_number > AppConfig.buildNumber -> force update.
    } catch (_) {/* guarded: app runs unconfigured */}
  }

  static bool get shouldShowAds => premiumKnown && !isPremium;

  static bool tryShowInterstitial() {
    if (!shouldShowAds) return false;
    final now = DateTime.now();
    if (_lastInterstitial != null &&
        now.difference(_lastInterstitial!).inSeconds <
            AppConfig.interstitialCapSeconds) return false;
    _lastInterstitial = now;
    // TODO: show preloaded interstitial, then preload next.
    return true;
  }

  static Future<void> scheduleRetentionIfEligible(bool optedIn) async {
    try {
      if (!optedIn || !premiumKnown || isPremium) {
        // fail-closed: cancel / never schedule
        return;
      }
      // TODO: schedule daily 19:00 local notification.
    } catch (_) {}
  }
}
