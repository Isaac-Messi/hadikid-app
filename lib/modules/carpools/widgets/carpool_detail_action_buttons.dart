import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/route_map_screen.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import '../../../widgets/app_buttons.dart';
import '../../inbox/chat_detail_screen.dart';

class CarpoolDetailActionButtons extends StatelessWidget {
  final Map<String, dynamic> carpoolView;
  final bool hasDriver;
  final bool isCurrentUserDriver;
  final bool isSubmitting;
  final VoidCallback onStartTrip;

  const CarpoolDetailActionButtons({
    super.key,
    required this.carpoolView,
    required this.hasDriver,
    required this.isCurrentUserDriver,
    required this.isSubmitting,
    required this.onStartTrip,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (hasDriver && isCurrentUserDriver) ...[
          PrimaryButton(
            text: context.l10n.startTrip,
            height: 52.h,
            icon: SvgPicture.asset(
              'assets/icons/send1.svg',
              width: 20.sp,
              height: 20.sp,
              colorFilter:
                  const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
            onPressed: isSubmitting ? null : onStartTrip,
          ),
          SizedBox(height: 12.h),
        ],
        Row(
          children: [
            Expanded(
              child: OutlineButton2(
                text: context.l10n.chat,
                height: 52.h,
                borderColor: AppColors.primary,
                textColor: AppColors.primary,
                icon: SvgPicture.asset(
                  'assets/icons/chat.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    AppColors.primary,
                    BlendMode.srcIn,
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetailScreen(
                      chatName:
                          carpoolView['title'] ?? context.l10n.carpoolChat,
                      conversationId:
                          carpoolView['conversationId']?.toString(),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: PrimaryButton(
                text: context.l10n.trackLive,
                height: 52.h,
                textColor: AppColors.white,
                icon: SvgPicture.asset(
                  'assets/icons/send1.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    AppColors.white,
                    BlendMode.srcIn,
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RouteMapScreen(carpool: carpoolView),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
