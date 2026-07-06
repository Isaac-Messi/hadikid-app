import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/core/turkey_phone.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  static const String _termsUrl = 'https://hadikid.com/hizmet-sartlari.html';
  static const String _privacyUrl = 'https://hadikid.com/gizlilik-politikasi.html';

  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl  = TextEditingController();
  final _lastNameCtrl   = TextEditingController();
  final _emailCtrl      = TextEditingController();
  final _phoneCtrl      = TextEditingController();
  final _passwordCtrl   = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();


  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms   = false;

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_agreedToTerms) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.mustAgreeToTerms,
        backgroundColor: Colors.red,
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
      const Center(child: CircularProgressIndicator()),
    );

    final phone = TurkeyPhone.formatDigits(_phoneCtrl.text);

    final response = await AuthService.register(
      firstName: _firstNameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim(),
      phone: phone,
      password: _passwordCtrl.text,
      email: _emailCtrl.text.trim(),
    );

    if (!mounted) return;
    context.pop();

    if (response['success'] == true) {
      context.push(AppRoutes.otp, extra: {
        'phone': phone,
        'isSignUp': true,
      });
    } else {
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.registrationFailed,
        backgroundColor: Colors.red,
      );
    }
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 50.h),
                Center(
                  child: Text(
                    context.l10n.signUpYourAccount,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.large,
                  ),
                ).animate().fadeIn(duration: 400.ms),

                SizedBox(height: 24.h),

                AppTextField(
                  controller: _firstNameCtrl,
                  hintText: context.l10n.firstName,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))],
                  validator: (v) => (v == null || v.isEmpty) ? context.l10n.validationEnterFirstName : null,
                ).animate().fadeIn(delay: 100.ms, duration: 400.ms).slideY(begin: 0.1),

                SizedBox(height: 16.h),

                AppTextField(
                  controller: _lastNameCtrl,
                  hintText: context.l10n.lastName,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))],
                  validator: (v) => (v == null || v.isEmpty) ? context.l10n.validationEnterLastName : null,
                ).animate().fadeIn(delay: 150.ms, duration: 400.ms).slideY(begin: 0.1),


                SizedBox(height: 16.h),

                _buildPhoneField().animate().fadeIn(delay: 200.ms, duration: 400.ms).slideY(begin: 0.1),

                SizedBox(height: 16.h),

                AppTextField(
                  controller: _emailCtrl,
                  hintText: context.l10n.email,
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@')) ? context.l10n.validationEnterValidEmail : null,
                ).animate().fadeIn(delay: 175.ms, duration: 400.ms).slideY(begin: 0.1),

                SizedBox(height: 16.h),

                AppTextField(
                  controller: _passwordCtrl,
                  hintText: context.l10n.password,
                  inputFormatters: [LengthLimitingTextInputFormatter(20)],
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                      icon: Icon(
                          _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.muted, size: 24.sp),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword)),
                  validator: (v) => (v == null || v.length < 8) ? context.l10n.validationMin8Characters : null,
                ).animate().fadeIn(delay: 250.ms, duration: 400.ms).slideY(begin: 0.1),

                SizedBox(height: 16.h),

                AppTextField(
                  controller: _confirmPasswordCtrl,
                  hintText: context.l10n.confirmPassword,
                  inputFormatters: [LengthLimitingTextInputFormatter(20)],
                  obscureText: _obscureConfirmPassword,
                  suffixIcon: IconButton(
                      icon: Icon(
                          _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                          color: AppColors.muted,
                          size: 24.sp
                      ),
                      onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword)
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return context.l10n.validationConfirmPassword;
                    if (v != _passwordCtrl.text) return context.l10n.passwordsDoNotMatch;
                    return null;
                  },
                ).animate().fadeIn(delay: 275.ms, duration: 400.ms).slideY(begin: 0.1),


                // Terms checkbox
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                        value: _agreedToTerms,
                        visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        side:const BorderSide(
                            color:AppColors.primary, width: 1.5),
                        activeColor: const Color(0xFF3B8677),
                        checkColor: Colors.white,
                        onChanged: (v) => setState(() => _agreedToTerms = v ?? false)),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(top: 17.h),
                        child: RichText(
                          text: TextSpan(
                            style: AppTextStyles.buttonText.copyWith(color: const Color(0xFF707070)),
                            children: [
                              TextSpan(text: context.l10n.signUpTermsPrefix),
                              TextSpan(
                                text: context.l10n.signUpTermsLink,
                                style: AppTextStyles.buttonText.copyWith(color: const Color(0xFF3B8677)),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _launchUrl(_termsUrl),
                              ),
                              TextSpan(text: context.l10n.signUpTermsJoiner),
                              TextSpan(
                                text: context.l10n.signUpTermsPrivacyLink,
                                style: AppTextStyles.buttonText.copyWith(color: const Color(0xFF3B8677)),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () => _launchUrl(_privacyUrl),
                              ),
                              TextSpan(text: context.l10n.signUpTermsSuffix),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 16.h),

                PrimaryButton(
                  text: context.l10n.signUp,
                  onPressed: _submit,
                ).animate().fadeIn(delay: 350.ms, duration: 400.ms),

                SizedBox(height: 12.h),

                Center(
                  child: RichText(
                    text: TextSpan(
                      style: AppTextStyles.hintText,
                      children: [
                        TextSpan(text: context.l10n.alreadyHaveAccount),
                        TextSpan(
                          text: context.l10n.signIn,
                          style: AppTextStyles.buttonText.copyWith(color: AppColors.primary),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () { context.push(AppRoutes.signIn);
                            },
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildPhoneField() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(TurkeyPhone.flag, style: TextStyle(fontSize: 24.sp)),
        SizedBox(width: 4.w),
        Text(TurkeyPhone.code, style: AppTextStyles.hintText),
        SizedBox(width: 8.w),
        Expanded(
          child: AppTextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            hintText: context.l10n.mobilePhoneNumberHint,
            fillColor: AppColors.bg,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (v) => !TurkeyPhone.isValidDigits(v)
                ? context.l10n.validationEnterValidPhoneNumber
                : null,
          ),
        ),
      ],
    );
  }
}