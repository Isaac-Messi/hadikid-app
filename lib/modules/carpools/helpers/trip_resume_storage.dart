import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class TripResumeStorage {
  static const _key = 'active_trip_resume';

  static Future<void> save({
    required String carpoolId,
    required String target,
    required Map<String, dynamic> payload,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'carpoolId': carpoolId,
        'target': target,
        'payload': payload,
      }),
    );
  }

  static Future<Map<String, dynamic>?> loadForCarpool(String carpoolId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return null;

    final data = jsonDecode(raw) as Map<String, dynamic>;
    if (data['carpoolId']?.toString() != carpoolId) return null;

    final payload = data['payload'];
    if (payload is! Map) return null;

    return {
      'target': data['target']?.toString() ?? '',
      'payload': Map<String, dynamic>.from(payload),
    };
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
