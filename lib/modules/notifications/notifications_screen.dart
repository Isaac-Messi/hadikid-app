import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../data/app_data.dart';
import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_bottom_nav.dart';
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _showUnreadOnly = false;
  bool _isLoading = true;
  List<NotificationModel> _notifications = [];
  List<NotificationModel> _displayNotifications = [];

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  void _updateGlobalBadgeCount() {
    final count = _notifications.where((n) => !n.isRead).length;
    AppData().unreadCount.value = count;
  }


  void _updateDisplayList() {
    setState(() {
      if (_showUnreadOnly) {
        _displayNotifications = _notifications.where((n) => !n.isRead).toList();
      } else {
        _displayNotifications = List.from(_notifications);
      }
    });
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    final response = await NotificationService.getNotifications();

    if (response['success'] == true) {
      final data = response['data'] as List<dynamic>;

      for (final e in data) {
        print('Notification type: ${e['type']} | title: ${e['title']}');
      }

      _notifications = data.map((e) => NotificationModel.fromJson(e)).toList();

      _updateDisplayList();
      _updateGlobalBadgeCount();
    }
    setState(() => _isLoading = false);
  }

  Future<void> _markAsRead(NotificationModel n) async {
    if (n.isRead) return;
    setState(() {
      final globalIdx = _notifications.indexWhere((e) => e.id == n.id);
      if (globalIdx != -1) {
        _notifications[globalIdx] = _notifications[globalIdx].copyWith(isRead: true);
      }
      final displayIdx = _displayNotifications.indexWhere((e) => e.id == n.id);
      if (displayIdx != -1) {
        _displayNotifications[displayIdx] = _displayNotifications[displayIdx].copyWith(isRead: true);
      }
    });

    if (AppData().unreadCount.value > 0) {
      AppData().unreadCount.value--;
    }
    try {
      final response = await NotificationService.markAsRead(n.id);
      if (response['success'] != true) {
        _fetchNotifications();
      }
    } catch (e) {
      _fetchNotifications();
    }
  }

  Future<void> _markAllRead() async {
    final unread = _notifications.where((n) => !n.isRead).toList();
    if (unread.isEmpty) return;

    setState(() {
      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      _displayNotifications = _displayNotifications.map((n) => n.copyWith(isRead: true)).toList();
    });
    AppData().unreadCount.value = 0;

    try {
      await Future.wait(unread.map((n) => NotificationService.markAsRead(n.id)));
    } catch (_) {}
  }

  Future<void> _deleteNotification(NotificationModel n) async {
    final wasUnread = !n.isRead;

    setState(() {
      _notifications.removeWhere((e) => e.id == n.id);
      _displayNotifications.removeWhere((e) => e.id == n.id);
    });

    if (wasUnread && AppData().unreadCount.value > 0) {
      AppData().unreadCount.value--;
    }

    try {
      final response = await NotificationService.deleteNotification(n.id);
      if (response['success'] != true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? 'Failed to delete')),
        );
        await _fetchNotifications();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete notification')),
        );
        await _fetchNotifications();
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body:RefreshIndicator(
          onRefresh: _fetchNotifications,
          color: AppColors.primary,
          child: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: const Color(0xFFF9FAFB),
            elevation: 0,
            scrolledUnderElevation: 0,
            automaticallyImplyLeading: false,
            centerTitle: false,
            title: Text('Notifications', style: AppTextStyles.heading),
            actions: [
              TextButton(
                onPressed: _markAllRead,
                child: Text('Mark all read', style: AppTextStyles.mark),
              ),
            ],
            floating: true,
            snap: true,
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
              child: Column(
                children: [
                  _buildToggle(),
                  SizedBox(height: 12.h),
                  Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_displayNotifications.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Text('No notifications',
                    style: AppTextStyles.medium.copyWith(color: Colors.grey)),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 4.h),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (_, i) => _notificationCard(_displayNotifications[i], i),
                  childCount: _displayNotifications.length,
                ),
              ),
            ),
        ],
      ),
    ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }


  Widget _buildToggle() {
    return Row(
      children: [
        _toggleBtn('All', !_showUnreadOnly, () {
          _showUnreadOnly = false;
          _updateDisplayList();
        }),
        SizedBox(width: 8.w),
        _toggleBtn('Unread', _showUnreadOnly, () {
          _showUnreadOnly = true;
          _updateDisplayList();
        }),
      ],
    );
  }


  Widget _toggleBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF155DFC) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(10.16.r),
        ),
        child: Text(
          label,
          style: AppTextStyles.mark.copyWith(
            color: active ? Colors.white : const Color(0xFF4A5565),
          ),
        ),
      ),
    );
  }

  Widget _notificationCard(NotificationModel n, int i) {
    final isUnread = !n.isRead;
    final style = AppData.getNotificationStyle(n.type);

    return Dismissible(
      key: ValueKey(n.id),
      direction: DismissDirection.startToEnd, // Right swipe
      background: Container(
        margin: EdgeInsets.only(bottom: 13.h),
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 20.w),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Icon(Icons.delete_outline, color: Colors.white, size: 24.sp),
      ),
      onDismissed: (_) => _deleteNotification(n),
      child: GestureDetector(
        onTap: () => _markAsRead(n),
        child: Container(
          margin: EdgeInsets.only(bottom: 13.h),
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border(
              left: BorderSide(
                color: isUnread ? const Color(0xFF155DFC) : Colors.transparent,
                width: 3.73,
              ),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A000000),
                offset: Offset(0, 1.02),
                blurRadius: 2.03,
                spreadRadius: -1.02,
              ),
              BoxShadow(
                color: Color(0x1A000000),
                offset: Offset(0, 1.02),
                blurRadius: 3.05,
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48.77.w,
                height: 48.77.w,
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: style['bgColor'] as Color,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(
                  style['icon'] as String,
                  width: 24.sp,
                  height: 24.sp,
                  colorFilter: ColorFilter.mode(
                    style['color'] as Color,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: AppTextStyles.head.copyWith(
                              color: isUnread
                                  ? const Color(0xFF101828)
                                  : const Color(0xFF364153),
                            ),
                          ),
                        ),
                        Text(
                          _formatTime(n.createdAt),
                          style: AppTextStyles.time,
                        ),
                      ],
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      n.message,
                      style: AppTextStyles.school.copyWith(
                        color: isUnread
                            ? const Color(0xFF364153)
                            : const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (i * 10).ms, duration: 200.ms);
  }

  String _formatTime(String createdAt) {
    try {
      final dt = DateTime.parse(createdAt).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return '';
    }
  }
}