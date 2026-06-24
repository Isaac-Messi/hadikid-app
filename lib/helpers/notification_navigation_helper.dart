import 'package:carpooling/models/notification_model.dart';
import 'package:carpooling/modules/carpools/helpers/carpool_invite_helper.dart';

enum NotificationTapAction {
  none,
  messagesCarpoolInvites,
  messagesContactInvites,
  chatDetail,
  rating,
}

class NotificationNavigationHelper {
  NotificationNavigationHelper._();

  static String normalizeType(String rawType) {
    var type = rawType.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '_');

    const aliases = {
      'CONTACTACCEPTED': 'CONTACT_ACCEPTED',
      'CONTACT_REQUEST_ACCEPTED': 'CONTACT_ACCEPTED',
      'ACCEPTED_CONTACT_REQUEST': 'CONTACT_ACCEPTED',
      'REQUEST_ACCEPTED': 'CONTACT_ACCEPTED',
      'CARPOOL_INVITE': 'CARPOOL_REQUEST',
      'CARPOOL_INVITATION': 'CARPOOL_REQUEST',
      'MEMBER_INVITED': 'CARPOOL_REQUEST',
      'TRIP_COMPLETE': 'TRIP_COMPLETED',
      'NEW_MESSAGE': 'MESSAGE',
      'CHAT_MESSAGE': 'MESSAGE',
    };

    return aliases[type] ?? type;
  }

  static String combinedText(String title, String message) {
    return '${title.trim()} ${message.trim()}'.toLowerCase();
  }

  static bool isContactAccepted({
    required String type,
    required String title,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) {
    final normalized = normalizeType(type);
    if (normalized == 'CONTACT_ACCEPTED') return true;

    final statusValues = [
      metadata['status'],
      metadata['requestStatus'],
      metadata['contactRequestStatus'],
    ].map((e) => e?.toString().toUpperCase() ?? '');

    if (statusValues.any((s) => s == 'ACCEPTED')) return true;

    final text = combinedText(title, message);
    return text.contains('contact') &&
        (text.contains('accepted') || text.contains('accept'));
  }

  static bool isCarpoolInvitation({
    required String type,
    required String title,
    required String message,
  }) {
    final normalized = normalizeType(type);

    if (normalized == 'CARPOOL_UPDATED' ||
        normalized == 'DRIVER_UPDATED' ||
        normalized == 'TRIP_COMPLETED' ||
        normalized == 'CONTACT_REQUEST' ||
        normalized == 'CONTACT_ACCEPTED' ||
        normalized == 'MESSAGE') {
      return false;
    }

    if (CarpoolInviteHelper.isCarpoolInviteNotificationType(type)) {
      return true;
    }

    final text = combinedText(title, message);
    if (_isReadOnlyCarpoolActivityText(text)) return false;

    return _looksLikeIncomingCarpoolInvite(text);
  }

  static bool _isReadOnlyCarpoolActivityText(String text) {
    if (text.contains('invite members to get started')) return true;
    if (text.contains('carpool created')) return true;
    if (text.contains('member joined') || text.contains('member left')) {
      return true;
    }
    if (text.contains('new member joined')) return true;
    if (text.contains('driver assigned') ||
        text.contains('driver left') ||
        text.contains('now the driver') ||
        text.contains('driver has stepped') ||
        text.contains('new driver is needed') ||
        text.contains('driver has been assigned')) {
      return true;
    }
    if (text.contains('pickup trip') || text.contains('trip scheduled')) {
      return true;
    }
    if (text.contains('logged in') || text.contains('login notification')) {
      return true;
    }
    return false;
  }

  static bool _looksLikeIncomingCarpoolInvite(String text) {
    if (text.contains('cancel') ||
        text.contains('withdraw') ||
        text.contains('declined') ||
        text.contains('rejected') ||
        text.contains('revoked')) {
      return false;
    }

    if (text.contains('invited you')) {
      return text.contains('carpool') || text.contains('join');
    }

    return text.contains('carpool invitation') ||
        (text.contains('carpool') && text.contains('invitation'));
  }

  static bool isContactInvitation({
    required String type,
    required String title,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) {
    if (isContactAccepted(
      type: type,
      title: title,
      message: message,
      metadata: metadata,
    )) {
      return false;
    }

    final normalized = normalizeType(type);
    if (normalized == 'CONTACT_REQUEST') return true;

    final text = combinedText(title, message);
    return text.contains('contact') && text.contains('request');
  }

  static bool isTripCompleted({
    required String type,
    required String title,
    required String message,
  }) {
    final normalized = normalizeType(type);
    if (normalized == 'TRIP_COMPLETED') return true;

    final text = combinedText(title, message);
    return text.contains('trip') &&
        (text.contains('completed') || text.contains('complete'));
  }

  static bool isChatNotification({
    required String type,
    required String title,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) {
    final normalized = normalizeType(type);
    if (normalized == 'MESSAGE') return true;

    final conversationId = metadata['conversationId'] ??
        metadata['conversation_id'] ??
        metadata['chatId'];
    if (conversationId != null && conversationId.toString().isNotEmpty) {
      return true;
    }

    final text = combinedText(title, message);
    if (text.contains('contact') && text.contains('request')) return false;
    if (text.contains('carpool') &&
        (text.contains('invit') || text.contains('request'))) {
      return false;
    }

    return text.contains('message') ||
        text.contains('chat') ||
        text.contains('sent you');
  }

  static NotificationTapAction resolveTapAction(NotificationModel n) {
    if (isTripCompleted(
      type: n.type,
      title: n.title,
      message: n.message,
    )) {
      return NotificationTapAction.rating;
    }

    if (isCarpoolInvitation(
      type: n.type,
      title: n.title,
      message: n.message,
    )) {
      return NotificationTapAction.messagesCarpoolInvites;
    }

    if (isContactInvitation(
      type: n.type,
      title: n.title,
      message: n.message,
      metadata: n.metadata,
    )) {
      return NotificationTapAction.messagesContactInvites;
    }

    if (isChatNotification(
      type: n.type,
      title: n.title,
      message: n.message,
      metadata: n.metadata,
    )) {
      return NotificationTapAction.chatDetail;
    }

    return NotificationTapAction.none;
  }

  static String resolveStyleType({
    required String type,
    String title = '',
    String message = '',
    Map<String, dynamic> metadata = const {},
  }) {
    if (isTripCompleted(type: type, title: title, message: message)) {
      return 'TRIP_COMPLETED';
    }
    if (isContactAccepted(
      type: type,
      title: title,
      message: message,
      metadata: metadata,
    )) {
      return 'CONTACT_ACCEPTED';
    }
    if (isContactInvitation(
      type: type,
      title: title,
      message: message,
      metadata: metadata,
    )) {
      return 'CONTACT_REQUEST';
    }
    if (isChatNotification(
      type: type,
      title: title,
      message: message,
      metadata: metadata,
    )) {
      return 'MESSAGE';
    }
    if (isCarpoolInvitation(type: type, title: title, message: message)) {
      return 'CARPOOL_REQUEST';
    }

    final normalized = normalizeType(type);
    if (normalized != 'INFO' && normalized != 'DEFAULT') {
      return normalized;
    }

    final text = combinedText(title, message);
    if (text.contains('driver')) return 'DRIVER_UPDATED';
    if (text.contains('carpool')) return 'CARPOOL_UPDATED';

    return normalized;
  }
}
