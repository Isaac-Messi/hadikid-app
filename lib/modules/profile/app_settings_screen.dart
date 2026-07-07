import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_settings.dart';
import '../../core/app_storage.dart';
import '../../data/app_data.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../widgets/logout_button.dart';


class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  bool _isDeletingAccount = false;
  final AppSettings _settings = AppSettings.instance;

  @override
  void initState() {
    super.initState();
    _settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    AppData().fetchInitialCount();
    if (mounted) setState(() {});
  }

  String _languageLabel(BuildContext context) =>
      _settings.languageCode == 'tr'
          ? context.l10n.languageTurkish
          : context.l10n.languageEnglish;

  String _mapTypeLabel(BuildContext context) =>
      _settings.mapType == 'satellite'
          ? context.l10n.mapTypeSatellite
          : context.l10n.mapTypeStandard;

  String _gpsAccuracyLabel(BuildContext context) =>
      _settings.gpsAccuracy == 'low'
          ? context.l10n.gpsAccuracyLow
          : context.l10n.gpsAccuracyHigh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor:const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor:const Color(0xFFF9FAFB),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leadingWidth: 72.w,
        titleSpacing: 8.w,
        leading: Padding(
          padding: EdgeInsets.only(left: 24.w),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle),
              child: Icon( Icons.arrow_back, size: 22.sp,
                color: const Color(0xFF364153))))),

        title: Text(l10n.appSettings,
          style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
        ),
      ),

        body: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Notifications
            _buildSection(
              svgIconPath: 'assets/icons/notification_outlined.svg',
              iconColor: const Color(0xFF66B2A3),
              title: l10n.notifications,
              children: [
                _toggleItem('assets/icons/notification_outlined.svg', l10n.pushNotifications, _settings.pushNotifications,
                        (v) => _settings.setPushNotifications(v)),
                _toggleItem('assets/icons/chat.svg', l10n.chatNotifications, _settings.chatNotifications,
                        (v) => _settings.setChatNotifications(v)),
                _toggleItem('assets/icons/clock.svg', l10n.rideReminders, _settings.rideReminders,
                        (v) => _settings.setRideReminders(v)),
                _toggleItem('assets/icons/volume.svg', l10n.soundAndVibration, _settings.soundVibration,
                        (v) => _settings.setSoundVibration(v)),
              ],
            ).animate().fadeIn(delay: 100.ms, duration: 300.ms),

            SizedBox(height: 24.h),

            // Appearance
            _buildSection(
              svgIconPath: 'assets/icons/wb_sunny_outlined.svg',
              iconColor: const Color(0xFFE17100),
              title: l10n.appearance,
              children: [
                _arrowItem('assets/icons/language.svg', l10n.language, _languageLabel(context), () {
                  _settings.toggleLanguage();
                }),
              ],
            ).animate().fadeIn(delay: 150.ms, duration: 300.ms),

            SizedBox(height: 24.h),

            // Live Tracking
            _buildSection(
              iconColor: Colors.transparent,
              title: l10n.liveTracking,
              titleColor: const Color(0xFF0C0C0C),
              titleBg: const Color(0xFFC8EBE4),
              children: [
                SizedBox(height: 24.h),
                _toggleItem(null, l10n.childPickupDropoff,
                    labelColor:const Color(0xFF0C0C0C),
                    _settings.childPickupDropoff,
                        (v) => _settings.setChildPickupDropoff(v)),
              ],
            ).animate().fadeIn(delay: 200.ms, duration: 300.ms),

            SizedBox(height: 24.h),

            // Map Preferences
            _buildSection(
              svgIconPath: 'assets/icons/map_outlined.svg',
              iconColor:const Color(0xFF009966),
              title: l10n.mapPreferences,
              children: [
                _arrowItem('assets/icons/map_outlined.svg', l10n.defaultMapType, _mapTypeLabel(context), () {
                  _settings.toggleMapType();
                }),
                _arrowItem('assets/icons/gps_fixed.svg', l10n.gpsAccuracy, _gpsAccuracyLabel(context), () {
                  _settings.toggleGpsAccuracy();
                }),
              ],
            ).animate().fadeIn(delay: 250.ms, duration: 300.ms),

            SizedBox(height: 24.h),

            // Account
            _buildSection(
              iconColor: Colors.transparent,
              title: l10n.account,
              children: [
               const LogoutButton(backgroundColor: Color(0xFFFFFBEB)),
                SizedBox(height: 8.h),
                _buildDeleteBtn(),
              ],
            ).animate().fadeIn(delay: 300.ms, duration: 300.ms),


            SizedBox(height: 20.h),
          ],
        ),
      ),
    ),
    ],),
    );
  }

  Widget _buildSection({
    String? svgIconPath,
    required Color iconColor,
    required String title,
    required List<Widget> children,
    Color? titleColor,
    Color? titleBg,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow:const [
          // First Shadow
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 1.02),
            blurRadius: 2.03,
            spreadRadius: -1.02),
          // Second Shadow
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 1.02),
            blurRadius: 3.05,
            spreadRadius: 0),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section header
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 20.h, bottom: 12.h),
            decoration: BoxDecoration(
              color: titleBg ?? Colors.transparent,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
              ),
            ),
            child: Row(
              children: [
                if (svgIconPath != null && svgIconPath.isNotEmpty) ...[
                  SvgPicture.asset( svgIconPath, width: 22.sp, height: 22.sp,
                    colorFilter: ColorFilter.mode( iconColor, BlendMode.srcIn)),
                  SizedBox(width: 8.13.w),
                ],
                Text( title,
                  style: AppTextStyles.tagline),
              ],
            ),
          ),

          // Section body
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }

  Widget _toggleItem(
      String? svgIconPath,
      String label,
      bool value,
      ValueChanged<bool> onChanged, {
        Color? labelColor,
      }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 4.h),
      child: Row(
        children: [
          if (svgIconPath != null && svgIconPath.isNotEmpty) ...[
            SvgPicture.asset( svgIconPath, width: 22.sp, height: 22.sp,
              colorFilter: const ColorFilter.mode( Color(0xFF99A1AF), BlendMode.srcIn)),
            SizedBox(width: 12.w),
          ],
          Expanded(child: Text(label, style: AppTextStyles.display.copyWith(color: labelColor ?? const Color(0xFF101828)))),

          GestureDetector(
            onTap: () {
              onChanged(!value);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44.w,
              height: 22.h,
              padding: EdgeInsets.symmetric(horizontal: 2.w),
              decoration: BoxDecoration(
                border: Border.all(
                  color: value ? AppColors.primary : const Color(0xFF8A8A8A),
                  width: .5),
                borderRadius: BorderRadius.circular(20.r),
                color: value ? AppColors.primary : Colors.white),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 16.w,
                height: 16.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? Colors.white : const Color(0xFFB0B0B0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _arrowItem(String? svgIconPath, String label, String value, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
        child: Row(
          children: [
            if (svgIconPath != null && svgIconPath.isNotEmpty) ...[
              SvgPicture.asset(svgIconPath, width: 22.sp, height: 22.sp,
                  colorFilter: const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn)),
              SizedBox(width: 10.w),
            ],
            Expanded(child: Text(label, style: AppTextStyles.display.copyWith(color: const Color(0xFF101828)))),
            Text(value, style: AppTextStyles.display.copyWith(color: const Color(0xFF4A5565))),
            SizedBox(width: 5.w),
            Icon(Icons.arrow_forward_ios, size: 20.sp, color: const Color(0xFF99A1AF)),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteBtn() {
    final l10n = context.l10n;

    return GestureDetector(
      onTap: () => _confirmDeleteAccount(),
      child: Container(
        height: 49.h,
        margin: EdgeInsets.symmetric(horizontal: 20.w),
        decoration: BoxDecoration(
          color:const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(14.r)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset('assets/icons/delete_account.svg', width: 22.sp, height: 22.sp,
              colorFilter: const ColorFilter.mode( Color(0xFFC10007), BlendMode.srcIn)),
            SizedBox(width: 8.w),
            Text(l10n.deleteAccount,
                textAlign: TextAlign.center,
                style: AppTextStyles.display.copyWith(color: const Color(0xFFC10007),fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Future<void> _performDeleteAccount({
    required BuildContext screenContext,
    required BuildContext dialogContext,
    required void Function(void Function()) setDialogState,
    required String deleteFailedMessage,
  }) async {
    setDialogState(() => _isDeletingAccount = true);

    final result = await AuthService.deleteAccount();

    if (!screenContext.mounted) return;

    if (result['success'] == true) {
      await AppStorage.clearAll();
      if (!screenContext.mounted) return;
      if (dialogContext.mounted) Navigator.pop(dialogContext);
      screenContext.go(AppRoutes.welcome);
      return;
    }

    setDialogState(() => _isDeletingAccount = false);
    if (dialogContext.mounted) Navigator.pop(dialogContext);
    if (!screenContext.mounted) return;

    ScaffoldMessenger.of(screenContext).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? deleteFailedMessage),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _confirmDeleteAccount() {
    final l10n = context.l10n;
    final screenContext = context;

    showDialog(
      context: screenContext,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber, color: Colors.red, size: 40.sp),
              SizedBox(height: 12.h),
              Text(
                l10n.deleteAccount,
                textAlign: TextAlign.center,
                style: AppTextStyles.large,
              ),
              SizedBox(height: 8.h),
              Text(
                l10n.deleteAccountConfirmMessage,
                textAlign: TextAlign.center,
                style: AppTextStyles.medium,
              ),
              SizedBox(height: 20.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.withValues(alpha: 0.4)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8.r)),
                      ),
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(
                        l10n.cancel,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.medium,
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: StatefulBuilder(
                      builder: (_, setDialogState) {
                        return ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8.r)),
                          ),
                          onPressed: _isDeletingAccount
                              ? null
                              : () => _performDeleteAccount(
                                    screenContext: screenContext,
                                    dialogContext: dialogContext,
                                    setDialogState: setDialogState,
                                    deleteFailedMessage: l10n.deleteFailed,
                                  ),
                          child: _isDeletingAccount
                              ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                              : Text(
                                  l10n.delete,
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.medium
                                      .copyWith(color: Colors.white)),
                        );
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
}
