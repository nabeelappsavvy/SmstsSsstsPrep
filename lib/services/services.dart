import 'dart:async';
import 'dart:io' show Platform;
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../config.dart';

/// Production service wiring (console step, 2026-12-18). Every SDK call
/// is individually guarded so the app still runs unconfigured (tests,
/// missing platform channels, store outages):
/// - Firebase core/analytics/Crashlytics from the fleet-4 configs in-tree.
/// - Remote Config `min_build_number` fetched into the local
///   `rc_min_build` pref; force-update validation/clamping unchanged.
/// - RevenueCat entitlement `premium` (offering `smsts premium`): a payer
///   is trusted 30 days offline from the cache; a definitive store answer
///   overwrites the cache; an outage/unknown answer never walls a payer
///   and never demotes a fresh cached payer.
/// - AdMob: ATT (iOS) -> UMP consent -> MobileAds, adaptive banner for
///   definitively-known free users only, interstitial preloaded with the
///   1-per-180s cap; premium = zero ads, never even loaded.
/// - Retention: local notification 19:00 device-local, opt-in and
///   fail-closed (only a definitively-known non-premium user is ever
///   scheduled; premium/unknown cancels).
class Services {
  static bool premiumKnown = false;
  static bool isPremium = false;
  static bool forceUpdateRequired = false;
  static DateTime? _lastInterstitial;

  /// Bump on every entitlement answer so widgets (banner slot, paywall)
  /// can react without polling.
  static final ValueNotifier<int> entitlementVersion = ValueNotifier(0);

  /// Store-localised prices from RevenueCat offerings, when loaded.
  static String? monthlyPrice;
  static String? lifetimePrice;

  /// True only after RevenueCat configure + a customer-info answer
  /// succeeded this session. The paywall uses it to stay honest —
  /// "not available" — instead of spinning forever when the store
  /// stack never came up (unconfigured build, outage, test rig).
  static bool storeAvailable = false;

  static bool _cacheStale = false;
  static bool _adsReady = false;
  static InterstitialAd? _interstitial;
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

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

  /// Safe bool read (QA 2026-12-20): a type-drifted pref (string
  /// 'true'/' true ', int 1) must never throw the raw getBool cast on
  /// a screen that merely reads it. Entitlement reads stay strict-bool
  /// fail-closed in init(); this helper is for non-entitlement flags.
  static bool safeBool(SharedPreferences p, String key,
      {bool fallback = false}) {
    try {
      final v = p.get(key);
      if (v is bool) return v;
      if (v is String) {
        final s = v.trim().toLowerCase();
        if (s == 'true') return true;
        if (s == 'false') return false;
      }
      if (v is num) return v != 0;
      return fallback;
    } catch (_) {
      return fallback;
    }
  }

  static void _applyForceUpdate(SharedPreferences p) {
    // Remote Config min_build_number (L8): validate/clamp. Only a sane
    // near-future build may force-update; an absurd typo value (e.g.
    // 999999) is ignored so it can never wall the fleet.
    final minBuild = safeInt(p, 'rc_min_build');
    forceUpdateRequired = minBuild > AppConfig.buildNumber &&
        minBuild <= AppConfig.buildNumber + 100;
  }

