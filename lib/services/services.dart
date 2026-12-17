import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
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
  static bool forceUpdateRequired = false;
  static DateTime? _lastInterstitial;

  /// Safe int read: type-drifted prefs never crash boot (QA 2026-12-16).
  static int safeInt(SharedPreferences p, String key, {int fallback = 0}) {
    try {
      final v = p.get(key);
      if (v is int) return v;
      if (v is double) return v.toInt();
      if (v is String) return int.tryParse(v) ?? fallback;
      return fallback;
    } catch (_) {
      return fallback;
    }
  }

  static Future<void> init() async {
    try {
      final p = await SharedPreferences.getInstance();
      // Entitlement cache (L3): a payer is trusted for 30 days offline;
      // an expired/absent cache is UNKNOWN, never a hard wall by itself.
      // RevenueCat wiring replaces the cache writer at console step; the
      // reader contract stays: definitive store answer overwrites cache.
      final cachedAt = safeInt(p, 'premium_cached_at');
      final ageMs = DateTime.now().millisecondsSinceEpoch - cachedAt;
      final fresh = cachedAt > 0 &&
          ageMs >= 0 &&
          ageMs <= const Duration(days: 30).inMilliseconds;
      if (fresh && p.get('premium_cached') is bool) {
        isPremium = p.getBool('premium_cached') ?? false;
        premiumKnown = true;
      } else {
        // Unknown: do not demote a premium we already know this session,
        // and do not claim free (ads/retention stay fail-closed).
        if (!premiumKnown) isPremium = false;
      }
      // Remote Config min_build_number (L8): validate/clamp. Only a sane
      // near-future build may force-update; an absurd typo value (e.g.
      // 999999) is ignored so it can never wall the fleet.
      final minBuild = safeInt(p, 'rc_min_build');
      forceUpdateRequired = minBuild > AppConfig.buildNumber &&
          minBuild <= AppConfig.buildNumber + 100;
      // TODO console: UMP -> MobileAds.initialize(); Firebase.initializeApp();
      // Purchases.configure(...) + entitlement listener writing the cache
      // above; Remote Config fetch writing rc_min_build.
    } catch (_) {/* guarded: app runs unconfigured */}
  }

  /// Foreground refresh (L6): background redemption/unlock applies without
  /// a cold relaunch. Console wiring adds the RC customer-info listener.
  static Future<void> refreshOnForeground() => init();

  static bool get shouldShowAds => premiumKnown && !isPremium;

  static bool tryShowInterstitial() {
    if (!shouldShowAds) return false;
    final now = DateTime.now();
    if (_lastInterstitial != null &&
        now.difference(_lastInterstitial!).inSeconds <
            AppConfig.interstitialCapSeconds) {
      return false;
    }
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
