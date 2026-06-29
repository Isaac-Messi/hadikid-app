import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../core/app_storage.dart';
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

  static Future<SubscriptionPlan> _planFromCustomerInfo(CustomerInfo info) async {
    if (SubscriptionConfig.useTestStore) {
      final testEntitlement =
          info.entitlements.active[SubscriptionConfig.testPremiumEntitlementId];
      if (testEntitlement?.isActive != true) {
        return SubscriptionPlan.free;
      }

      final stored = await AppStorage.getSubscriptionPlan();
      return switch (stored) {
        'no_ads' => SubscriptionPlan.noAds,
        'premium' => SubscriptionPlan.premium,
        _ => SubscriptionPlan.premium,
      };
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

  static Future<void> _persistPlan(SubscriptionPlanType planType) async {
    final key = planType == SubscriptionPlanType.noAds ? 'no_ads' : 'premium';
    await AppStorage.saveSubscriptionPlan(key);
  }

  static String currentPlanLabel(
    AppLocalizations l10n,
    SubscriptionPlan plan,
  ) {
    switch (plan) {
      case SubscriptionPlan.free:
        return l10n.currentlyUsingFree;
      case SubscriptionPlan.noAds:
        return l10n.currentlyUsingNoAds;
      case SubscriptionPlan.premium:
        return l10n.currentlyUsingPremium;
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

      if (SubscriptionConfig.useTestStore) {
        final testEntitlement = info
            .entitlements.active[SubscriptionConfig.testPremiumEntitlementId];
        if (testEntitlement?.isActive != true) {
          return SubscriptionPurchaseResult.failed;
        }
        await _persistPlan(plan);
        return SubscriptionPurchaseResult.success;
      }

      final activePlan = await _planFromCustomerInfo(info);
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

      if (SubscriptionConfig.useTestStore) {
        final testEntitlement = info
            .entitlements.active[SubscriptionConfig.testPremiumEntitlementId];
        if (testEntitlement?.isActive != true) {
          return SubscriptionPurchaseResult.failed;
        }

        final stored = await AppStorage.getSubscriptionPlan();
        if (stored == null) {
          await AppStorage.saveSubscriptionPlan('premium');
        }
        return SubscriptionPurchaseResult.success;
      }

      return (await _planFromCustomerInfo(info)) == SubscriptionPlan.free
          ? SubscriptionPurchaseResult.failed
          : SubscriptionPurchaseResult.success;
    } catch (_) {
      return SubscriptionPurchaseResult.failed;
    }
  }
}