  static Future<void> init() async {
    SharedPreferences p;
    try {
      p = await SharedPreferences.getInstance();
    } catch (_) {
      return; // guarded: app runs unconfigured
    }
    // Entitlement cache (L3): a payer is trusted for 30 days offline;
    // an expired/absent cache is UNKNOWN, never a hard wall by itself.
    // The RevenueCat writer below overwrites this cache on every
    // definitive store answer; the reader contract stays.
    try {
      final cachedAt = safeInt(p, 'premium_cached_at');
      final ageMs = DateTime.now().millisecondsSinceEpoch - cachedAt;
      final fresh = cachedAt > 0 &&
          ageMs >= 0 &&
          ageMs <= const Duration(days: 30).inMilliseconds;
      _cacheStale = !fresh;
      if (fresh && p.get('premium_cached') is bool) {
        isPremium = p.getBool('premium_cached') ?? false;
        premiumKnown = true;
      } else {
        // Unknown: do not demote a premium we already know this session,
        // and do not claim free (ads/retention stay fail-closed).
        if (!premiumKnown) isPremium = false;
      }
      _applyForceUpdate(p);
    } catch (_) {/* guarded */}

    // SDK startup runs in a guarded zone: several plugins (notably
    // google_mobile_ads) launch internal futures whose platform errors
    // are not delivered to the caller's try/catch. In production those
    // channels exist; anywhere else the zone keeps a missing plugin
    // from becoming an unhandled async error that kills the boot (or
    // a test that merely called init()).
    runZonedGuarded(() {
      unawaited(_initFirebase(p));
      unawaited(_initPurchases());
      unawaited(_initAds());
      unawaited(_initNotifications(p));
    }, (_, __) {/* plugin-internal errors stay non-fatal by design */});
  }

