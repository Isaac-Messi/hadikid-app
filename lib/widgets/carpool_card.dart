import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../modules/carpools/carpool_detail_screen.dart';
import '../modules/carpools/helpers/carpool_invite_helper.dart';
import '../modules/carpools/helpers/carpool_l10n_helper.dart';

class CarpoolCard extends StatelessWidget {
  final Map<String, dynamic> carpool;
  final VoidCallback? onChanged;

  const CarpoolCard({
    super.key,
    required this.carpool,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final data = _CarpoolCardViewData.fromMap(carpool, context.l10n);

    final hasDriver = data.driver.toLowerCase() != 'no driver';

    final badgeBg = data.isActive
        ? const Color(0xFFD0FAE5)
        : const Color(0xFFFFEDD4);

    final badgeTextColor = data.isActive
        ? const Color(0xFF007A55)
        : const Color(0xFFCA3500);

    final driverIconColor = hasDriver
        ? const Color(0xFF009966)
        : const Color(0xFFE7000B);

    final driverBg = hasDriver
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFEF2F2);

    final driverTextColor = hasDriver
        ? const Color(0xFF007A55)
        : const Color(0xFFC10007);

    return GestureDetector(
      onTap: () async {
        if (data.id.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.l10n.carpoolIdNotFound)),
          );
          return;
        }

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CarpoolDetailScreen(
              carpool: {
                'id': data.id,
                ...carpool,
              },
            ),
          ),
        );

        onChanged?.call();
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 16.h),
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: AppColors.softCardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    data.title,
                    style: AppTextStyles.name,
                  ),
                ),
                SizedBox(width: 8.w),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 4.h,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    CarpoolL10nHelper.displayStatus(
                      context.l10n,
                      data.displayStatus,
                    ),
                    style: AppTextStyles.status.copyWith(
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4.h),
            Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/clock.svg',
                  width: 16.sp,
                  height: 16.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF4A5565),
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 4.w),
                Text(
                  data.date == 'Date TBD'
                      ? context.l10n.dateTbd
                      : data.date,
                  style: AppTextStyles.school.copyWith(
                    color: const Color(0xFF4A5565),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/location.svg',
                  width: 16.sp,
                  height: 16.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF009966),
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    data.from,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF364153),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/location.svg',
                  width: 16.sp,
                  height: 16.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFFE7000B),
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    data.to,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF364153),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/carpool_outlined.svg',
                  width: 16.sp,
                  height: 16.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF6A7282),
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 5.w),
                Text(
                  context.l10n.parentsCount(data.parents),
                  style: AppTextStyles.school.copyWith(
                    color: const Color(0xFF364153),
                  ),
                ),
                SizedBox(width: 12.w),
                SvgPicture.asset(
                  'assets/icons/carpool_outlined.svg',
                  width: 16.sp,
                  height: 16.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF6A7282),
                    BlendMode.srcIn,
                  ),
                ),
                SizedBox(width: 5.w),
                Text(
                  context.l10n.childrenCountLower(data.children),
                  style: AppTextStyles.school.copyWith(
                    color: const Color(0xFF364153),
                  ),
                ),
                const Spacer(),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: driverBg,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/car.svg',
                        width: 16.sp,
                        height: 24.sp,
                        colorFilter: ColorFilter.mode(
                          driverIconColor,
                          BlendMode.srcIn,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        CarpoolL10nHelper.displayDriver(
                          context.l10n,
                          data.driver,
                        ),
                        style: AppTextStyles.school.copyWith(
                          color: driverTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CarpoolCardViewData {
  final String id;
  final String title;
  final String date;
  final String from;
  final String to;
  final int parents;
  final int children;
  final String driver;
  final String displayStatus;
  final bool isActive;

  const _CarpoolCardViewData({
    required this.id,
    required this.title,
    required this.date,
    required this.from,
    required this.to,
    required this.parents,
    required this.children,
    required this.driver,
    required this.displayStatus,
    required this.isActive,
  });

  factory _CarpoolCardViewData.fromMap(
    Map<String, dynamic> c,
    AppLocalizations l10n,
  ) {
    final id = c['id']?.toString() ?? c['carpoolId']?.toString() ?? '';
    final repeatRule = c['repeatRule'] as Map<String, dynamic>? ?? {};

    final hasNestedApiData =
        c['pickup'] is Map || c['dropoff'] is Map || c['members'] is List;

    if (!hasNestedApiData) {
      final status = _resolveDisplayStatus(
        backendStatus: c['status']?.toString(),
        repeatRule: repeatRule,
      );

      return _CarpoolCardViewData(
        id: id,
        title: c['title']?.toString() ?? 'Carpool',
        date: _formatDate(
          repeatRule,
          l10n,
          fallback: c['date']?.toString(),
        ),
        from: c['from']?.toString() ?? '',
        to: c['to']?.toString() ?? '',
        parents: _toInt(c['parents']),
        children: _toInt(c['children']),
        driver: c['driver']?.toString() ?? 'No Driver',
        displayStatus: status.label,
        isActive: status.isActive,
      );
    }

    final pickup = c['pickup'] as Map<String, dynamic>? ?? {};
    final dropoff = c['dropoff'] as Map<String, dynamic>? ?? {};
    final joinedMembers = CarpoolInviteHelper.joinedMemberMaps(c);
    final stats = CarpoolInviteHelper.joinedMemberStats(c);

    final mappedDriver = c['driver']?.toString().trim();
    final driver = (mappedDriver != null && mappedDriver.isNotEmpty)
        ? mappedDriver
        : _resolveDriver(c, joinedMembers);
    final status = _resolveDisplayStatus(
      backendStatus: c['status']?.toString(),
      repeatRule: repeatRule,
    );

    return _CarpoolCardViewData(
      id: id,
      title: c['title']?.toString() ?? 'Carpool',
      date: _formatDate(repeatRule, l10n),
      from: pickup['addressLine1']?.toString() ?? '',
      to: dropoff['addressLine1']?.toString() ?? '',
      parents: stats.parents,
      children: stats.children,
      driver: driver,
      displayStatus: status.label,
      isActive: status.isActive,
    );
  }

  static String _resolveDriver(
      Map<String, dynamic> c,
      List<dynamic> members,
      ) {
    for (final member in members) {
      final memberMap = member as Map<String, dynamic>;
      final role = memberMap['role']?.toString().toUpperCase();
      if (role == 'DRIVER') {
        return _memberDriverName(memberMap);
      }
    }

    final driverId = c['driverId']?.toString();
    if (driverId != null && driverId.isNotEmpty) {
      for (final member in members) {
        final memberMap = member as Map<String, dynamic>;
        final userId = memberMap['user']?['id']?.toString() ??
            memberMap['userId']?.toString();
        if (userId == driverId) {
          return _memberDriverName(memberMap);
        }
      }

      final driverObj = c['driver'];
      if (driverObj is Map<String, dynamic>) {
        final name = driverObj['name']?.toString();
        if (name != null && name.isNotEmpty) return name;
      }
    }

    return 'No Driver';
  }

  static String _memberDriverName(Map<String, dynamic> memberMap) {
    final isMe =
        memberMap['isMe'] == true || memberMap['isCurrentUser'] == true;
    if (isMe) return 'You';

    return memberMap['user']?['name']?.toString() ??
        memberMap['name']?.toString() ??
        'Driver';
  }

  static _StatusInfo _resolveDisplayStatus({
    required String? backendStatus,
    required Map<String, dynamic> repeatRule,
  }) {
    final normalized = backendStatus?.toUpperCase();

    if (normalized == 'COMPLETED') {
      return const _StatusInfo(label: 'Completed', isActive: false);
    }
    if (normalized == 'CANCELLED') {
      return const _StatusInfo(label: 'Cancelled', isActive: false);
    }
    if (normalized == 'IN_PROGRESS') {
      return const _StatusInfo(label: 'Active', isActive: true);
    }

    final startDateRaw = repeatRule['startDate']?.toString() ?? '';
    final parsed = DateTime.tryParse(startDateRaw)?.toLocal();

    if (parsed != null) {
      final now = DateTime.now();
      final tripDate = DateTime(parsed.year, parsed.month, parsed.day);
      final today = DateTime(now.year, now.month, now.day);

      if (tripDate.isAfter(today)) {
        return const _StatusInfo(label: 'Upcoming', isActive: false);
      }
      if (tripDate.isAtSameMomentAs(today)) {
        return const _StatusInfo(label: 'Active', isActive: true);
      }
    }

    if (normalized == 'SCHEDULED') {
      return const _StatusInfo(label: 'Upcoming', isActive: false);
    }

    return const _StatusInfo(label: 'Upcoming', isActive: false);
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _formatDate(
      Map<String, dynamic> repeatRule,
      AppLocalizations l10n, {
        String? fallback,
      }) {
    final timeOfDay = repeatRule['timeOfDay']?.toString() ?? '';
    final startDateRaw = repeatRule['startDate']?.toString() ?? '';
    final formattedTime = _formatTime(timeOfDay);

    if (startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        final dateLabel = CarpoolL10nHelper.formatDateLabel(l10n, parsed);
        return formattedTime.isNotEmpty
            ? '$dateLabel • $formattedTime'
            : dateLabel;
      }
    }

    if (fallback != null && fallback.trim().isNotEmpty) {
      return _formatFallbackDate(fallback, formattedTime, l10n);
    }

    if (formattedTime.isNotEmpty) return formattedTime;
    return l10n.dateTbd;
  }

  static String _formatFallbackDate(
    String raw,
    String formattedTime,
    AppLocalizations l10n,
  ) {
    final parts = raw.split('•').map((e) => e.trim()).toList();

    if (parts.isNotEmpty) {
      final parsed = DateTime.tryParse(parts.first)?.toLocal();
      if (parsed != null) {
        final dateLabel = CarpoolL10nHelper.formatDateLabel(l10n, parsed);
        final time = formattedTime.isNotEmpty
            ? formattedTime
            : (parts.length > 1 ? _formatTime(parts[1]) : '');
        return time.isNotEmpty ? '$dateLabel • $time' : dateLabel;
      }
    }

    return raw;
  }

  static String _formatTime(String timeOfDay) {
    if (timeOfDay.isEmpty) return '';

    final parts = timeOfDay.split(':');
    if (parts.length < 2) return timeOfDay;

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;

    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;

    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }
}

class _StatusInfo {
  final String label;
  final bool isActive;

  const _StatusInfo({
    required this.label,
    required this.isActive,
  });
}