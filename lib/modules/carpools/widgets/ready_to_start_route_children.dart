import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../helpers/carpool_l10n_helper.dart';

class ReadyToStartRouteCard extends StatelessWidget {
  const ReadyToStartRouteCard({
    super.key,
    required this.pickupAddress,
    required this.destinationAddress,
  });

  final String pickupAddress;
  final String destinationAddress;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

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
          Text(l10n.route, style: AppTextStyles.message),
          SizedBox(height: 16.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                      l10n.pickup,
                      style: AppTextStyles.mark.copyWith(
                        color: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      pickupAddress == 'No pickup address'
                          ? l10n.noPickupAddress
                          : pickupAddress,
                      style: AppTextStyles.school.copyWith(
                        color: const Color(0xFF4A5565),
                      ),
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
                3,
                (_) => Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                      l10n.destination,
                      style: AppTextStyles.mark.copyWith(
                        color: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      destinationAddress == 'No destination address'
                          ? l10n.noDestinationAddress
                          : destinationAddress,
                      style: AppTextStyles.school.copyWith(
                        color: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ReadyToStartChildrenList extends StatelessWidget {
  const ReadyToStartChildrenList({
    super.key,
    required this.children,
  });

  final List<Map<String, dynamic>> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(24.38.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.23.r),
          boxShadow: AppColors.cardShadow,
        ),
        child: Text(
          context.l10n.noChildrenForCarpool,
          style: AppTextStyles.school.copyWith(color: const Color(0xFF6A7282)),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.38.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/carpool_outlined.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF101828),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                context.l10n.childrenCount(children.length),
                style: AppTextStyles.name.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          ...children.map((child) => _ReadyToStartChildTile(child: child)),
        ],
      ),
    );
  }
}

class _ReadyToStartChildTile extends StatelessWidget {
  const _ReadyToStartChildTile({required this.child});

  final Map<String, dynamic> child;

  @override
  Widget build(BuildContext context) {
    final name = child['name']?.toString() ?? context.l10n.child;
    final status = child['status']?.toString() ?? 'Waiting';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final isAbsent = status.toLowerCase() == 'absent';
    final isReady = status.toLowerCase() == 'ready';

    final badgeColor = isAbsent
        ? const Color(0xFFFFE2E2)
        : isReady
            ? const Color(0xFFD0FAE5)
            : const Color(0xFFE5E7EB);
    final badgeTextColor = isAbsent
        ? const Color(0xFFE7000B)
        : isReady
            ? const Color(0xFF2A8D79)
            : const Color(0xFF364153);

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10.16.r),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20.r,
            backgroundColor: const Color(0xFFDBEAFE),
            child: Text(
              initial,
              style: AppTextStyles.cs.copyWith(color: AppColors.primary),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              name,
              style: AppTextStyles.display.copyWith(
                color: const Color(0xFF101828),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              CarpoolL10nHelper.displayChildStatus(context.l10n, status),
              style: AppTextStyles.time.copyWith(color: badgeTextColor),
            ),
          ),
        ],
      ),
    );
  }
}
