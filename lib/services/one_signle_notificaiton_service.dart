import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../core/app_credentials.dart';

class OneSignalHelper {
  static Future<void> initialize() async {
    OneSignal.Debug.setLogLevel(OSLogLevel.none);
    OneSignal.Debug.setAlertLevel(OSLogLevel.none);
    OneSignal.initialize(AppCredentials.onesignalAppId);
    OneSignal.LiveActivities.setupDefault();
    _addObservers();
  }

  static Future<String?> getPlayerId() async {
    try {
      return await OneSignal.User.getOnesignalId();
    } catch (_) {
      return null;
    }
  }

  static Future<String?> getSubscriptionId() async {
    try {
      return OneSignal.User.pushSubscription.id;
    } catch (_) {
      return null;
    }
  }

  /// OneSignal player ID sent to backend as [pushToken].
  static Future<String?> getPushToken({
    bool requestPermissionIfNeeded = true,
  }) async {
    try {
      if (requestPermissionIfNeeded &&
          OneSignal.User.pushSubscription.optedIn != true) {
        await OneSignal.Notifications.requestPermission(true);
      }

      for (var attempt = 0; attempt < 5; attempt++) {
        final playerId = OneSignal.User.pushSubscription.id;
        if (playerId != null && playerId.isNotEmpty) {
          return playerId;
        }
        if (attempt < 4) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  static void _addObservers() {
    OneSignal.Notifications.addClickListener((_) async {});

    OneSignal.Notifications.addForegroundWillDisplayListener((event) async {
      event.preventDefault();
      event.notification.display();
    });
  }

  static void sendTags(Map<String, String> tags) {
    OneSignal.User.addTags(tags);
  }

  static Future<void> getTags() async {
    await OneSignal.User.getTags();
  }

  static void setEmail(String email) {
    OneSignal.User.addEmail(email);
  }

  static void removeEmail(String email) {
    OneSignal.User.removeEmail(email);
  }

  static void setSMSNumber(String smsNumber) {
    OneSignal.User.addSms(smsNumber);
  }

  static void removeSMSNumber(String smsNumber) {
    OneSignal.User.removeSms(smsNumber);
  }

  static void setLocationShared(bool shared) {
    OneSignal.Location.setShared(shared);
  }

  static void setExternalUserId(String externalUserId) {
    OneSignal.login(externalUserId);
  }

  static void logout() {
    OneSignal.logout();
  }

  static void requestPushPermission() {
    OneSignal.Notifications.requestPermission(true);
  }

  static void provideConsent(bool consent) {
    OneSignal.consentGiven(consent);
  }

  static void optIn() {
    OneSignal.User.pushSubscription.optIn();
  }

  static void optOut() {
    OneSignal.User.pushSubscription.optOut();
  }

  static void startLiveActivity(
    String liveActivityId,
    Map<String, dynamic> data,
  ) {
    OneSignal.LiveActivities.startDefault(liveActivityId, {
      'title': 'Welcome!',
      'message': {'en': 'Hello World!'},
    }, data);
  }

  static void enterLiveActivity(String liveActivityId, String token) {
    OneSignal.LiveActivities.enterLiveActivity(liveActivityId, token);
  }

  static void exitLiveActivity(String liveActivityId) {
    OneSignal.LiveActivities.exitLiveActivity(liveActivityId);
  }
}
