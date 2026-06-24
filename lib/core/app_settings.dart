import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/notification_navigation_helper.dart';
import '../models/notification_model.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _pushKey = 'settings_push_notifications';
  static const _chatKey = 'settings_chat_notifications';
  static const _rideKey = 'settings_ride_reminders';
  static const _soundKey = 'settings_sound_vibration';
  static const _childPickupKey = 'settings_child_pickup_dropoff';
  static const _languageKey = 'settings_language_code';
  static const _mapTypeKey = 'settings_map_type';
  static const _gpsKey = 'settings_gps_accuracy';

  bool pushNotifications = true;
  bool chatNotifications = true;
  bool rideReminders = true;
  bool soundVibration = true;
  bool childPickupDropoff = true;
  String languageCode = 'en';
  String mapType = 'standard';
  String gpsAccuracy = 'high';

  bool _loaded = false;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    pushNotifications = prefs.getBool(_pushKey) ?? true;
    chatNotifications = prefs.getBool(_chatKey) ?? true;
    rideReminders = prefs.getBool(_rideKey) ?? true;
    soundVibration = prefs.getBool(_soundKey) ?? true;
    childPickupDropoff = prefs.getBool(_childPickupKey) ?? true;
    languageCode = prefs.getString(_languageKey) ?? 'en';
    mapType = prefs.getString(_mapTypeKey) ?? 'standard';
    gpsAccuracy = prefs.getString(_gpsKey) ?? 'high';

    _loaded = true;
    notifyListeners();
  }

  String get languageLabel =>
      languageCode == 'tr' ? 'Türkçe' : 'English (EN)';

  String get mapTypeLabel =>
      mapType == 'satellite' ? 'Satellite' : 'Standard';

  String get gpsAccuracyLabel => gpsAccuracy == 'low' ? 'Low' : 'High';

  Locale get locale => Locale(languageCode);

  MapType get googleMapType =>
      mapType == 'satellite' ? MapType.satellite : MapType.normal;

  LocationAccuracy get locationAccuracy =>
      gpsAccuracy == 'low' ? LocationAccuracy.low : LocationAccuracy.high;

  LocationSettings get locationSettings =>
      LocationSettings(accuracy: locationAccuracy);

  Future<void> setPushNotifications(bool value) async {
    pushNotifications = value;
    await _saveBool(_pushKey, value);
    notifyListeners();
  }

  Future<void> setChatNotifications(bool value) async {
    chatNotifications = value;
    await _saveBool(_chatKey, value);
    notifyListeners();
  }

  Future<void> setRideReminders(bool value) async {
    rideReminders = value;
    await _saveBool(_rideKey, value);
    notifyListeners();
  }

  Future<void> setSoundVibration(bool value) async {
    soundVibration = value;
    await _saveBool(_soundKey, value);
    notifyListeners();
  }

  Future<void> setChildPickupDropoff(bool value) async {
    childPickupDropoff = value;
    await _saveBool(_childPickupKey, value);
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    languageCode = languageCode == 'en' ? 'tr' : 'en';
    await _saveString(_languageKey, languageCode);
    notifyListeners();
  }

  Future<void> toggleMapType() async {
    mapType = mapType == 'standard' ? 'satellite' : 'standard';
    await _saveString(_mapTypeKey, mapType);
    notifyListeners();
  }

  Future<void> toggleGpsAccuracy() async {
    gpsAccuracy = gpsAccuracy == 'high' ? 'low' : 'high';
    await _saveString(_gpsKey, gpsAccuracy);
    notifyListeners();
  }

  bool shouldShowNotification(NotificationModel notification) {
    if (!pushNotifications) return false;

    if (!chatNotifications &&
        NotificationNavigationHelper.isChatNotification(
          type: notification.type,
          title: notification.title,
          message: notification.message,
          metadata: notification.metadata,
        )) {
      return false;
    }

    if (!rideReminders && isRideReminderNotification(notification)) {
      return false;
    }

    return true;
  }

  bool isRideReminderNotification(NotificationModel notification) {
    if (NotificationNavigationHelper.isTripCompleted(
      type: notification.type,
      title: notification.title,
      message: notification.message,
    )) {
      return true;
    }

    final text = NotificationNavigationHelper.combinedText(
      notification.title,
      notification.message,
    );

    return text.contains('ride') ||
        text.contains('reminder') ||
        text.contains('pickup') ||
        text.contains('drop-off') ||
        text.contains('dropoff') ||
        text.contains('trip start') ||
        text.contains('live tracking');
  }

  int filteredUnreadCount(List<NotificationModel> notifications) {
    if (!pushNotifications) return 0;

    return notifications
        .where((n) => !n.isRead && shouldShowNotification(n))
        .length;
  }

  void feedbackIfEnabled() {
    if (!soundVibration) return;
    HapticFeedback.lightImpact();
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}
