import 'dart:io';

/// Subscription product and RevenueCat constants.
abstract final class SubscriptionConfig {
  static const packageDetailUrl = 'https://hadikid.com/destek.html#collapseEight';

  /// Use RevenueCat Test Store until client connects Google Play / App Store.
  static const useTestStore = true;

  static const revenueCatTestApiKey = 'test_bbEYnDsvEJgzzaqlzCiJsqKDKOE';
  static const revenueCatAndroidApiKey = '';
  static const revenueCatIosApiKey = '';

  // RevenueCat Test Store products.
  static const testMonthlyProductId = 'monthly';
  static const testYearlyProductId = 'yearly';
  static const testLifetimeProductId = 'lifetime';
  static const testPremiumEntitlementId = 'HadiKid Premium';

  // Production store product identifiers.
  static const noAdsMonthlyProductId = 'hadikid_no_ads_monthly';
  static const noAdsYearlyProductId = 'hadikid_no_ads_yearly';
  static const premiumMonthlyProductId = 'hadikid_premium_monthly';
  static const premiumYearlyProductId = 'hadikid_premium_yearly';

  static const noAdsEntitlementId = 'no_ads';
  static const premiumEntitlementId = 'premium';
  static const defaultOfferingId = 'default';

  static String get revenueCatApiKey {
    if (useTestStore) return revenueCatTestApiKey;

    if (Platform.isIOS) {
      return revenueCatIosApiKey.isNotEmpty
          ? revenueCatIosApiKey
          : revenueCatTestApiKey;
    }

    return revenueCatAndroidApiKey.isNotEmpty
        ? revenueCatAndroidApiKey
        : revenueCatTestApiKey;
  }

  static String productIdFor({
    required SubscriptionPlanType plan,
    required SubscriptionBillingPeriod period,
  }) {
    if (useTestStore) {
      return period == SubscriptionBillingPeriod.yearly
          ? testYearlyProductId
          : testMonthlyProductId;
    }

    switch (plan) {
      case SubscriptionPlanType.noAds:
        return period == SubscriptionBillingPeriod.yearly
            ? noAdsYearlyProductId
            : noAdsMonthlyProductId;
      case SubscriptionPlanType.premium:
        return period == SubscriptionBillingPeriod.yearly
            ? premiumYearlyProductId
            : premiumMonthlyProductId;
    }
  }
}

enum SubscriptionPlanType {
  noAds,
  premium,
}

enum SubscriptionBillingPeriod {
  monthly,
  yearly,
}

enum SubscriptionPurchaseResult {
  success,
  cancelled,
  unavailable,
  failed,
}
