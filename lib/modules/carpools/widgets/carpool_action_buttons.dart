import 'package:carpooling/core/l10n_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/app_storage.dart';
import '../../../services/profile_service.dart';
import '../../../theme/app_text_styles.dart';
import '../../inbox/chat_detail_screen.dart';
import '../route_map_screen.dart';

enum CarpoolActionButtonMode {
  tripInProgress, // Map + Call + Message
  routeMap,       // Call + Message + Share
}

class CarpoolActionButtons extends StatelessWidget {
  final Map<String, dynamic> carpool;
  final CarpoolActionButtonMode mode;

  const CarpoolActionButtons({
    super.key,
    required this.carpool,
    this.mode = CarpoolActionButtonMode.tripInProgress,
  });

  @override
  Widget build(BuildContext context) {
    if (mode == CarpoolActionButtonMode.routeMap) {
      return Row(
        children: [
          Expanded(child: _callButton(context)),
          SizedBox(width: 12.w),
          Expanded(child: _messageButton(context)),
          SizedBox(width: 12.w),
          Expanded(child: _shareButton(context)),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: _mapButton(context)),
        SizedBox(width: 12.w),
        Expanded(child: _callButton(context)),
        SizedBox(width: 12.w),
        Expanded(child: _messageButton(context)),
      ],
    );
  }

  Widget _mapButton(BuildContext context) {
    return _actionBtn(
      svgPath: 'assets/icons/location.svg',
      label: context.l10n.map,
      backgroundColor: const Color(0xFFFAF5FF),
      borderColor: const Color(0xFF8200DB),
      iconColor: const Color(0xFF8200DB),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RouteMapScreen(carpool: carpool),
        ),
      ),
    );
  }

  Widget _callButton(BuildContext context) {
    return _actionBtn(
      svgPath: 'assets/icons/phone_outlined.svg',
      label: context.l10n.call,
      iconColor: const Color(0xFF007A55),
      backgroundColor: const Color(0xFFECFDF5),
      borderColor: const Color(0xFF007A55),
      onTap: () => _callDriver(context),
    );
  }

  Future<void> _callDriver(BuildContext context) async {
    String? phone = carpool['driver_phone']?.toString().trim();

    // carpool map-এ phone না থাকলে profile API থেকে নিন
    if (phone == null || phone.isEmpty) {
      final driverUserId =
      int.tryParse(carpool['driver_user_id']?.toString() ?? '');

      if (driverUserId != null) {
        final result = await ProfileService.getUserProfile(driverUserId);
        if (result['success'] == true) {
          final data = result['data'] as Map<String, dynamic>? ?? {};
          phone = data['publicPhone']?.toString() ??
              data['phone']?.toString();
        }
      }
    }

    if (phone == null || phone.trim().isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.driverPhoneNotAvailable)),
      );
      return;
    }

    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleaned);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
      return;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.couldNotOpenPhoneDialer)),
    );
  }


  Widget _messageButton(BuildContext context) {
    return _actionBtn(
      svgPath: 'assets/icons/chat.svg',
      label: context.l10n.message,
      backgroundColor: const Color(0xFFEFF6FF),
      iconColor: const Color(0xFF66B2A3),
      borderColor: const Color(0xFF66B2A3),
      onTap: () => _openChat(context),
    );
  }

  Future<void> _openChat(BuildContext context) async {
    final conversationId = carpool['conversationId']?.toString();

    if (conversationId == null || conversationId.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.chatNotAvailable)),
      );
      return;
    }

    final myUserId = await AppStorage.getUserId();

    if (!context.mounted) return;

    final l10n = context.l10n;
    final chatName = carpool['title']?.toString() ?? l10n.carpoolChat;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          chatName: chatName,
          conversationId: conversationId,
          myUserId: myUserId,
          chatData: {
            'id': conversationId,
            'name': chatName,
            'image': carpool['driver_avatar']?.toString() ?? '',
          },
        ),
      ),
    );
  }

  Widget _shareButton(BuildContext context) {
    return _actionBtn(
      svgPath: 'assets/icons/share.svg',
      label: context.l10n.share,
      backgroundColor: const Color(0xFFFAF5FF),
      borderColor: const Color(0xFF8200DB),
      iconColor: const Color(0xFF8200DB),
      onTap: () => _shareTrip(context),
    );
  }

  Future<void> _shareTrip(BuildContext context) async {
    final l10n = context.l10n;
    final title = carpool['title']?.toString() ?? l10n.carpoolTrip;
    final driver = carpool['driver']?.toString() ?? l10n.driver;
    final id = carpool['carpoolId']?.toString() ??
        carpool['id']?.toString() ??
        '';
    if (id.isEmpty) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.carpoolIdNotFound)),
      );
      return;
    }
    final deepLink = 'hadikid://carpool/$id';
    final shareText =
        '${l10n.shareTrackCarpool(title)}\n'
        '${l10n.driverLabel(driver)}\n\n'
        '${l10n.openInHadikid}\n'
        '$deepLink';
    await Share.share(shareText, subject: title);
  }

  Widget _actionBtn({
    String? svgPath,
    IconData? icon,
    required String label,
    required Color backgroundColor,
    required Color borderColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: borderColor, width: 1.5.w),
          borderRadius: BorderRadius.circular(14.23.r),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (svgPath != null)
              SvgPicture.asset(
                svgPath,
                width: 20.sp,
                height: 20.sp,
                colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
              )
            else
              Icon(icon, size: 20.sp, color: iconColor),
            SizedBox(height: 8.h),
            Text(
              label,
              style: AppTextStyles.displaySmall.copyWith(color: iconColor),
            ),
          ],
        ),
      ),
    );
  }
}