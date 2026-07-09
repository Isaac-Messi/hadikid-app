import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/helpers/carpool_l10n_helper.dart';
import 'package:carpooling/modules/carpools/route_map_screen.dart';
import 'package:carpooling/modules/carpools/widgets/user_avatar.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import '../../../widgets/app_buttons.dart';
import '../helpers/carpool_detail_mapper.dart';

class CarpoolDetailHeader extends StatelessWidget {
  final Map<String, dynamic> carpoolView;

  const CarpoolDetailHeader({super.key, required this.carpoolView});

  @override
  Widget build(BuildContext context) {
    final statusLabel = carpoolView['status']?.toString() ?? 'Upcoming';
    final isActiveStyle = carpoolView['statusIsActive'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                carpoolView['title'] ?? '',
                style: AppTextStyles.heading,
              ),
            ),
            SizedBox(width: 10.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: isActiveStyle
                    ? const Color(0xFFD0FAE5)
                    : const Color(0xFFFFEDD4),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                CarpoolL10nHelper.displayStatus(context.l10n, statusLabel),
                style: AppTextStyles.status.copyWith(
                  color: isActiveStyle
                      ? AppColors.primary
                      : const Color(0xFFCA3500),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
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
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                carpoolView['date'] ?? context.l10n.noDate,
                style: AppTextStyles.school.copyWith(
                  color: const Color(0xFF4A5565),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class CarpoolDetailNoDriverAlert extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onBecomeDriver;

  const CarpoolDetailNoDriverAlert({
    super.key,
    required this.isSubmitting,
    required this.onBecomeDriver,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(17.5.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14.23.r),
        border: Border.all(color: const Color(0xFFFFC9C9), width: 1.24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/warning.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFE7000B),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 12.w),
              Text(
                context.l10n.noDriverAssigned,
                style: AppTextStyles.display.copyWith(
                  color: const Color(0xFF82181A),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Padding(
            padding: EdgeInsets.only(left: 32.5.w),
            child: Text(
              context.l10n.carpoolNeedsDriver,
              style: AppTextStyles.school.copyWith(
                color: const Color(0xFFC10007),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Padding(
            padding: EdgeInsets.only(left: 32.5.w),
            child: SizedBox(
              width: 182.w,
              height: 35.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE7000B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.16.r),
                  ),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 7.h),
                ),
                onPressed: isSubmitting ? null : onBecomeDriver,
                child: Text(
                  context.l10n.becomeADriver,
                  style: AppTextStyles.mark.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CarpoolDetailDriverBanner extends StatelessWidget {
  final Map<String, dynamic> carpoolView;
  final Map<String, dynamic> driverData;
  final bool isCurrentUserDriver;
  final bool isSubmitting;
  final VoidCallback onDriverTap;
  final VoidCallback onResignFromDriving;

  const CarpoolDetailDriverBanner({
    super.key,
    required this.carpoolView,
    required this.driverData,
    required this.isCurrentUserDriver,
    required this.isSubmitting,
    required this.onDriverTap,
    required this.onResignFromDriving,
  });

  @override
  Widget build(BuildContext context) {
    final driverName = driverData['name']?.toString() ?? 'Driver';

    return Column(
      children: [
        GestureDetector(
          onTap: onDriverTap,
          child: Container(
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.26.r),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDBEAFE), width: 2),
                  ),
                  child: UserAvatar(
                    userId: CarpoolDetailMapper.memberUserId(driverData),
                    imageUrl: driverData['avatar']?.toString(),
                    fallbackName:
                        driverData['rawName']?.toString() ?? driverName,
                    radius: 29.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CarpoolL10nHelper.displayDriver(
                          context.l10n,
                          driverName,
                        ),
                        style: AppTextStyles.social,
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        carpoolView['date'] ?? '',
                        style: AppTextStyles.school.copyWith(
                          color: const Color(0xFF4A5565),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: const Color(0x1A66B2A3),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    context.l10n.driver,
                    style: AppTextStyles.status.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (isCurrentUserDriver) ...[
          SizedBox(height: 20.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14.23.r),
              border: Border.all(color: const Color(0xFFA4F4CF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/car.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                        AppColors.primary,
                        BlendMode.srcIn,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      context.l10n.youAreTheDriver,
                      style: AppTextStyles.social.copyWith(
                        color: const Color(0xFF004F3B),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Padding(
                  padding: EdgeInsets.only(left: 32.5.w),
                  child: Text(
                    context.l10n.volunteeredAsDriver,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF007A55),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                Padding(
                  padding: EdgeInsets.only(left: 32.5.w),
                  child: SizedBox(
                    width: 182.w,
                    height: 39.h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.16.r),
                        ),
                        elevation: 0,
                        side: BorderSide(
                          color: AppColors.primary,
                          width: 1.24.r,
                        ),
                      ),
                      onPressed: isSubmitting ? null : onResignFromDriving,
                      child: Text(
                        context.l10n.removeDriverRole,
                        style: AppTextStyles.medium.copyWith(
                          fontSize: 14.sp,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class CarpoolDetailRouteSection extends StatelessWidget {
  final Map<String, dynamic> carpoolView;

  const CarpoolDetailRouteSection({super.key, required this.carpoolView});

  @override
  Widget build(BuildContext context) {
    final pickupAddress = carpoolView['from'] ?? context.l10n.noPickupAddress;
    final destinationAddress =
        carpoolView['to'] ?? context.l10n.noDestinationAddress;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.route, style: AppTextStyles.message),
          SizedBox(height: 16.h),
          Row(
            children: [
              Container(
                width: 33.w,
                height: 33.w,
                padding: EdgeInsets.all(8.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFD0FAE5),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/location.svg',
                    width: 16.sp,
                    height: 16.sp,
                    colorFilter: const ColorFilter.mode(
                      AppColors.primary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.pickup,
                      style: AppTextStyles.mark.copyWith(
                        fontSize: 16,
                        color: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      pickupAddress,
                      style: AppTextStyles.school
                          .copyWith(color: const Color(0xFF4A5565)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: 17.w, top: 4.h, bottom: 4.h),
            child: Column(
              children: List.generate(
                2,
                (i) => Container(
                  width: 2,
                  height: 5.h,
                  margin: EdgeInsets.only(bottom: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 33.w,
                height: 33.w,
                padding: EdgeInsets.all(8.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE2E2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/location.svg',
                    width: 16.sp,
                    height: 16.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFFE7000B),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.destination,
                      style: AppTextStyles.mark.copyWith(
                        fontSize: 16,
                        color: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      destinationAddress,
                      style: AppTextStyles.school
                          .copyWith(color: const Color(0xFF4A5565)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          PrimaryButton(
            text: context.l10n.viewOnMap,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RouteMapScreen(
                  carpool: carpoolView,
                  mode: RouteMapMode.staticRoute,
                ),
              ),
            ),
            icon: SvgPicture.asset(
              'assets/icons/send1.svg',
              width: 20.sp,
              height: 20.sp,
              colorFilter:
                  const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
          ),
        ],
      ),
    );
  }
}

class CarpoolDetailNotesSection extends StatelessWidget {
  final Map<String, dynamic> carpoolView;

  const CarpoolDetailNotesSection({super.key, required this.carpoolView});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.notes, style: AppTextStyles.message),
          SizedBox(height: 8.13.h),
          Text(
            carpoolView['notes']?.isNotEmpty == true
                ? carpoolView['notes']
                : context.l10n.defaultCarpoolNotes,
            style: AppTextStyles.school.copyWith(
              color: const Color(0xFF4A5565),
            ),
          ),
        ],
      ),
    );
  }
}
