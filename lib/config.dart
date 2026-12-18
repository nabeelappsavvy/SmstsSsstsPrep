/// Central config. PROD IDs OWED — placeholders are guarded; submitted
/// build must have real AdMob/RC/Firebase IDs and usingTestAdIds=false.
class AppConfig {
  static const bundleId = 'com.rs.smsts';
  static const buildNumber = 3;
  static const usingTestAdIds = true; // TODO console: false with prod units
  static const admobAppIdAndroid = 'ca-app-pub-3940256099942544~3347511713'; // TEST
  static const admobAppIdIos = 'ca-app-pub-3940256099942544~1458002511'; // TEST
  static const bannerUnitAndroid = 'ca-app-pub-3940256099942544/6300978111'; // TEST
  static const bannerUnitIos = 'ca-app-pub-3940256099942544/2934735716'; // TEST
  static const interstitialUnitAndroid = 'ca-app-pub-3940256099942544/1033173712'; // TEST
  static const interstitialUnitIos = 'ca-app-pub-3940256099942544/4411468910'; // TEST
  static const interstitialCapSeconds = 180; // hard cap 1 per 3 min
  static const revenueCatKeyIos = 'appl_AWBXzIirYNRDzYUUfAcHxLPOtiC'; // owed
  static const revenueCatKeyAndroid = 'goog_oZTPecUxnUaSpYTxnDqBNRdLpeh'; // owed
  static const entitlement = 'premium';
  static const monthlyProduct = 'premium_monthly_smsts'; // £7.99/mo
  static const lifetimeProduct = 'premium_lifetime_smsts'; // £19.99
  static const termsUrl = 'https://www.appsavvy.ca/terms.html'; // fleet standard, live-verified 2026-12-18 (see ~/workspace/apps/APPSAVVY-LEGAL-URLS.md)
  static const privacyUrl = 'https://www.appsavvy.ca/privacy.html'; // fleet standard, live-verified 2026-12-18
  static const eulaUrl =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const disclaimer =
      'Independent study aid. Not affiliated with or endorsed by CITB. '
      'Questions are original, based on public syllabus topics.';
  // GOV-SOURCE-LINK gate (2026-12-17): canonical official source, identical
  // to the store-listing block in LISTING.md; surfaced tappable in-app
  // (Settings -> Official source) per gate in-app requirement.
  static const officialSourceUrl = 'https://www.citb.co.uk/';
  static const officialSourceLabel =
      'CITB — Site Safety Plus (SMSTS/SSSTS): https://www.citb.co.uk/';
}
