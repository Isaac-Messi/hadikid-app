import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../modules/carpools/carpool_detail_screen.dart';

class CarpoolCard extends StatelessWidget {
  final Map<String, dynamic> carpool;

  const CarpoolCard({super.key, required this.carpool});

  @override
  Widget build(BuildContext context) {
    final data = _CarpoolCardViewData.fromMap(carpool);

    final statusColor = data.isActive
        ? const Color(0xFF007A55)
        : const Color(0xFFC10007);
    final iconColor = data.isActive
        ? const Color(0xFF009966)
        : const Color(0xFFE7000B);
    final backgroundColor = data.isActive
        ? const Color(0xFFECFDF5)
        : const Color(0xFFFEF2F2);

    return GestureDetector(
      onTap: () async {
        if (data.id.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Carpool id not found')),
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
                    color: data.isActive
                        ? const Color(0xFFD0FAE5)
                        : const Color(0xFFFFEDD4),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    data.isActive ? 'Active' : 'Pending',
                    style: AppTextStyles.status.copyWith(
                      color: data.isActive
                          ? const Color(0xFF007A55)
                          : const Color(0xFFCA3500),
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
                  data.date,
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
                  '${data.parents} parents',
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
                  '${data.children} children',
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
                    color: backgroundColor,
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
                          iconColor,
                          BlendMode.srcIn,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        data.driver,
                        style: AppTextStyles.school.copyWith(
                          color: statusColor,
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
    required this.isActive,
  });

  factory _CarpoolCardViewData.fromMap(Map<String, dynamic> c) {
    final id = c['id']?.toString() ?? c['carpoolId']?.toString() ?? '';

    final hasNestedApiData =
        c['pickup'] is Map || c['dropoff'] is Map || c['members'] is List;

    if (!hasNestedApiData) {
      return _CarpoolCardViewData(
        id: id,
        title: c['title']?.toString() ?? 'Carpool',
        date: c['date']?.toString().isNotEmpty == true
            ? c['date'].toString()
            : 'Date TBD',
        from: c['from']?.toString() ?? '',
        to: c['to']?.toString() ?? '',
        parents: _toInt(c['parents']),
        children: _toInt(c['children']),
        driver: c['driver']?.toString() ?? 'No Driver',
        isActive: _resolveIsActive(
          status: c['status']?.toString(),
          driver: c['driver']?.toString(),
        ),
      );
    }

    final pickup = c['pickup'] as Map<String, dynamic>? ?? {};
    final dropoff = c['dropoff'] as Map<String, dynamic>? ?? {};
    final repeatRule = c['repeatRule'] as Map<String, dynamic>? ?? {};
    final members = c['members'] as List<dynamic>? ?? [];

    final parents = members.length;
    var children = 0;
    String driver = 'No Driver';

    for (final member in members) {
      final memberMap = member as Map<String, dynamic>;
      final memberChildren = memberMap['children'] as List<dynamic>? ?? [];
      children += memberChildren.length;

      final role = memberMap['role']?.toString().toUpperCase();
      if (role == 'DRIVER') {
        final isMe =
            memberMap['isMe'] == true || memberMap['isCurrentUser'] == true;
        driver = isMe
            ? 'You'
            : (memberMap['user']?['name']?.toString() ??
            memberMap['name']?.toString() ??
            'Driver');
      }
    }

    if (c['driverId'] != null) {
      final driverObj = c['driver'];
      if (driverObj is Map<String, dynamic>) {
        driver = driverObj['name']?.toString() ?? driver;
      }
    }

    return _CarpoolCardViewData(
      id: id,
      title: c['title']?.toString() ?? 'Carpool',
      date: _formatDate(repeatRule),
      from: pickup['addressLine1']?.toString() ?? '',
      to: dropoff['addressLine1']?.toString() ?? '',
      parents: parents,
      children: children,
      driver: driver,
      isActive: _resolveIsActive(
        status: c['status']?.toString(),
        driver: driver,
      ),
    );
  }

  static bool _resolveIsActive({String? status, String? driver}) {
    final normalized = status?.toUpperCase();
    if (normalized == 'ACTIVE') return true;
    if (normalized == 'PENDING') return false;
    return (driver ?? '').toLowerCase() != 'no driver';
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _formatDate(Map<String, dynamic> repeatRule) {
    final timeOfDay = repeatRule['timeOfDay']?.toString() ?? '';
    final startDateRaw = repeatRule['startDate']?.toString() ?? '';

    if (startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw);
      if (parsed != null) {
        final uiDate =
            '${parsed.month.toString().padLeft(2, '0')}/${parsed.day.toString().padLeft(2, '0')}/${parsed.year}';
        return timeOfDay.isNotEmpty ? '$uiDate • $timeOfDay' : uiDate;
      }
    }

    if (timeOfDay.isNotEmpty) return timeOfDay;
    return 'Date TBD';
  }
}