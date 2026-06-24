import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/auth/success_screen.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  final bool isSignUp;
  final Function(String)? onSuccess;

  const OtpScreen({super.key, required this.phone, required this.isSignUp,this.onSuccess});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otpCtrl = TextEditingController();



  void _verify() async {
    if (_otpCtrl.text.trim().isEmpty || _otpCtrl.text.length < 4) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.validationEnter4DigitCode,
        backgroundColor: Colors.red,
      );
      return;
    }

    if (!widget.isSignUp && widget.onSuccess != null) {
      widget.onSuccess!(_otpCtrl.text.trim());
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final response = await AuthService.verifyOtp(
      phone: widget.phone,
      otp: _otpCtrl.text.trim(),
    );

    if (!mounted) return;
    context.pop();

    if (response['success'] == true) {
      if (widget.isSignUp) {
        showSuccessDialog(context, isPasswordReset: false);
      } else {
        context.go(AppRoutes.home);
      }
    } else {
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.invalidOtp,
        backgroundColor: Colors.red,
      );
      _otpCtrl.clear();
    }
  }

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final defaultPinTheme = PinTheme(
      width: 70.w,
      height: 70.w,
      textStyle: AppTextStyles.digit,
      decoration: BoxDecoration(
        border: Border.all(color:const Color(0xFFE0E0E0), width: 1),
        borderRadius: BorderRadius.circular(4.r),
        color: const Color(0xFFFCFCFC),
      ),
    );

    final focusedPinTheme = defaultPinTheme.copyDecorationWith(
      border: Border.all(color: AppColors.primary, width: 1),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
        padding:  EdgeInsets.all(20.h),
        child: Column(
          children: [
            SizedBox(height: 50.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: SvgPicture.asset(
                    'assets/icons/otp.svg',
                    height: 150.sp,
                    width: 150.sp,
                    alignment: Alignment.center,
                  ),
                ),
              ],
            ),
            Text(context.l10n.otpVerification,
                style:AppTextStyles.large).animate().fadeIn(duration: 400.ms),

             SizedBox(height: 24.h),

            Text(context.l10n.otpSentToPhone(widget.phone.isEmpty ? '+88052523151' : widget.phone),
              style: AppTextStyles.medium,
              textAlign: TextAlign.center,
            ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

             SizedBox(height: 6.h),

            Text(context.l10n.enterCodeToContinue,
             style: AppTextStyles.medium,
            ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

             SizedBox(height: 24.h),

            Pinput(
              controller: _otpCtrl,
              length: 4,
              defaultPinTheme: defaultPinTheme,
              focusedPinTheme: focusedPinTheme,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onCompleted: (_) => _verify(),
            ).animate().fadeIn(delay: 200.ms, duration: 400.ms).scale(begin: const Offset(0.9, 0.9)),

             SizedBox(height: 24.h),

            GestureDetector(
              onTap: () async {
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const Center(child: CircularProgressIndicator()),
                );

                final response = await AuthService.resendOtp(
                  phone: widget.phone,
                );

                if (!mounted) return;
                context.pop();

                AppSnackBar.show(
                  context: context,
                  message: response['success'] == true
                      ? context.l10n.otpResentSuccess
                      : response['message'] ?? context.l10n.otpResendFailed,
                  backgroundColor: response['success'] == true ? Colors.green : Colors.red,
                );
              },
              child: Text(context.l10n.resend,
                  style: AppTextStyles.buttonText.copyWith(color: AppColors.primary)),
            ).animate().fadeIn(delay: 300.ms, duration: 400.ms),

             SizedBox(height: 45.h),


            PrimaryButton(
              text: context.l10n.next,
              onPressed: _verify,
            ).animate().fadeIn(delay: 400.ms, duration: 400.ms),

             SizedBox(height: 16.h),
          ],
        ),
      ),
    ),
    );
  }
}