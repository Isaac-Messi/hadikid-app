import '../core/custom_http.dart';
import '../models/notification_model.dart';

class NotificationService {
  static Future<Map<String, dynamic>> getNotifications({
    int page = 1,
    int limit = 20,
    bool? isRead,
  }) async {
    var endpoint = '/notifications?page=$page&limit=$limit';

    if (isRead != null) {
      endpoint += '&isRead=$isRead';
    }

    return await CustomHttp.get(endpoint, withAuth: true);
  }

  /// Count unread items from notification list payload.
  static int countUnreadFromList(List<dynamic> data) {
    var count = 0;
    for (final item in data) {
      if (item is Map<String, dynamic>) {
        if (!NotificationModel.fromJson(item).isRead) count++;
      } else if (item is Map) {
        if (!NotificationModel.fromJson(Map<String, dynamic>.from(item)).isRead) {
          count++;
        }
      }
    }
    return count;
  }

  /// Prefer dedicated unread fields, then count items, then pagination fallback.
  static int parseUnreadCount(Map<String, dynamic> response) {
    final direct = response['unreadCount'] ?? response['unread_count'];
    if (direct != null) {
      return direct is int ? direct : int.tryParse(direct.toString()) ?? 0;
    }

    final meta = response['meta'] as Map<String, dynamic>?;
    final metaUnread = meta?['unreadCount'] ?? meta?['unread_count'];
    if (metaUnread != null) {
      return metaUnread is int
          ? metaUnread
          : int.tryParse(metaUnread.toString()) ?? 0;
    }

    final pagination =
        response['pagination'] as Map<String, dynamic>? ?? {};
    final paginationUnread =
        pagination['unreadCount'] ?? pagination['unread_count'];
    if (paginationUnread != null) {
      return paginationUnread is int
          ? paginationUnread
          : int.tryParse(paginationUnread.toString()) ?? 0;
    }

    final data = response['data'] as List<dynamic>? ?? [];
    if (data.isNotEmpty) {
      return countUnreadFromList(data);
    }

    return pagination['total'] is int
        ? pagination['total'] as int
        : int.tryParse(pagination['total']?.toString() ?? '') ?? 0;
  }

  static Future<Map<String, dynamic>> markAsRead(String notificationId) async {
    return await CustomHttp.post(
      '/notifications/$notificationId/read',
      body: {},
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> deleteNotification(
      String notificationId) async {
    return await CustomHttp.delete(
      '/notifications/$notificationId',
      withAuth: true,
    );
  }
}