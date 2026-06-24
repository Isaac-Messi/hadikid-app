import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/auth/success_screen.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import 'package:country_picker/country_picker.dart';

import 'otp_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _step = 1;

  // Step 1
  final _phoneCtrl = TextEditingController();
  String _selectedCode = '+880';
  String _selectedFlag = '🇧🇩';
  String _verifiedOtp = "";


  // Step 3
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _showPass = false;
  bool _showConfirmPass = false;

  String get _fullPhone =>
      '$_selectedCode ${_phoneCtrl.text.startsWith("0") ? _phoneCtrl.text.substring(1) : _phoneCtrl.text}';

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }


  // ─── Step 1: phone submit
  void _submitPhone() async {
    if (_phoneCtrl.text.trim().isEmpty) {
      AppSnackBar.show(context: context, message: context.l10n.validationEnterPhoneNumber, backgroundColor: Colors.red);
      return;
    }
    if (_phoneCtrl.text.trim().length < 9) {
      AppSnackBar.show(context: context, message: context.l10n.validationEnterValidPhoneNumber, backgroundColor: Colors.red);
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final response = await AuthService.forgotPassword(phone: _fullPhone);

    if (!mounted) return;
    context.pop();

    if (response['success'] == true) {
      setState(() => _step = 2);
    } else {
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.failedToSendOtp,
        backgroundColor: Colors.red,
      );
    }
  }

// ─── Step 2: otp verification
  void _onOtpVerified(String otp) {
    setState(() {
      _verifiedOtp = otp;
      _step = 3;
    });
  }

  // ─── Step 3: new password submit
  void _submitNewPassword() async {
    if (_passCtrl.text.isEmpty || _passCtrl.text.length < 6) {
      AppSnackBar.show(context: context, message: context.l10n.validationPasswordMin6, backgroundColor: Colors.red);
      return;
    }
    if (_passCtrl.text != _confirmPassCtrl.text) {
      AppSnackBar.show(context: context, message: context.l10n.passwordsDoNotMatch, backgroundColor: Colors.red);
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final response = await AuthService.resetPassword(
      phone: _fullPhone,
      otp: _verifiedOtp,
      newPassword: _passCtrl.text,
    );

    if (!mounted) return;
    context.pop();

    if (response['success'] == true) {
      showSuccessDialog(context, isPasswordReset: true);
    } else {
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.failedToResetPassword,
        backgroundColor: Colors.red,
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFCFCFC),
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: 300.ms,
          child: _step == 1
              ? _buildStep1()
              : _step == 2
              ? OtpScreen(
            phone: _fullPhone,
            isSignUp: false,
            onSuccess: _onOtpVerified,
          )
              : _buildStep3(),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Padding(
      key: const ValueKey(1),
      padding: EdgeInsets.all(24.w),
      child: Column(
        children: [
          SizedBox(height: 70.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: SvgPicture.asset(
                  'assets/icons/forgot_password.svg',
                  height: 150.sp,
                  width: 150.sp,
                  alignment: Alignment.center,
                ),
              ),
            ],
          ),

          Text(
            context.l10n.forgotPasswordTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.large,
          ).animate().fadeIn(duration: 400.ms),

          SizedBox(height: 12.h),

          Text(context.l10n.forgotPasswordSubtitle,
            style: AppTextStyles.medium,
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

          SizedBox(height: 24.h),

          _buildPhoneField().animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),

          SizedBox(height: 35.h),
          PrimaryButton(
            text: context.l10n.next,
            onPressed: _submitPhone,
          ).animate().fadeIn(delay: 100.ms),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildPhoneField() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () {
            showCountryPicker(
              context: context,
              showPhoneCode: true,
              onSelect: (Country country) {
                setState(() {
                  _selectedFlag = country.flagEmoji;
                  _selectedCode = '+${country.phoneCode}';
                });
              },
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_selectedFlag, style: TextStyle(fontSize: 24.sp)),
              SizedBox(width: 4.w),
              Icon(Icons.keyboard_arrow_down, size: 18.sp, color: const Color(0xFF707070)),
              SizedBox(width: 4.w),
              Text(_selectedCode, style: AppTextStyles.hintText),
            ],
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: AppTextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            hintText: context.l10n.mobilePhoneNumberHint,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(15),
            ],
            fillColor: const Color(0xFFFCFCFC),
          ),
        ),
      ],
    );
  }


  Widget _buildStep3() {
    return SingleChildScrollView(
      key: const ValueKey(3),
      padding: EdgeInsets.all(27.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: SvgPicture.asset(
                  'assets/icons/forgot_password.svg',
                  height: 150.sp,
                  width: 150.sp,
                  alignment: Alignment.center,
                ),
              ),
            ],
          ),

         Center(
           child: Text(
             context.l10n.resetPassword,
             textAlign: TextAlign.center,
             style: AppTextStyles.large,
           ).animate().fadeIn(duration: 400.ms),
         ),

          SizedBox(height: 12.h),

          Text(context.l10n.resetPasswordSubtitle,
            style: AppTextStyles.medium,
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 100.ms, duration: 400.ms),
          SizedBox(height: 40.h),
          Text(context.l10n.createNewPasswordHere, style: AppTextStyles.medium)
              .animate()
              .fadeIn(duration: 400.ms),
          SizedBox(height: 24.h),
          _buildPasswordField(_passCtrl, context.l10n.newPassword, _showPass, () {
            setState(() => _showPass = !_showPass);
          }).animate().fadeIn(delay: 100.ms),
          SizedBox(height: 24.h),
          _buildPasswordField(_confirmPassCtrl, context.l10n.confirmPassword, _showConfirmPass, () {
            setState(() => _showConfirmPass = !_showConfirmPass);
          }).animate().fadeIn(delay: 150.ms),
          SizedBox(height: 40.h),
          PrimaryButton(
            text: context.l10n.done,
            onPressed: _submitNewPassword,
          ).animate().fadeIn(delay: 200.ms),
          SizedBox(height: 32.h),
        ],
      ),
    );
  }

  Widget _buildPasswordField(
      TextEditingController ctrl, String hint, bool show, VoidCallback toggle) {
    return AppTextField(
      controller: ctrl,
      obscureText: !show,
      hintText: hint,
      fillColor: const Color(0xFFFCFCFC),
      suffixIcon: IconButton(
        icon: Icon(
          show ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: const Color(0xFF707070),
          size: 24.sp,
        ),
        onPressed: toggle,
      ),
    );
  }
}