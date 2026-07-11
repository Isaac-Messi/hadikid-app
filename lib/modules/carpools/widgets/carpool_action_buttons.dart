import 'dart:async';

import 'package:carpooling/core/l10n_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/deep_link_helper.dart';
import '../../../core/app_storage.dart';
import '../../../core/phone_launcher_helper.dart';
import '../../../services/carpool_service.dart';
import '../../../services/profile_service.dart';
import '../../../theme/app_text_styles.dart';
import '../../inbox/chat_detail_screen.dart';
import '../helpers/carpool_detail_mapper.dart';
import '../helpers/carpool_invite_helper.dart';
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
      onTap: () {
        if (mode == CarpoolActionButtonMode.routeMap) {
          _showRouteMapMemberCallOptions(context);
        } else {
          _showTripMemberCallOptions(context);
        }
      },
    );
  }

  Future<void> _showRouteMapMemberCallOptions(BuildContext context) async {
    final l10n = context.l10n;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final options = await _resolveRouteMapMemberCallOptions();

    if (context.mounted) Navigator.pop(context);
    if (!context.mounted) return;

    final sheetOptions = <_CallOption>[
      ...options,
      _CallOption(
        label: l10n.emergencyUniversal,
        phone: '112',
        isEmergency: true,
      ),
    ];

    _presentCallOptionsSheet(
      context,
      options: sheetOptions,
    );
  }

  Future<void> _showTripMemberCallOptions(BuildContext context) async {
    final l10n = context.l10n;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final options = await _resolveTripMemberCallOptions();

    if (context.mounted) Navigator.pop(context);
    if (!context.mounted) return;

    if (options.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noMembersFound)),
      );
      return;
    }

    _presentCallOptionsSheet(context, options: options);
  }

  Future<List<_CallOption>> _resolveRouteMapMemberCallOptions() async {
    final members = await _loadCarpoolMembers();
    final myUserId = await AppStorage.getUserId();
    final options = <_CallOption>[];

    for (final member in members) {
      if (!CarpoolInviteHelper.isActiveCarpoolMember(member)) continue;

      final user = member['user'] as Map<String, dynamic>? ?? {};
      final userId =
          user['id']?.toString() ?? member['userId']?.toString() ?? '';
      if (userId.isEmpty) continue;
      if (myUserId != null && myUserId.isNotEmpty && userId == myUserId) {
        continue;
      }

      final name = user['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;

      final phone = await _resolveMemberPhone(user, userId);
      options.add(
        _CallOption(
          label: name,
          phone: phone ?? '',
          isEmergency: false,
        ),
      );
    }

    return options;
  }

  Future<List<_CallOption>> _resolveTripMemberCallOptions() async {
    final members = await _loadCarpoolMembers();
    final driverId = _resolveDriverId(members);
    final options = <_CallOption>[];

    for (final member in members) {
      if (!CarpoolInviteHelper.isActiveCarpoolMember(member)) continue;

      final user = member['user'] as Map<String, dynamic>? ?? {};
      final userId =
          user['id']?.toString() ?? member['userId']?.toString() ?? '';
      if (userId.isEmpty) continue;

      final role = member['role']?.toString().toUpperCase() ?? '';
      if (role == 'DRIVER' || userId == driverId) continue;

      final name = user['name']?.toString().trim() ?? '';
      if (name.isEmpty) continue;

      final phone = await _resolveMemberPhone(user, userId);
      options.add(
        _CallOption(
          label: name,
          phone: phone ?? '',
          isEmergency: false,
        ),
      );
    }

    return options;
  }

  Future<List<Map<String, dynamic>>> _loadCarpoolMembers() async {
    final rawMembers = carpool['members'] as List<dynamic>?;
    if (rawMembers != null && rawMembers.isNotEmpty) {
      return rawMembers
          .whereType<Map>()
          .map((member) => Map<String, dynamic>.from(member))
          .toList();
    }

    final carpoolId =
        carpool['carpoolId']?.toString() ?? carpool['id']?.toString() ?? '';
    if (carpoolId.isEmpty) return [];

    final result = await CarpoolService.getCarpoolDetails(carpoolId);
    if (result['success'] != true) return [];

    final data = result['data'] as Map<String, dynamic>? ?? {};
    return (data['members'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((member) => Map<String, dynamic>.from(member))
        .toList();
  }

  String? _resolveDriverId(List<Map<String, dynamic>> members) {
    final fromCarpool = carpool['driver_user_id']?.toString() ??
        carpool['driverId']?.toString();
    if (fromCarpool != null && fromCarpool.isNotEmpty) return fromCarpool;

    for (final member in members) {
      if (member['role']?.toString().toUpperCase() != 'DRIVER') continue;
      final user = member['user'] as Map<String, dynamic>? ?? {};
      return user['id']?.toString() ?? member['userId']?.toString();
    }
    return null;
  }

  Future<String?> _resolveMemberPhone(
    Map<String, dynamic> user,
    String userId,
  ) async {
    var phone =
        user['publicPhone']?.toString() ?? user['phone']?.toString();
    phone = phone?.trim();
    if (phone != null && phone.isNotEmpty) return phone;

    final id = int.tryParse(userId);
    if (id == null) return null;

    final result = await ProfileService.getUserProfile(id);
    if (result['success'] != true) return null;

    final data = result['data'] as Map<String, dynamic>? ?? {};
    phone = data['publicPhone']?.toString() ?? data['phone']?.toString();
    phone = phone?.trim();
    if (phone == null || phone.isEmpty) return null;
    return phone;
  }

  void _presentCallOptionsSheet(
    BuildContext context, {
    required List<_CallOption> options,
  }) {
    final l10n = context.l10n;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(l10n.call, style: AppTextStyles.heading),
                SizedBox(height: 4.h),
                Text(
                  l10n.selectContactToCall,
                  style: AppTextStyles.school.copyWith(
                    color: const Color(0xFF6A7282),
                  ),
                ),
                SizedBox(height: 16.h),
                ...List.generate(options.length, (index) {
                  final option = options[index];
                  final phoneColor = option.isEmergency
                      ? const Color(0xFFDC2626)
                      : const Color(0xFF007A55);
                  final bgColor = option.isEmergency
                      ? const Color(0xFFFEE2E2)
                      : const Color(0xFFECFDF5);

                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < options.length - 1 ? 8.h : 0,
                    ),
                    child: Material(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14.r),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14.r),
                        onTap: () async {
                          final phone = option.phone;
                          final isEmergency = option.isEmergency;

                          Navigator.pop(sheetContext);

                          // Opening the dialer while the sheet is still closing can
                          // bounce straight back to this app on some Android devices.
                          await Future<void>.delayed(
                            const Duration(milliseconds: 300),
                          );

                          if (!context.mounted) return;

                          if (phone.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEmergency
                                      ? l10n.couldNotOpenPhoneDialer
                                      : l10n.phoneNumberNotAvailable,
                                ),
                              ),
                            );
                            return;
                          }

                          await _dialPhone(context, phone);
                        },
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 14.h,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 40.w,
                                height: 40.w,
                                decoration: BoxDecoration(
                                  color: bgColor,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: SvgPicture.asset(
                                  'assets/icons/phone_outlined.svg',
                                  width: 20.sp,
                                  height: 20.sp,
                                  colorFilter: ColorFilter.mode(
                                    phoneColor,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      option.label,
                                      style: AppTextStyles.name.copyWith(
                                        color: const Color(0xFF101828),
                                      ),
                                    ),
                                    if (option.phone.isNotEmpty) ...[
                                      SizedBox(height: 2.h),
                                      Text(
                                        option.phone,
                                        style: AppTextStyles.medium.copyWith(
                                          color: phoneColor,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: 20.sp,
                                color: const Color(0xFF99A1AF),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<String?> _resolveDriverPhone() async {
    String? phone = carpool['driver_phone']?.toString().trim();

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

    phone = phone?.trim();
    if (phone == null || phone.isEmpty) return null;
    return phone;
  }

  Future<void> _dialPhone(BuildContext context, String phone) async {
    final launched = await PhoneLauncherHelper.dial(phone);
    if (launched) return;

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
    final driver = CarpoolDetailMapper.resolveDriverName(
      carpool,
      fallback: l10n.driver,
    );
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
    final shareLink = DeepLinkHelper.carpoolShareLink(id);
    final shareText =
        '${l10n.shareTrackCarpool(title)}\n'
        '${l10n.driverLabel(driver)}\n\n'
        '${l10n.openInHadikid}\n'
        '$shareLink';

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

class _CallOption {
  final String label;
  final String phone;
  final bool isEmergency;

  const _CallOption({
    required this.label,
    required this.phone,
    required this.isEmergency,
  });
}