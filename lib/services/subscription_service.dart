import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../l10n/app_localizations.dart';
import '../modules/profile/helpers/subscription_config.dart';
import 'revenue_cat_service.dart';

enum SubscriptionPlan {
  free,
  noAds,
  premium,
}

abstract final class SubscriptionService {
  static Future<SubscriptionPlan> getCurrentPlan() async {
    final info = await RevenueCatService.customerInfo();
    if (info == null) return SubscriptionPlan.free;

    return _planFromCustomerInfo(info);
  }

  static SubscriptionPlan _planFromCustomerInfo(CustomerInfo info) {
    if (SubscriptionConfig.useTestStore) {
      final testEntitlement =
          info.entitlements.active[SubscriptionConfig.testPremiumEntitlementId];
      if (testEntitlement?.isActive == true) {
        return SubscriptionPlan.premium;
      }
      return SubscriptionPlan.free;
    }

    final premium =
        info.entitlements.active[SubscriptionConfig.premiumEntitlementId];
    if (premium?.isActive == true) {
      return SubscriptionPlan.premium;
    }

    final noAds =
        info.entitlements.active[SubscriptionConfig.noAdsEntitlementId];
    if (noAds?.isActive == true) {
      return SubscriptionPlan.noAds;
    }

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
    return SubscriptionConfig.productIdFor(plan: plan, period: period);
  }

  static Future<SubscriptionPurchaseResult> purchase({
    required SubscriptionPlanType plan,
    required SubscriptionBillingPeriod period,
  }) async {
    if (!RevenueCatService.isConfigured) {
      return SubscriptionPurchaseResult.unavailable;
    }

    final productId = productIdFor(plan: plan, period: period);
    final offerings = await RevenueCatService.offerings();
    if (offerings == null) {
      return SubscriptionPurchaseResult.unavailable;
    }

    final package = RevenueCatService.packageForProduct(offerings, productId);
    if (package == null) {
      return SubscriptionPurchaseResult.unavailable;
    }

    try {
      final info = await RevenueCatService.purchasePackage(package);
      if (info == null) return SubscriptionPurchaseResult.failed;

      final activePlan = _planFromCustomerInfo(info);
      return activePlan == SubscriptionPlan.free
          ? SubscriptionPurchaseResult.failed
          : SubscriptionPurchaseResult.success;
    } on PlatformException catch (error) {
      final errorCode = PurchasesErrorHelper.getErrorCode(error);
      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        return SubscriptionPurchaseResult.cancelled;
      }
      return SubscriptionPurchaseResult.failed;
    } catch (_) {
      return SubscriptionPurchaseResult.failed;
    }
  }

  static Future<SubscriptionPurchaseResult> restorePurchases() async {
    if (!RevenueCatService.isConfigured) {
      return SubscriptionPurchaseResult.unavailable;
    }

    try {
      final info = await RevenueCatService.restorePurchases();
      if (info == null) return SubscriptionPurchaseResult.failed;

      return _planFromCustomerInfo(info) == SubscriptionPlan.free
          ? SubscriptionPurchaseResult.failed
          : SubscriptionPurchaseResult.success;
    } catch (_) {
      return SubscriptionPurchaseResult.failed;
    }
  }
}