  static Future<void> _initFirebase(SharedPreferences p) async {
    try {
      await Firebase.initializeApp();
    } catch (_) {
      return;
    }
    try {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (e, s) {
        FirebaseCrashlytics.instance.recordError(e, s, fatal: true);
        return true;
      };
    } catch (_) {}
    try {
      await FirebaseAnalytics.instance.logAppOpen();
    } catch (_) {}
    // Remote Config: fetch min_build_number into the local pref the
    // validated reader above consumes, then re-apply the clamp.
    try {
      final rc = FirebaseRemoteConfig.instance;
      await rc.setConfigSettings(RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: const Duration(hours: 1)));
      await rc.setDefaults(const {'min_build_number': 0});
      await rc.fetchAndActivate();
      final minBuild = rc.getInt('min_build_number');
      await p.setInt('rc_min_build', minBuild);
      _applyForceUpdate(p);
    } catch (_) {}
  }

  static Future<void> _applyCustomerInfo(CustomerInfo info) async {
    try {
      final p = await SharedPreferences.getInstance();
      final active =
          info.entitlements.active.containsKey(AppConfig.entitlement);
      if (active) {
        isPremium = true;
        premiumKnown = true;
        _cacheStale = false;
        await p.setBool('premium_cached', true);
        await p.setInt(
            'premium_cached_at', DateTime.now().millisecondsSinceEpoch);
      } else if (!isPremium) {
        // Definitive free answer for a user we did not believe premium.
        premiumKnown = true;
        await p.setBool('premium_cached', false);
      } else if (_cacheStale) {
        // Definitive answer + stale cache: the entitlement really ended.
        isPremium = false;
        premiumKnown = true;
        await p.setBool('premium_cached', false);
      }
      // Fresh cached payer + empty answer (wrong account / store lag):
      // keep premium, never demote.
      entitlementVersion.value++;
    } catch (_) {}
  }

  static Future<void> _initPurchases() async {
    try {
      final key = (!kIsWeb && Platform.isIOS)
          ? AppConfig.revenueCatKeyIos
          : AppConfig.revenueCatKeyAndroid;
      await Purchases.configure(PurchasesConfiguration(key));
      Purchases.addCustomerInfoUpdateListener((info) {
        unawaited(_applyCustomerInfo(info));
      });
      final info = await Purchases.getCustomerInfo();
      storeAvailable = true;
      await _applyCustomerInfo(info);
      await loadOfferings();
    } catch (_) {}
  }

  /// Fill the paywall's store-localised prices from the configured
  /// offering (`smsts premium`, falling back to the current offering).
  static Future<void> loadOfferings() async {
    try {
      final offerings = await Purchases.getOfferings();
      final offering =
          offerings.all[AppConfig.offeringId] ?? offerings.current;
      if (offering == null) return;
      for (final pkg in offering.availablePackages) {
        final id = pkg.storeProduct.identifier;
        if (id == AppConfig.monthlyProduct) {
          monthlyPrice = pkg.storeProduct.priceString;
        }
        if (id == AppConfig.lifetimeProduct) {
          lifetimePrice = pkg.storeProduct.priceString;
        }
      }
    } catch (_) {}
  }

  static Future<Package?> _packageFor(String productId) async {
    final offerings = await Purchases.getOfferings();
    final offering =
        offerings.all[AppConfig.offeringId] ?? offerings.current;
    if (offering == null) return null;
    for (final pkg in offering.availablePackages) {
      if (pkg.storeProduct.identifier == productId) return pkg;
    }
    return null;
  }

  static Future<bool> purchaseMonthly() async {
    try {
      final pkg = await _packageFor(AppConfig.monthlyProduct);
      if (pkg == null) return isPremium;
      final result = await Purchases.purchasePackage(pkg);
      await _applyCustomerInfo(result.customerInfo);
    } catch (_) {}
    return isPremium;
  }

  static Future<bool> purchaseLifetime() async {
    try {
      final pkg = await _packageFor(AppConfig.lifetimeProduct);
      if (pkg == null) return isPremium;
      final result = await Purchases.purchasePackage(pkg);
      await _applyCustomerInfo(result.customerInfo);
    } catch (_) {}
    return isPremium;
  }

  static Future<bool> restorePurchases() async {
    try {
      final info = await Purchases.restorePurchases();
      await _applyCustomerInfo(info);
    } catch (_) {}
    return isPremium;
  }

  static Future<void> _initAds() async {
    if (premiumKnown && isPremium) return; // premium: zero ads, no SDK work
    try {
      if (!kIsWeb && Platform.isIOS) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (_) {}
    // Callback-driven on purpose: awaiting the UMP round-trip would
    // park a long-lived timer inside init(), and the plugin delivers
    // channel errors on internal futures rather than to the caller
    // (the guarded zone in init() absorbs those).
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
          ConsentRequestParameters(), () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        } catch (_) {}
        await _startAdsIfAllowed();
      }, (_) {
        unawaited(_startAdsIfAllowed());
      });
    } catch (_) {}
  }

  static Future<void> _startAdsIfAllowed() async {
    if (premiumKnown && isPremium) return;
    try {
      if (!await ConsentInformation.instance.canRequestAds()) return;
    } catch (_) {
      return;
    }
    if (premiumKnown && isPremium) return;
    try {
      await MobileAds.instance.initialize();
      _adsReady = true;
      _preloadInterstitial();
    } catch (_) {}
  }

  static void _preloadInterstitial() {
    if (!_adsReady || (premiumKnown && isPremium)) return;
    if (_interstitial != null) return;
    try {
      InterstitialAd.load(
        adUnitId: (!kIsWeb && Platform.isIOS)
            ? AppConfig.interstitialUnitIos
            : AppConfig.interstitialUnitAndroid,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) => _interstitial = ad,
          onAdFailedToLoad: (_) {
            _interstitial = null;
            Future.delayed(const Duration(seconds: 30), _preloadInterstitial);
          },
        ),
      );
    } catch (_) {}
  }

  /// Pin tz.local to the device zone, sampled from the OS itself
  /// (QA 2026-12-19): the previous single fixed-offset location was
  /// DST-blind — after a spring/autumn clock change the daily 19:00
  /// reminder fired an hour early/late until the next cold start.
  /// Daily noon samples of DateTime.timeZoneOffset over -400d..+800d
  /// reproduce the device's real transitions (incl. DST) without an
  /// IANA-zone plugin; the offset is exact for every sampled day
  /// except, at worst, the small hours of a transition day itself.
  static void _pinLocalZone() {
    try {
      tzdata.initializeTimeZones();
      final now = DateTime.now();
      final zones = <tz.TimeZone>[];
      final transitions = <int>[tz.minTime];
      final zoneIdx = <int>[0];
      DateTime noon(int dayOffset) =>
          DateTime(now.year, now.month, now.day + dayOffset, 12);
      var prev = noon(-400).timeZoneOffset;
      zones.add(tz.TimeZone(prev.inMilliseconds,
          isDst: false, abbreviation: 'LOCAL'));
      for (var d = -399; d <= 800; d++) {
        final day = noon(d);
        final off = day.timeZoneOffset;
        if (off != prev) {
          transitions.add(DateTime.utc(day.year, day.month, day.day)
              .millisecondsSinceEpoch);
          zones.add(tz.TimeZone(off.inMilliseconds,
              isDst: false, abbreviation: 'LOCAL'));
          zoneIdx.add(zones.length - 1);
          prev = off;
        }
      }
      tz.setLocalLocation(
          tz.Location('device-local', transitions, zoneIdx, zones));
    } catch (_) {}
  }

  static Future<void> _initNotifications(SharedPreferences p) async {
    try {
      _pinLocalZone();
      await _notifications.initialize(const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false),
      ));
    } catch (_) {}
    try {
      final optedIn = safeBool(p, 'reminder_opt_in');
      await scheduleRetentionIfEligible(optedIn);
    } catch (_) {}
  }

  /// Foreground refresh (L6): background redemption/unlock applies without
  /// a cold relaunch via the RevenueCat customer-info listener + refresh.
  static Future<void> refreshOnForeground() async {
    await init();
    try {
      final info = await Purchases.getCustomerInfo();
      await _applyCustomerInfo(info);
    } catch (_) {}
  }

  static bool get shouldShowAds => premiumKnown && !isPremium;

  static bool tryShowInterstitial() {
    if (!shouldShowAds) return false;
    final now = DateTime.now();
    if (_lastInterstitial != null &&
        now.difference(_lastInterstitial!).inSeconds <
            AppConfig.interstitialCapSeconds) {
      return false;
    }
    final ad = _interstitial;
    if (ad != null) {
      _interstitial = null;
      _lastInterstitial = now;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          _preloadInterstitial();
        },
        onAdFailedToShowFullScreenContent: (a, _) {
          _lastInterstitial = null; // failed show must not burn the cap
          a.dispose();
          _preloadInterstitial();
        },
      );
      try {
        ad.show();
      } catch (_) {
        _lastInterstitial = null;
        return false;
      }
      return true;
    }
    if (_adsReady) {
      // SDK live but nothing loaded yet: preload, do not fake a show.
      _preloadInterstitial();
      return false;
    }
    // SDK unavailable (unconfigured/test environment): preserve the
    // legacy slot contract — the caller consumed the interstitial slot.
    _lastInterstitial = now;
    return true;
  }

  /// Retention reminder, fail-closed: schedules the daily 19:00 local
  /// notification only for an opted-in, definitively-known non-premium
  /// user. Premium, unknown, or opt-out cancels anything pending.
  static Future<void> scheduleRetentionIfEligible(bool optedIn) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('reminder_opt_in', optedIn);
    } catch (_) {}
    try {
      if (!optedIn || !premiumKnown || isPremium) {
        await _notifications.cancelAll();
        return;
      }
      try {
        final android = _notifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (android != null) {
          await android.requestNotificationsPermission();
        }
        final ios = _notifications.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        if (ios != null) {
          await ios.requestPermissions(
              alert: true, badge: true, sound: true);
        }
      } catch (_) {}
      _pinLocalZone(); // re-pin at schedule time, never a stale zone
      final now = DateTime.now();
      var target = DateTime(now.year, now.month, now.day, 19);
      if (target.isBefore(now)) target = target.add(const Duration(days: 1));
      final when =
          tz.TZDateTime.now(tz.local).add(target.difference(now));
      await _notifications.zonedSchedule(
        1,
        'Keep your SMSTS + SSSTS streak going',
        'A short practice set keeps your site-safety prep on track.',
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails('retention', 'Study reminders'),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // daily 19:00
      );
    } catch (_) {}
  }
}
