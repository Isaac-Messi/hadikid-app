import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class PhoneLauncherHelper {
  static const _channel = MethodChannel('com.hadikid.app/phone');

  static String? cleanPhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    return cleaned.isEmpty ? null : cleaned;
  }

  static Future<bool> dial(String phone) async {
    final cleaned = cleanPhone(phone);
    if (cleaned == null) return false;

    if (Platform.isAndroid) {
      try {
        final launched = await _channel.invokeMethod<bool>(
          'dial',
          {'phone': cleaned},
        );
        if (launched == true) return true;
      } catch (_) {}
    }

    final uri = Uri(scheme: 'tel', path: cleaned);

    try {
      if (!await canLaunchUrl(uri)) return false;
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
