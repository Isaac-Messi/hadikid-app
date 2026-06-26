import 'package:carpooling/l10n/app_localizations.dart';

import '../../../services/conversation_service.dart';

abstract final class ChatMessageMapper {
  static bool isSystemMessage(Map<String, dynamic> msg) {
    final type = msg['type']?.toString().toUpperCase() ?? '';
    if (type == 'SYSTEM' || type == 'SYSTEM_MESSAGE') return true;
    if (msg['isSystem'] == true) return true;
    if (msg['senderId'] == null) return true;
    return false;
  }

  static bool isOnlyEmoji(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    final emojiOnly = RegExp(
      r'^(\s|[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}])+$',
      unicode: true,
    );
    return emojiOnly.hasMatch(trimmed);
  }

  static Map<String, dynamic> messageFromApi(
    Map<String, dynamic> msg, {
    required AppLocalizations l10n,
    required String? myUserId,
  }) {
    final isSystem = isSystemMessage(msg);
    final isMe = !isSystem && msg['senderId']?.toString() == myUserId;

    final sender = msg['sender'] as Map<String, dynamic>? ?? {};
    final senderImage = sender['profilePicture']?['url']?.toString() ?? '';

    String? imageUrl;
    final attachments = msg['attachments'] as List? ?? [];
    if (attachments.isNotEmpty) {
      final att = attachments.first;
      imageUrl =
          att['url']?.toString() ?? att['file']?['url']?.toString() ?? '';
    }

    final receipt = ConversationService.messageReceiptStatus(msg);

    return {
      'id': msg['id'] ?? '',
      'sender': sender['name']?.toString() ?? l10n.system,
      'senderImage': senderImage,
      'msg': ConversationService.stripHtml(msg['content']),
      'time': ConversationService.formatTime(msg['createdAt']),
      'isMe': isMe,
      'isSystem': isSystem,
      'isRead': isMe ? receipt.isRead : false,
      'isDelivered': isMe ? receipt.isDelivered : false,
      if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
    };
  }
}
