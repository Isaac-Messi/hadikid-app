import 'package:flutter/material.dart';
import '../models/child_model.dart';
import '../models/profile_model.dart';
import '../services/notification_service.dart';

class AppData {
  static final AppData _instance = AppData._internal();

  factory AppData() => _instance;
  AppData._internal();

  final ValueNotifier<int> unreadCount = ValueNotifier(0);
  final ValueNotifier<List<ChildModel>> children = ValueNotifier([]);
  final ValueNotifier<ProfileModel?> profile = ValueNotifier(null);


  void updateUnreadCount(int count) {
    unreadCount.value = count;
  }

  void updateChildren(List<ChildModel> newChildren) {
    children.value = newChildren;
  }

  void fetchInitialCount() async {
    final response = await NotificationService.getNotifications();
    if (response['success'] == true) {
      final List data = response['data'];
      unreadCount.value = data.where((e) => e['isRead'] == false).length;
    }
  }


  // ── User profile ──
  final ValueNotifier<Map<String, String>> userProfile = ValueNotifier({
    'name': 'John Doe',
    'phone': '1712-345678',
    'address': '123 Main Street, Gulshan, Dhaka',
    'school': 'Greenfield International School',
    'bio': '',
    'emergency': '+880 1823-456789',
    'avatar': 'assets/images/avatar1.jpg',
  });

  // Card data
  final ValueNotifier<Map<String, String>> cardData = ValueNotifier({
    'holder': '',
    'number': '',
    'expiry': '',
    'cvv': '',
  });

  // ── Carpools list ──────────────────────────────────────────────────────────
  final ValueNotifier<List<Map<String, dynamic>>> carpools = ValueNotifier([
    {
      'title': 'Weekend Soccer Practice',
      'status': 'Active',
      'date': 'Saturday • 9:00 AM',
      'from': '789 Pine Rd',
      'to': 'City Sports Complex',
      'parents': 3,
      'children': 8,
      'driver': 'Mike Thompson',
      'driver_avatar': 'assets/images/avatar1.jpg',
    },
    {
      'title': 'Morning School Run',
      'status': 'Active',
      'date': 'Today • 7:30 AM',
      'from': '123 Main St',
      'to': 'Lincoln Elementary',
      'parents': 3,
      'children': 5,
      'driver': 'You',
      'driver_avatar': 'assets/images/avatar.jpg',
    },
    {
      'title': 'After School Pickup',
      'status': 'Pending',
      'date': 'Today • 3:00 PM',
      'from': 'Lincoln Elementary',
      'to': '456 Oak Ave',
      'parents': 4,
      'children': 6,
      'driver': 'No Driver',
    },

  ]);


  void addCarpool(Map<String, dynamic> carpool) {
    carpools.value = [...carpools.value, carpool];
  }

  void removeCarpool(int index) {
    final updated = List<Map<String, dynamic>>.from(carpools.value);
    updated.removeAt(index);
    carpools.value = updated;
  }


  static Map<String, dynamic> getNotificationStyle(String type) {
    switch (type) {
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
      default:
        return {
          'icon': 'assets/icons/notification_outlined.svg',
          'color': const Color(0xFF155DFC),
          'bgColor': const Color(0xFFDBEAFE),
        };
    }
  }
}