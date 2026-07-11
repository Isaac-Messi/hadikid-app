import 'package:shared_preferences/shared_preferences.dart';

class AppStorage {
  static const _accessToken = 'access_token';
  static const _refreshToken = 'refresh_token';
  static const _userId = 'user_id';
  static const _userName = 'user_name';
  static const _hasChildren = 'has_children';
  static const _pendingCarpoolId = 'pending_carpool_id';
  static const _subscriptionPlan = 'subscription_plan';
  static const _pendingEmailVerified = 'pending_email_verified';

  static Future<void> saveLoginData({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String userName,
    required bool hasChildren,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessToken, accessToken);
    await prefs.setString(_refreshToken, refreshToken);
    await prefs.setString(_userId, userId);
    await prefs.setString(_userName, userName);
    await prefs.setBool(_hasChildren, hasChildren);
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_accessToken);
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userName);
  }

  static Future<void> saveUserName(String userName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userName, userName);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userId);
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshToken);
  }

  static Future<bool> getHasChildren() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_hasChildren) ?? false;
  }

  static Future<void> savePendingCarpoolId(String carpoolId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingCarpoolId, carpoolId);
  }

  static Future<String?> takePendingCarpoolId() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString(_pendingCarpoolId);
    if (id == null || id.isEmpty) return null;
    await prefs.remove(_pendingCarpoolId);
    return id;
  }

  static Future<void> saveSubscriptionPlan(String plan) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_subscriptionPlan, plan);
  }

  static Future<String?> getSubscriptionPlan() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_subscriptionPlan);
  }

  static Future<void> savePendingEmailVerified() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pendingEmailVerified, true);
  }

  static Future<bool> takePendingEmailVerified() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getBool(_pendingEmailVerified) ?? false;
    if (v) {
      await prefs.remove(_pendingEmailVerified);
    }
    return v;
  }

}