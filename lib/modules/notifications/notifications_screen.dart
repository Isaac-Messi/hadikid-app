import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/rating_screen.dart';
import 'package:carpooling/modules/inbox/chat_detail_screen.dart';
import 'package:carpooling/modules/inbox/messages_screen.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../data/app_data.dart';
import '../../core/app_settings.dart';
import '../../helpers/notification_navigation_helper.dart';
import 'package:carpooling/models/notification_model.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_bottom_nav.dart';
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const int _pageLimit = 20;

  final ScrollController _scrollController = ScrollController();

  bool _showUnreadOnly = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;

  int _currentPage = 1;
  int _totalPages = 1;
  int _totalUnread = 0;

  List<NotificationModel> _notifications = [];
  List<NotificationModel> _displayNotifications = [];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    AppSettings.instance.addListener(_onSettingsChanged);
    _fetchNotifications(refresh: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    AppSettings.instance.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (!mounted) return;
    setState(() {
      _updateDisplayList();
      _syncUnreadCount();
    });
    _updateGlobalBadgeCount();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_isLoading || _isLoadingMore) return;
    if (_currentPage >= _totalPages) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMoreNotifications();
    }
  }

  void _updateGlobalBadgeCount() {
    AppData().unreadCount.value = _totalUnread;
  }

  void _updateDisplayList() {
    final visible = _notifications
        .where(AppSettings.instance.shouldShowNotification)
        .toList();

    if (_showUnreadOnly) {
      _displayNotifications = visible.where((n) => !n.isRead).toList();
    } else {
      _displayNotifications = List.from(visible);
    }
  }

  void _syncUnreadCount() {
    _totalUnread = AppSettings.instance.filteredUnreadCount(_notifications);
  }

  Future<void> _fetchNotifications({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _totalPages = 1;
        _notifications.clear();
        _displayNotifications.clear();
      });
    }

    final response = await NotificationService.getNotifications(
      page: _currentPage,
      limit: _pageLimit,
      isRead: _showUnreadOnly ? false : null,
    );

    if (!mounted) return;

    if (response['success'] == true) {
      final data = response['data'] as List<dynamic>? ?? [];
      final pagination =
          response['pagination'] as Map<String, dynamic>? ?? {};
      final fetched =
      data.map((e) => NotificationModel.fromJson(e)).toList();

      setState(() {
        if (refresh) {
          _notifications = fetched;
        } else {
          final existingIds = _notifications.map((e) => e.id).toSet();
          _notifications.addAll(
            fetched.where((n) => !existingIds.contains(n.id)),
          );
        }

        _currentPage = pagination['page'] ?? _currentPage;
        _totalPages = pagination['totalPages'] ?? 1;

        _updateDisplayList();
        _isLoading = false;
        _isLoadingMore = false;
        _syncUnreadCount();
      });

      _updateGlobalBadgeCount();
    } else {
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _loadMoreNotifications() async {
    if (_isLoadingMore || _currentPage >= _totalPages) return;

    setState(() => _isLoadingMore = true);

    final nextPage = _currentPage + 1;

    final response = await NotificationService.getNotifications(
      page: nextPage,
      limit: _pageLimit,
      isRead: _showUnreadOnly ? false : null,
    );

    if (!mounted) return;

    if (response['success'] == true) {
      final data = response['data'] as List<dynamic>? ?? [];
      final pagination =
          response['pagination'] as Map<String, dynamic>? ?? {};
      final fetched =
      data.map((e) => NotificationModel.fromJson(e)).toList();

      setState(() {
        final existingIds = _notifications.map((e) => e.id).toSet();
        _notifications.addAll(
          fetched.where((n) => !existingIds.contains(n.id)),
        );

        _currentPage = pagination['page'] ?? nextPage;
        _totalPages = pagination['totalPages'] ?? _totalPages;

        _updateDisplayList();
        _isLoadingMore = false;
        _totalUnread = AppSettings.instance.filteredUnreadCount(_notifications);
      });

      _updateGlobalBadgeCount();
    } else {
      setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _markAsRead(NotificationModel n) async {
    if (n.isRead) return;

    setState(() {
      final globalIdx = _notifications.indexWhere((e) => e.id == n.id);
      if (globalIdx != -1) {
        _notifications[globalIdx] =
            _notifications[globalIdx].copyWith(isRead: true);
      }

      if (_showUnreadOnly) {
        _displayNotifications.removeWhere((e) => e.id == n.id);
      } else {
        final displayIdx =
        _displayNotifications.indexWhere((e) => e.id == n.id);
        if (displayIdx != -1) {
          _displayNotifications[displayIdx] =
              _displayNotifications[displayIdx].copyWith(isRead: true);
        }
      }

      _syncUnreadCount();
      _updateGlobalBadgeCount();
    });

    try {
      final response = await NotificationService.markAsRead(n.id);
      if (response['success'] != true) {
        await _fetchNotifications(refresh: true);
      }
    } catch (_) {
      await _fetchNotifications(refresh: true);
    }
  }

  Future<void> _onNotificationTap(NotificationModel n) async {
    AppSettings.instance.feedbackIfEnabled();

    if (!AppSettings.instance.shouldShowNotification(n)) return;

    if (!n.isRead) {
      await _markAsRead(n);
    }
    if (!mounted) return;
    await _handleNotificationNavigation(n);
  }

  Future<void> _handleNotificationNavigation(NotificationModel n) async {
    switch (NotificationNavigationHelper.resolveTapAction(n)) {
      case NotificationTapAction.messagesCarpoolInvites:
        _openMessagesTab(2);
        break;
      case NotificationTapAction.messagesContactInvites:
        _openMessagesTab(1);
        break;
      case NotificationTapAction.rating:
        await _openRatingFromNotification(n);
        break;
      case NotificationTapAction.chatDetail:
        await _openChatFromNotification(n);
        break;
      case NotificationTapAction.none:
        break;
    }
  }

  void _openMessagesTab(int tabIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MessagesScreen(
          initialTab: tabIndex,
          showBottomNav: false,
        ),
      ),
    );
  }

  Future<void> _openRatingFromNotification(NotificationModel n) async {
    final data = n.metadata;
    final subjectId = data['driverUserId'] ?? data['subjectId'];

    if (subjectId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.driverInfoNotFound)),
      );
      return;
    }

    final myUserId = await AppStorage.getUserId();
    if (myUserId != null && myUserId == subjectId.toString()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.cannotRateYourself)),
      );
      return;
    }

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RatingScreen(
          driverInfo: {
            'name': data['driverName']?.toString() ?? context.l10n.driver,
            'avatar': data['driverAvatar']?.toString() ?? '',
            'subjectId': subjectId,
            'userId': subjectId,
          },
          tripTitle: data['carpoolTitle']?.toString() ?? n.title,
          date: data['date']?.toString() ?? '',
          carpoolId: data['carpoolId']?.toString(),
        ),
      ),
    );
  }

  Future<void> _openChatFromNotification(NotificationModel n) async {
    final data = n.metadata;
    final conversationId = data['conversationId']?.toString() ??
        data['conversation_id']?.toString();

    if (conversationId == null || conversationId.isEmpty) {
      return;
    }
    final myUserId = await AppStorage.getUserId();

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          chatName: data['chatName']?.toString() ??
              data['senderName']?.toString() ??
              n.title,
          conversationId: conversationId,
          myUserId: myUserId,
          chatData: {
            'id': conversationId,
            'name': data['chatName']?.toString() ??
                data['senderName']?.toString() ??
                n.title,
            'image': data['senderAvatar']?.toString() ??
                data['image']?.toString() ??
                '',
          },
        ),
      ),
    );
  }

  Future<void> _markAllRead() async {
    final unread = _notifications.where((n) => !n.isRead).toList();
    if (unread.isEmpty && _totalUnread == 0) return;

    setState(() {
      _notifications =
          _notifications.map((n) => n.copyWith(isRead: true)).toList();
      _displayNotifications = _showUnreadOnly
          ? <NotificationModel>[]
          : _displayNotifications
          .map((n) => n.copyWith(isRead: true))
          .toList();
      _totalUnread = 0;
      _updateGlobalBadgeCount();
    });

    try {
      await Future.wait(unread.map((n) => NotificationService.markAsRead(n.id)));
    } catch (_) {
      await _fetchNotifications(refresh: true);
    }
  }

  Future<void> _deleteNotification(NotificationModel n) async {
    setState(() {
      _notifications.removeWhere((e) => e.id == n.id);
      _displayNotifications.removeWhere((e) => e.id == n.id);
      _syncUnreadCount();
      _updateGlobalBadgeCount();
    });

    try {
      final response = await NotificationService.deleteNotification(n.id);
      if (response['success'] != true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(response['message'] ?? context.l10n.failedToDelete)),
        );
        await _fetchNotifications(refresh: true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.failedToDeleteNotification)),
        );
        await _fetchNotifications(refresh: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: RefreshIndicator(
        onRefresh: () => _fetchNotifications(refresh: true),
        color: AppColors.primary,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: const Color(0xFFF9FAFB),
              elevation: 0,
              scrolledUnderElevation: 0,
              automaticallyImplyLeading: false,
              centerTitle: false,
              pinned: false,
              floating: true,
              titleSpacing: 24.w,
              title: Text(context.l10n.notifications, style: AppTextStyles.heading),
              actions: [
                TextButton(
                  onPressed: _markAllRead,
                  child: Text(
                    context.l10n.markAllRead,
                    style: AppTextStyles.mark.copyWith(color: AppColors.primary),
                  ),
                ),
              ],
              snap: true,
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _buildToggle(),
                    ),
                    SizedBox(height: 12.h),
                    Divider(
                      color: Colors.grey.shade300,
                      height: 2,
                      thickness: 2,
                    ),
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
                  child: Text(
                    context.l10n.noNotifications,
                    style: AppTextStyles.medium.copyWith(color: Colors.grey),
                  ),
                ),
              )
            else ...[
                SliverPadding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 4.h),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                          (_, i) => _notificationCard(_displayNotifications[i], i),
                      childCount: _displayNotifications.length,
                    ),
                  ),
                ),
                if (_isLoadingMore)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.h),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
    );
  }

  Widget _buildToggle() {
    final tabs = [
      context.l10n.all,
      _totalUnread > 0
          ? context.l10n.unreadCount(_totalUnread)
          : context.l10n.unreadTab,
    ];

    final selectedIndex = _showUnreadOnly ? 1 : 0;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(tabs.length, (i) {
          final selected = selectedIndex == i;
          return GestureDetector(
            onTap: () {
              final nextUnreadOnly = i == 1;
              if (_showUnreadOnly == nextUnreadOnly) return;
              setState(() => _showUnreadOnly = nextUnreadOnly);
              _fetchNotifications(refresh: true);
            },
            child: Container(
              height: 36.h,
              margin: EdgeInsets.only(right: i == tabs.length - 1 ? 0 : 7.w),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.primary
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: selected
                      ? AppColors.primary
                      : const Color(0xFFF3F4F6),
                ),
              ),
              child: Center(
                child: Text(
                  tabs[i],
                  style: AppTextStyles.mark.copyWith(
                    color: selected ? Colors.white : const Color(0xFF4A5565),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _notificationCard(NotificationModel n, int i) {
    final isUnread = !n.isRead;
    final style = AppData.getNotificationStyle(
      n.type,
      title: n.title,
      message: n.message,
      metadata: n.metadata,
    );

    return Dismissible(
      key: ValueKey(n.id),
      direction: DismissDirection.startToEnd,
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
        onTap: () => _onNotificationTap(n),
        child: Container(
          margin: EdgeInsets.only(bottom: 13.h),
          padding: EdgeInsets.all(16.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border(
              left: BorderSide(
                color: isUnread ? AppColors.primary : Colors.transparent,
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
      final l10n = context.l10n;
      if (diff.inMinutes < 60) return l10n.minutesAgo(diff.inMinutes);
      if (diff.inHours < 24) return l10n.hoursAgo(diff.inHours);
      return l10n.daysAgo(diff.inDays);
    } catch (_) {
      return '';
    }
  }
}