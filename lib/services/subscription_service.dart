import '../l10n/app_localizations.dart';
import '../modules/profile/helpers/subscription_config.dart';

enum SubscriptionPlan {
  free,
  noAds,
  premium,
}

/// Placeholder until RevenueCat is integrated.
abstract final class SubscriptionService {
  static Future<SubscriptionPlan> getCurrentPlan() async {
    return SubscriptionPlan.free;
  }

  static String currentPlanLabel(
    AppLocalizations l10n,
    SubscriptionPlan plan,
  ) {
    switch (plan) {
      case SubscriptionPlan.free:
        return l10n.currentlyUsingFree;
      case SubscriptionPlan.noAds:
        return l10n.hadikidNoAds;
      case SubscriptionPlan.premium:
        return l10n.hadikidPremium;
    }
  }

  static String productIdFor({
    required SubscriptionPlanType plan,
    required SubscriptionBillingPeriod period,
  }) {
    switch (plan) {
      case SubscriptionPlanType.noAds:
        return period == SubscriptionBillingPeriod.yearly
            ? SubscriptionConfig.noAdsYearlyProductId
            : SubscriptionConfig.noAdsMonthlyProductId;
      case SubscriptionPlanType.premium:
        return period == SubscriptionBillingPeriod.yearly
            ? SubscriptionConfig.premiumYearlyProductId
            : SubscriptionConfig.premiumMonthlyProductId;
    }
  }

  static Future<bool> purchase({
    required SubscriptionPlanType plan,
    required SubscriptionBillingPeriod period,
  }) async {
    // RevenueCat purchase flow will be added here.
    return false;
  }
}
