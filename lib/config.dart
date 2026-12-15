/// Central config. PROD IDs OWED — placeholders are guarded; submitted
/// build must have real AdMob/RC/Firebase IDs and usingTestAdIds=false.
class AppConfig {
  static const bundleId = 'com.rs.smsts';
  static const buildNumber = 2;
  static const usingTestAdIds = true; // TODO console: false with prod units
  static const admobAppIdAndroid = 'ca-app-pub-3940256099942544~3347511713'; // TEST
  static const admobAppIdIos = 'ca-app-pub-3940256099942544~1458002511'; // TEST
  static const bannerUnitAndroid = 'ca-app-pub-3940256099942544/6300978111'; // TEST
  static const bannerUnitIos = 'ca-app-pub-3940256099942544/2934735716'; // TEST
  static const interstitialUnitAndroid = 'ca-app-pub-3940256099942544/1033173712'; // TEST
  static const interstitialUnitIos = 'ca-app-pub-3940256099942544/4411468910'; // TEST
  static const interstitialCapSeconds = 180; // hard cap 1 per 3 min
  static const revenueCatKeyIos = 'REPLACE_RC_IOS_KEY'; // owed
  static const revenueCatKeyAndroid = 'REPLACE_RC_ANDROID_KEY'; // owed
  static const entitlement = 'premium';
  static const monthlyProduct = 'premium_monthly_smsts'; // £7.99/mo
  static const lifetimeProduct = 'premium_lifetime_smsts'; // £19.99
  static const termsUrl = 'https://appsavvy.ca/terms'; // verify live at console step
  static const privacyUrl = 'https://appsavvy.ca/privacy'; // verify live
  static const eulaUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const disclaimer =
      'Independent study aid. Not affiliated with or endorsed by CITB. '
      'Questions are original, based on public syllabus topics.';
}
