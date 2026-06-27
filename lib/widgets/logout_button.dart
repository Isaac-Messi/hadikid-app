import 'package:carpooling/core/l10n_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../core/app_storage.dart';
import '../routes/app_routes.dart';
import '../services/auth_service.dart';
import '../services/revenue_cat_service.dart';
import '../theme/app_text_styles.dart';
import 'custom_delete_dialog.dart';

class LogoutButton extends StatelessWidget {
  final Color backgroundColor;
  const LogoutButton({
    super.key,
    this.backgroundColor = const Color(0xFFFEF2F2),
  });

  Future<void> _doLogout(BuildContext context) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    await AuthService.logout(); // fail হলেও proceed করব
    await RevenueCatService.logoutUser();
    await AppStorage.clearAll();

    if (!context.mounted) return;
    context.go(AppRoutes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        CustomDeleteDialog.show(
          context: context,
          title: context.l10n.logout,
          message: context.l10n.logoutConfirmMessage,
          confirmText: context.l10n.logout,
          confirmColor: const Color(0xFFE7000B),
          icon: Container(
              width: 64.w, height: 64.w,
              decoration: const BoxDecoration(
                  color: Color(0xFFFEF2F2),
                  shape: BoxShape.circle),
              child: Center(
                  child: SvgPicture.asset(
                      'assets/icons/logout.svg',
                      width: 32.sp, height: 32.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFFE7000B), BlendMode.srcIn)))),
          onConfirm: () => _doLogout(context), // ← API call হবে এখানে
        );
      },
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 24.w),
        padding: EdgeInsets.symmetric(vertical: 15.h),
        decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(14.r)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset('assets/icons/logout.svg',
                width: 20.sp, height: 20.sp,
                colorFilter: const ColorFilter.mode(
                    Color(0xFFE7000B), BlendMode.srcIn)),
            SizedBox(width: 7.w),
            Flexible(
              child: Text(
                context.l10n.logout,
                textAlign: TextAlign.center,
                style: AppTextStyles.cs.copyWith(
                    color: const Color(0xFFE7000B)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}