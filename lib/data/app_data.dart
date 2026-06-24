import 'package:flutter/material.dart';
import '../core/app_settings.dart';
import '../helpers/notification_navigation_helper.dart';
import '../models/child_model.dart';
import '../models/notification_model.dart';
import '../models/profile_model.dart';
import '../services/notification_service.dart';
import '../services/rating_service.dart';

class AppData {
  static final AppData _instance = AppData._internal();

  factory AppData() => _instance;
  AppData._internal();

  final ValueNotifier<int> unreadCount = ValueNotifier(0);
  final ValueNotifier<List<ChildModel>> children = ValueNotifier([]);
  final ValueNotifier<ProfileModel?> profile = ValueNotifier(null);
  final ValueNotifier<ReceivedRatingStats> receivedRatingStats =
      ValueNotifier(const ReceivedRatingStats());

  void updateUnreadCount(int count) {
    unreadCount.value = count;
  }

  void updateChildren(List<ChildModel> newChildren) {
    children.value = newChildren;
  }

  Future<void> fetchInitialCount() async {
    final response = await NotificationService.getNotifications(
      page: 1,
      limit: 100,
    );

    if (response['success'] == true) {
      final data = response['data'] as List<dynamic>? ?? [];
      final notifications = data
          .whereType<Map>()
          .map((item) => NotificationModel.fromJson(
                Map<String, dynamic>.from(item),
              ))
          .toList();

      unreadCount.value =
          AppSettings.instance.filteredUnreadCount(notifications);
    }
  }

  Future<void> fetchReceivedRatingStats() async {
    receivedRatingStats.value = await RatingService.fetchReceivedStats();
  }

  // Card data
  final ValueNotifier<Map<String, String>> cardData = ValueNotifier({
    'holder': '',
    'number': '',
    'expiry': '',
    'cvv': '',
  });

  static Map<String, dynamic> getNotificationStyle(
    String type, {
    String title = '',
    String message = '',
    Map<String, dynamic> metadata = const {},
  }) {
    final effectiveType = NotificationNavigationHelper.resolveStyleType(
      type: type,
      title: title,
      message: message,
      metadata: metadata,
    );

    switch (effectiveType) {
      case 'CARPOOL_REQUEST':
        return {
          'icon': 'assets/icons/carpool_outlined.svg',
          'color': const Color(0xFF155DFC),
          'bgColor': const Color(0xFFDBEAFE),
        };
      case 'CONTACT_REQUEST':
        return {
          'icon': 'assets/icons/person_outline.svg',
          'color': const Color(0xFF155DFC),
          'bgColor': const Color(0xFFDBEAFE),
        };
      case 'CONTACT_ACCEPTED':
      case 'CONTACTACCEPTED':
      case 'CONTACT_REQUEST_ACCEPTED':
        return {
          'icon': 'assets/icons/person_outline.svg',
          'color': const Color(0xFF009966),
          'bgColor': const Color(0xFFD0FAE5),
        };
      case 'DRIVER_UPDATED':
        return {
          'icon': 'assets/icons/car.svg',
          'color': const Color(0xFF009966),
          'bgColor': const Color(0xFFD0FAE5),
        };
      case 'MESSAGE':
        return {
          'icon': 'assets/icons/chat.svg',
          'color': const Color(0xFF9810FA),
          'bgColor': const Color(0xFFF3E8FF),
        };
      case 'CARPOOL_UPDATED':
        return {
          'icon': 'assets/icons/edit_outlined.svg',
          'color': const Color(0xFFF54900),
          'bgColor': const Color(0xFFFFEDD4),
        };
      case 'INFO':
        return {
          'icon': 'assets/icons/notification_outlined.svg',
          'color': const Color(0xFF155DFC),
          'bgColor': const Color(0xFFDBEAFE),
        };
      case 'WARNING':
        return {
          'icon': 'assets/icons/delete_outline.svg',
          'color': const Color(0xFFE7000B),
          'bgColor': const Color(0xFFFFE2E2),
        };

      case 'TRIP_COMPLETED':
        return {
          'icon': 'assets/icons/star_filled.svg',
          'color': const Color(0xFFFFB900),
          'bgColor': const Color(0xFFFFFBEB),
        };
      default:
        return {
          'icon': 'assets/icons/notification_outlined.svg',
          'color': const Color(0xFF155DFC),
          'bgColor': const Color(0xFFDBEAFE),
        };
    }
  }
}