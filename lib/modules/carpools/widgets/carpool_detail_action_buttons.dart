import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/route_map_screen.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import '../../../services/carpool_service.dart';
import '../../../widgets/app_buttons.dart';
import '../../inbox/chat_detail_screen.dart';
import '../helpers/carpool_detail_mapper.dart';
import '../helpers/carpool_display_helper.dart';

class CarpoolDetailActionButtons extends StatelessWidget {
  final Map<String, dynamic> carpoolView;
  final Map<String, dynamic> rawCarpool;
  final bool hasDriver;
  final bool isCurrentUserDriver;
  final bool isSubmitting;
  final VoidCallback onStartTrip;

  const CarpoolDetailActionButtons({
    super.key,
    required this.carpoolView,
    required this.rawCarpool,
    required this.hasDriver,
    required this.isCurrentUserDriver,
    required this.isSubmitting,
    required this.onStartTrip,
  });

  @override
  Widget build(BuildContext context) {
    final showStartTrip = hasDriver && isCurrentUserDriver;
    final sendIcon = SvgPicture.asset(
      'assets/icons/send1.svg',
      width: 20.sp,
      height: 20.sp,
      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
    );

    return Column(
      children: [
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
                text: showStartTrip
                    ? context.l10n.startTrip
                    : context.l10n.trackLive,
                height: 52.h,
                textColor: AppColors.white,
                icon: sendIcon,
                onPressed: showStartTrip
                    ? (isSubmitting ? null : onStartTrip)
                    : () => _openTrackLive(context),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openTrackLive(BuildContext context) async {
    final l10n = context.l10n;
    final carpoolId = rawCarpool['id']?.toString() ??
        carpoolView['id']?.toString() ??
        carpoolView['carpoolId']?.toString() ??
        '';

    if (kDebugMode) {
      debugPrint('[TrackLive] tap carpoolId=$carpoolId');
      debugPrint('[TrackLive] raw status=${rawCarpool['status']}');
      debugPrint('[TrackLive] raw activeRound=${rawCarpool['activeRound']}');
      debugPrint('[TrackLive] raw round=${rawCarpool['round']}');
      debugPrint('[TrackLive] raw currentRound=${rawCarpool['currentRound']}');
    }

    Map<String, dynamic> freshRaw = rawCarpool;
    if (carpoolId.isNotEmpty) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      final result = await CarpoolService.getCarpoolDetails(carpoolId);
      if (context.mounted) Navigator.pop(context);
      if (!context.mounted) return;

      if (result['success'] == true) {
        freshRaw = (result['data'] as Map<String, dynamic>?) ?? rawCarpool;
      }
    }

    if (kDebugMode) {
      debugPrint('[TrackLive] fresh status=${freshRaw['status']}');
      debugPrint('[TrackLive] fresh activeRound=${freshRaw['activeRound']}');
      debugPrint('[TrackLive] fresh round=${freshRaw['round']}');
      debugPrint('[TrackLive] fresh currentRound=${freshRaw['currentRound']}');
    }

    final displayStatus =
        CarpoolDisplayHelper.resolveDisplayStatus(freshRaw).label;
    final inProgress = CarpoolDetailMapper.isRoundInProgress(freshRaw);
    if (kDebugMode) {
      debugPrint('[TrackLive] displayStatus=$displayStatus inProgress=$inProgress');
    }

    if (displayStatus == 'Completed') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.cannotTrackLiveCompleted),
        ),
      );
      return;
    }

    if (!inProgress) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.cannotTrackLiveUpcoming),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RouteMapScreen(
          carpool: {'id': carpoolId},
          mode: RouteMapMode.liveTracking,
        ),
      ),
    );
  }
}
