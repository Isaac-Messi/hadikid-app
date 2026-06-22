import '../core/custom_http.dart';

class NotificationService {
  static Future<Map<String, dynamic>> getNotifications() async {
    return await CustomHttp.get('/notifications', withAuth: true);
  }

  static Future<Map<String, dynamic>> markAsRead(String notificationId) async {
    return await CustomHttp.post(
      '/notifications/$notificationId/read',
      body: {},
      withAuth: true,
    );
  }

  static Future<Map<String, dynamic>> deleteNotification(String notificationId) async {
    return await CustomHttp.delete(
      '/notifications/$notificationId',
      withAuth: true,
    );
  }

}