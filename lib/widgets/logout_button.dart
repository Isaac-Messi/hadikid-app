import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../routes/app_routes.dart';
import '../theme/app_text_styles.dart';
import 'custom_delete_dialog.dart';

class LogoutButton extends StatelessWidget {
  final Color backgroundColor;
  const LogoutButton({
    super.key,
    this.backgroundColor = const Color(0xFFFEF2F2),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        CustomDeleteDialog.show(
          context: context,
          title: 'Logout',
          message: 'Are you sure you want to logout from your account?',
          confirmText: 'Logout',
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
          onConfirm: () => context.go(AppRoutes.signIn),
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
            SvgPicture.asset('assets/icons/logout.svg', width: 20.sp, height: 20.sp,
                colorFilter: const ColorFilter.mode(Color(0xFFE7000B), BlendMode.srcIn)),
            SizedBox(width: 7.w),
            Text('Logout',
                style: AppTextStyles.cs.copyWith(
                    color: const Color(0xFFE7000B))),
          ],
        ),
      ),
    );
  }
}