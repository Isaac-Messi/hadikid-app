import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

class TripChecklist extends StatelessWidget {
  const TripChecklist({
    super.key,
    required this.children,
    required this.isPickupPhase,
    required this.isSubmitting,
    required this.onPickupTap,
    required this.onDropoffTap,
    required this.onUndoPickup,
    required this.onUndoDropoff,
    required this.onMarkAbsent,
  });

  final List<Map<String, dynamic>> children;
  final bool isPickupPhase;
  final bool isSubmitting;
  final ValueChanged<int> onPickupTap;
  final ValueChanged<int> onDropoffTap;
  final ValueChanged<int> onUndoPickup;
  final ValueChanged<int> onUndoDropoff;
  final void Function(BuildContext context, int index) onMarkAbsent;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: AppColors.cardShadow,
        ),
        child: Text(
          context.l10n.noChildrenInTrip,
          style: AppTextStyles.school.copyWith(color: const Color(0xFF6A7282)),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isPickupPhase)
                Container(
                  width: 22.w,
                  height: 22.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.transparent,
                    border: Border.all(color: AppColors.primary, width: 1.69.w),
                  ),
                )
              else
                SvgPicture.asset(
                  'assets/icons/flag.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF9810FA),
                    BlendMode.srcIn,
                  ),
                ),
              SizedBox(width: 8.w),
              Text(
                isPickupPhase
                    ? context.l10n.pickupChecklist
                    : context.l10n.dropoffChecklist,
                style: AppTextStyles.name,
              ),
            ],
          ),
          SizedBox(height: 16.h),
          ...children.asMap().entries.map((entry) {
            final i = entry.key;
            final child = entry.value;
            final isAbsent = child['absent'] == true;
            final isDone = isPickupPhase
                ? child['pickedUp'] == true
                : child['droppedOff'] == true;

            return GestureDetector(
              onTap: isSubmitting || isAbsent
                  ? null
                  : () => isPickupPhase ? onPickupTap(i) : onDropoffTap(i),
              child: Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: isDone
                      ? const Color(0xFFFAF5FF)
                      : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14.23.r),
                  border: Border.all(
                    color: isDone
                        ? const Color(0xFFDAB2FF)
                        : const Color(0xFFE5E7EB),
                    width: 1.w,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 25.w,
                      height: 25.w,
                      decoration: BoxDecoration(
                        color: isDone
                            ? const Color(0xFF9810FA)
                            : const Color(0xFF141414),
                        borderRadius: BorderRadius.circular(7.r),
                      ),
                      child: isDone
                          ? Icon(Icons.check, color: Colors.white, size: 18.sp)
                          : null,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child['name']?.toString() ?? context.l10n.child,
                            style: AppTextStyles.cs.copyWith(
                              color: const Color(0xFF101828),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: isAbsent
                                      ? context.l10n.absent
                                      : isDone
                                          ? (isPickupPhase
                                              ? context.l10n.onBoardCapitalized
                                              : context.l10n.droppedOff)
                                          : (isPickupPhase
                                              ? context.l10n.waitingForPickup
                                              : context.l10n.onBoardCapitalized),
                                  style: AppTextStyles.status.copyWith(
                                    color: const Color(0xFF4A5565),
                                  ),
                                ),
                                if (isPickupPhase &&
                                    !isDone &&
                                    child['unattended'] == true) ...[
                                  const TextSpan(text: ' '),
                                  TextSpan(
                                    text: context.l10n.unattended,
                                    style: AppTextStyles.cs.copyWith(
                                      color: const Color(0xFFFF0000),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isAbsent)
                      GestureDetector(
                        onTap: isSubmitting
                            ? null
                            : () {
                                if (isDone) {
                                  if (isPickupPhase) {
                                    onUndoPickup(i);
                                  } else {
                                    onUndoDropoff(i);
                                  }
                                } else {
                                  onMarkAbsent(context, i);
                                }
                              },
                        child: isDone
                            ? SvgPicture.asset(
                                'assets/icons/check1.svg',
                                width: 24.sp,
                                height: 24.sp,
                                colorFilter: const ColorFilter.mode(
                                  Color(0xFF9810FA),
                                  BlendMode.srcIn,
                                ),
                              )
                            : Container(
                                width: 24.w,
                                height: 24.w,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFF0000),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14.sp,
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
