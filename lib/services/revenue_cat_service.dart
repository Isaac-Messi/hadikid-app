import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../core/app_storage.dart';
import '../modules/profile/helpers/subscription_config.dart';

abstract final class RevenueCatService {
  static bool _configured = false;

  static bool get isConfigured => _configured;

  static Future<void> initialize() async {
    if (_configured) return;

    final apiKey = SubscriptionConfig.revenueCatApiKey;
    if (apiKey.isEmpty) return;

    if (kDebugMode) {
      await Purchases.setLogLevel(LogLevel.debug);
    }

    final configuration = PurchasesConfiguration(apiKey);
    await Purchases.configure(configuration);

    final userId = await AppStorage.getUserId();
    if (userId != null && userId.isNotEmpty) {
      await Purchases.logIn(userId);
    }

    _configured = true;
  }

  static Future<void> identifyUser(String userId) async {
    if (!_configured || userId.isEmpty) return;

    try {
      await Purchases.logIn(userId);
    } catch (_) {}
  }

  static Future<void> logoutUser() async {
    if (!_configured) return;

    try {
      await Purchases.logOut();
    } catch (_) {}
  }

  static Future<CustomerInfo?> customerInfo() async {
    if (!_configured) return null;

    try {
      return await Purchases.getCustomerInfo();
    } catch (_) {
      return null;
    }
  }

  static Future<Offerings?> offerings() async {
    if (!_configured) return null;

    try {
      return await Purchases.getOfferings();
    } catch (_) {
      return null;
    }
  }

  static Package? packageForProduct(Offerings offerings, String productId) {
    final current = offerings.current;
    if (current != null) {
      for (final package in current.availablePackages) {
        if (package.storeProduct.identifier == productId) {
          return package;
        }
      }
    }

    for (final offering in offerings.all.values) {
      for (final package in offering.availablePackages) {
        if (package.storeProduct.identifier == productId) {
          return package;
        }
      }
    }

    return null;
  }

  static Future<CustomerInfo?> purchasePackage(Package package) async {
    try {
      return await Purchases.purchasePackage(package);
    } catch (_) {
      rethrow;
    }
  }

  static Future<CustomerInfo?> restorePurchases() async {
    if (!_configured) return null;
    return Purchases.restorePurchases();
  }
}
