import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../../widgets/app_buttons.dart';

class ReadyToStartErrorState extends StatelessWidget {
  const ReadyToStartErrorState({
    super.key,
    required this.errorMessage,
    required this.onRetry,
  });

  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              errorMessage == 'Carpool not found'
                  ? l10n.carpoolNotFound
                  : (errorMessage == 'Something went wrong'
                      ? l10n.somethingWentWrong
                      : (errorMessage ?? l10n.somethingWentWrong)),
              textAlign: TextAlign.center,
              style: AppTextStyles.medium.copyWith(
                color: const Color(0xFF4A5565),
              ),
            ),
            SizedBox(height: 16.h),
            PrimaryButton(
              text: l10n.retry,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

class ReadyToStartHeaderCard extends StatelessWidget {
  const ReadyToStartHeaderCard({
    super.key,
    required this.title,
    required this.date,
  });

  final String title;
  final String date;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.38.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF155DFC), Color(0xFF9810FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.26.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title == 'Carpool Trip' ? l10n.carpoolTrip : title,
            style: AppTextStyles.heading.copyWith(color: Colors.white),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/clock.svg',
                width: 16.sp,
                height: 16.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFDBEAFE),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  date == 'Date & Time TBD' ? l10n.dateTimeTbd : date,
                  style: AppTextStyles.medium.copyWith(
                    color: const Color(0xFFDBEAFE),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ReadyToStartBeforeCard extends StatelessWidget {
  const ReadyToStartBeforeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Container(
      padding: EdgeInsets.all(24.38.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14.23.r),
        border: Border.all(color: const Color(0xFFFEE685)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/info_outline.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFE17100),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                l10n.beforeStarting,
                style: AppTextStyles.head.copyWith(
                  color: const Color(0xFF7B3306),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          ...[
            l10n.checklistVehicleReady,
            l10n.checklistSeatBelts,
            l10n.checklistPhoneCharged,
            l10n.checklistRoutePlanned,
          ].map(
            (item) => Padding(
              padding: EdgeInsets.only(bottom: 4.h),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/tick.svg',
                    width: 20.sp,
                    height: 20.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF973C00),
                      BlendMode.srcIn,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    item,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF973C00),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

void showReadyToStartDialog({
  required BuildContext context,
  required VoidCallback onConfirm,
}) {
  final l10n = context.l10n;

  showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (dialogContext) => Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32.r,
              backgroundColor: const Color(0xFFD0FAE5),
              child: SvgPicture.asset(
                'assets/icons/arrow_send.svg',
                width: 32.sp,
                height: 32.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF2A8D79),
                  BlendMode.srcIn,
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Text(l10n.readyToStartQuestion, style: AppTextStyles.tagline),
            SizedBox(height: 12.h),
            Text(
              l10n.readyToStartMessage,
              textAlign: TextAlign.center,
              style: AppTextStyles.medium.copyWith(
                color: const Color(0xFF4A5565),
              ),
            ),
            SizedBox(height: 26.h),
            Row(
              children: [
                Expanded(
                  child: OutlineButton2(
                    text: l10n.cancel,
                    backgroundColor: const Color(0xFFE5E7EB),
                    height: 44.h,
                    textColor: const Color(0xFF364153),
                    onPressed: () => Navigator.pop(dialogContext),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: PrimaryButton(
                    text: l10n.startTrip,
                    textColor: Colors.white,
                    height: 44.h,
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      onConfirm();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
