/// Subscription product and URL constants.
/// Update these when RevenueCat / store products are finalized.
abstract final class SubscriptionConfig {
  static const packageDetailUrl = 'https://hadikid.com/destek.html';

  // RevenueCat product identifiers (placeholder until client confirms).
  static const noAdsMonthlyProductId = 'hadikid_no_ads_monthly';
  static const noAdsYearlyProductId = 'hadikid_no_ads_yearly';
  static const premiumMonthlyProductId = 'hadikid_premium_monthly';
  static const premiumYearlyProductId = 'hadikid_premium_yearly';

  static const noAdsEntitlementId = 'no_ads';
  static const premiumEntitlementId = 'premium';
  static const defaultOfferingId = 'default';
}

enum SubscriptionPlanType {
  noAds,
  premium,
}

enum SubscriptionBillingPeriod {
  monthly,
  yearly,
}
