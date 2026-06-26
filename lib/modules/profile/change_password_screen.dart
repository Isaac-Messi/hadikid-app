import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldPassCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showOld = false;
  bool _showPass = false;
  bool _showConfirm = false;

  @override
  void dispose() {
    _oldPassCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePassword() async {
    final l10n = context.l10n;

    if (_oldPassCtrl.text.isEmpty ||
        _passCtrl.text.isEmpty ||
        _confirmCtrl.text.isEmpty) {
      AppSnackBar.show(
        context: context,
        message: l10n.validationFillAllFields,
        backgroundColor: Colors.red,
      );
      return;
    }

    if (_passCtrl.text != _confirmCtrl.text) {
      AppSnackBar.show(
        context: context,
        message: l10n.newPasswordsDoNotMatch,
        backgroundColor: Colors.red,
      );
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final response = await AuthService.changePassword(
      currentPassword: _oldPassCtrl.text.trim(),
      newPassword: _passCtrl.text.trim(),
    );

    if (!mounted) return;
    navigator.pop();

    if (response['success'] == true) {
      _oldPassCtrl.clear();
      _passCtrl.clear();
      _confirmCtrl.clear();

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n.passwordChangedSuccess,
            style: AppTextStyles.medium.copyWith(color: Colors.white),
            textAlign: TextAlign.center,
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(bottom: 16.h, left: 16.w, right: 16.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
        ),
      );

      if (!mounted) return;
      navigator.pop();
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            response['message'] ?? l10n.failedToChangePassword,
            style: AppTextStyles.medium.copyWith(color: Colors.white),
            textAlign: TextAlign.center,
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.only(bottom: 16.h, left: 16.w, right: 16.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFB),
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
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.arrow_back,
                  size: 22.sp, color: const Color(0xFF364153)),
            ),
          ),
        ),
        title: Text(l10n.changePassword, style: AppTextStyles.heading),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24.w),
        child: Column(
          children: [
            Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
            SizedBox(height: 20.h),

            Text(
              l10n.setNewPassword,
              textAlign: TextAlign.center,
              style: AppTextStyles.headlineLarge.copyWith(
                  fontWeight: FontWeight.w600, fontSize: 34.sp),
            ).animate().fadeIn(duration: 400.ms),

            SizedBox(height: 12.h),

            Text(
              l10n.changePasswordSubtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.school
                  .copyWith(color: const Color(0xFF525866)),
            ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

            SizedBox(height: 24.h),

            //  Old Password
            AppTextField(
              controller: _oldPassCtrl,
              hintText: l10n.oldPassword,
              obscureText: !_showOld,
              fillColor: const Color(0xFFF9FAFB),
              suffixIcon: IconButton(
                icon: Icon(
                  _showOld
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey,
                  size: 24.sp,
                ),
                onPressed: () => setState(() => _showOld = !_showOld),
              ),
            ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

            SizedBox(height: 14.h),

            //  New Password
            AppTextField(
              controller: _passCtrl,
              hintText: l10n.newPassword,
              obscureText: !_showPass,
              fillColor: const Color(0xFFF9FAFB),
              suffixIcon: IconButton(
                icon: Icon(
                  _showPass
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey,
                  size: 24.sp,
                ),
                onPressed: () => setState(() => _showPass = !_showPass),
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

            SizedBox(height: 14.h),

            // Confirm Password
            AppTextField(
              controller: _confirmCtrl,
              hintText: l10n.confirmPassword,
              obscureText: !_showConfirm,
              fillColor: const Color(0xFFF9FAFB),
              suffixIcon: IconButton(
                icon: Icon(
                  _showConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.grey,
                  size: 24.sp,
                ),
                onPressed: () =>
                    setState(() => _showConfirm = !_showConfirm),
              ),
            ).animate().fadeIn(delay: 250.ms, duration: 400.ms),

            SizedBox(height: 32.h),

            // Save Button
            PrimaryButton(
              text: l10n.savePassword,
              onPressed: _savePassword,
            ),
          ],
        ),
      ),
    );
  }
}