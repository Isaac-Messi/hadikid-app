import '../core/custom_http.dart';

class ConversationService {

  static Future<Map<String, dynamic>> getConversations() async {
    return await CustomHttp.get('/conversations', withAuth: true);
  }

  static Future<Map<String, dynamic>> searchConversations(
    String query, {
    int limit = 20,
    String? cursor,
  }) async {
    final encodedQuery = Uri.encodeQueryComponent(query);
    var endpoint = '/conversations/search?q=$encodedQuery&limit=$limit';
    if (cursor != null && cursor.isNotEmpty) {
      endpoint += '&cursor=${Uri.encodeQueryComponent(cursor)}';
    }
    return await CustomHttp.get(endpoint, withAuth: true);
  }

  static Future<Map<String, dynamic>> getConversationById(
      String conversationId) async {
    return await CustomHttp.get('/conversations/$conversationId', withAuth: true);
  }

  static Future<Map<String, dynamic>> getMessages(
      String conversationId, {
        int limit = 20,
        String? cursor,
      }) async {
    String endpoint = '/conversations/$conversationId/messages?limit=$limit';
    if (cursor != null) endpoint += '&cursor=$cursor';
    return await CustomHttp.get(endpoint, withAuth: true);
  }

  static Future<Map<String, dynamic>> sendMessage({
    String? conversationId,
    int? recipientId,
    required String content,
    List<String>? attachmentIds,
  }) async {
    return await CustomHttp.post(
      '/conversations/messages',
      withAuth: true,
      body: {
        if (conversationId != null) 'conversationId': conversationId,
        if (recipientId != null) 'recipientId': recipientId,
        'content': content,
        if (attachmentIds != null && attachmentIds.isNotEmpty)
          'attachmentIds': attachmentIds,
      },
    );
  }

  static Future<Map<String, dynamic>> markAsRead(String conversationId) async {
    return await CustomHttp.post(
      '/conversations/$conversationId/read',
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> markDelivered(String conversationId) async {
    return await CustomHttp.post(
      '/conversations/$conversationId/delivered',
      withAuth: true,
    );
  }

  static ({bool isRead, bool isDelivered}) messageReceiptStatus(
    Map<String, dynamic> msg,
  ) {
    final status = (msg['status'] ?? msg['deliveryStatus'] ?? '')
        .toString()
        .toUpperCase();

    final isRead = msg['isRead'] == true ||
        msg['readAt'] != null ||
        msg['seenAt'] != null ||
        status == 'READ' ||
        status == 'SEEN';

    final isDelivered = msg['isDelivered'] == true ||
        msg['deliveredAt'] != null ||
        status == 'DELIVERED' ||
        isRead;

    return (isRead: isRead, isDelivered: isDelivered);
  }

  static String stripHtml(String? html) {
    if (html == null || html.isEmpty) return '';
    return html
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('\n', ' ')
        .trim();
  }

  static String formatTime(String? dateStr) {
    if (dateStr == null) return '';
    final dt = DateTime.tryParse(dateStr)?.toLocal();
    if (dt == null) return '';
    final now = DateTime.now();
    if (dt.day == now.day && dt.month == now.month && dt.year == now.year) {
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final m = dt.minute.toString().padLeft(2, '0');
      final period = dt.hour >= 12 ? 'PM' : 'AM';
      return '$h:$m $period';
    }
    return '${dt.day}/${dt.month}';
  }

  static Future<Map<String, dynamic>> getSupportConversation() async {
    return await CustomHttp.get('/conversations/support', withAuth: true);
  }

  static Future<String?> findDirectConversationWithUser(int userId) async {
    final result = await getConversations();
    if (result['success'] != true) return null;

    final List data = result['data'] ?? [];
    final targetId = userId.toString();

    for (final conv in data) {
      if (conv is! Map) continue;
      if (conv['type']?.toString().toUpperCase() == 'GROUP') continue;

      final participants = conv['participants'] as List? ?? [];
      final hasTarget = participants.any(
        (p) => p is Map && p['id']?.toString() == targetId,
      );
      if (hasTarget) return conv['id']?.toString();
    }

    return null;
  }

}