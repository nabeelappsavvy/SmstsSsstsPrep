/// Central config. Prod AdMob + RevenueCat IDs wired 2026-12-18
/// (pub-8563560653288486; RC shared AppSavvy project). Firebase configs
/// (appsavvy-fleet-4) landed in-tree the same day; usingTestAdIds=false
/// is the submit state.
class AppConfig {
  static const bundleId = 'com.rs.smsts';
  static const buildNumber = 3;
  static const usingTestAdIds = false; // prod units live 2026-12-18 (pub-8563560653288486)
  static const admobAppIdAndroid = 'ca-app-pub-8563560653288486~5365994709';
  static const admobAppIdIos = 'ca-app-pub-8563560653288486~4870015739';
  static const bannerUnitAndroid = 'ca-app-pub-8563560653288486/9739199034';
  static const bannerUnitIos = 'ca-app-pub-8563560653288486/6814807743';
  static const interstitialUnitAndroid = 'ca-app-pub-8563560653288486/3022581590';
  static const interstitialUnitIos = 'ca-app-pub-8563560653288486/2963192646';
  static const interstitialCapSeconds = 180; // hard cap 1 per 3 min
  static const revenueCatKeyIos = 'appl_AWBXzIirYNRDzYUUfAcHxLPOtiC'; // RC public key, hash 3f039b8191ca
  static const revenueCatKeyAndroid = 'goog_oZTPecUxnUaSpYTxnDqBNRdLpeh'; // RC public key, hash cabf0ff9f79f
  static const entitlement = 'premium';
  static const offeringId = 'smsts premium';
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
