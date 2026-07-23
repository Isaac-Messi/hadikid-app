import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class TripInProgressHeader extends StatelessWidget {
  const TripInProgressHeader({
    super.key,
    required this.title,
    required this.isPickupPhase,
    required this.progressCount,
    required this.totalChildren,
    required this.etaText,
    required this.remainingText,
    required this.onBack,
  });

  final String title;
  final bool isPickupPhase;
  final int progressCount;
  final int totalChildren;
  final String etaText;
  final String remainingText;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final topInset = MediaQuery.paddingOf(context).top;

    return Column(
      children: [
        ColoredBox(
          color: Colors.white,
          child: SizedBox(height: topInset, width: double.infinity),
        ),
        Container(
          padding: EdgeInsets.only(top: 16.h, bottom: 24.h),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF66B2A3), Color(0xFF2A8D79)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: onBack,
                      child: Container(
                        padding: EdgeInsets.all(10.w),
                        decoration: const BoxDecoration(
                          color: Color(0x33FFFFFF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_back,
                          size: 20.sp,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8.w,
                                height: 8.w,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                l10n.tripInProgress,
                                style: AppTextStyles.action.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            title,
                            style: AppTextStyles.heading.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Row(
                  children: [
                    Expanded(
                      child: _TripStatItem(
                        value: '$progressCount/$totalChildren',
                        label: isPickupPhase ? l10n.pickedUp : l10n.droppedOff,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _TripStatItem(value: etaText, label: l10n.eta),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: _TripStatItem(
                        value: remainingText,
                        label: l10n.remaining,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TripStatItem extends StatelessWidget {
  const _TripStatItem({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(14.23.r),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.heading.copyWith(color: Colors.white),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: AppTextStyles.time.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
