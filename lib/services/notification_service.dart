import '../core/custom_http.dart';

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