import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import 'package:country_picker/country_picker.dart';
import 'package:carpooling/core/l10n_extension.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameCtrl  = TextEditingController();
  final _lastNameCtrl   = TextEditingController();
  final _emailCtrl      = TextEditingController();
  final _phoneCtrl      = TextEditingController();
  final _passwordCtrl   = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();


  String _selectedCode = '+880';
  String _selectedFlag = '🇧🇩';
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

    final phone =
        '$_selectedCode ${_phoneCtrl.text.startsWith("0") ? _phoneCtrl.text.substring(1) : _phoneCtrl.text}';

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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: SvgPicture.asset(
                        'assets/icons/signin.svg',
                        height: 130.sp,
                        width: 130.sp,
                        alignment: Alignment.center,
                      ),
                    ),
                  ],
                ),

                Center(
                  child: Text(
                    context.l10n.signUpYourAccount,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.large,
                  ),
                ).animate().fadeIn(duration: 400.ms),

                SizedBox(height: 12.h),
                Text(
                  context.l10n.signUpSubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.medium.copyWith(fontSize: 13),
                ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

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
                              TextSpan(text: '${context.l10n.agreeToHadikid} '),
                              TextSpan(
                                text: context.l10n.termsAndPrivacyPolicy,
                                style: AppTextStyles.buttonText.copyWith(color: const Color(0xFF3B8677)),
                              ),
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
              Icon(Icons.keyboard_arrow_down, size: 18.sp, color:const Color(0xFF707070)),
              SizedBox(width: 4.w),
              Text(
                _selectedCode,
                style: AppTextStyles.hintText,
              ),
            ],
          ),
        ),

        SizedBox(width: 8.w),

        Expanded(
          child: AppTextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            hintText: context.l10n.mobilePhoneNumberHint,
            fillColor:AppColors.bg,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(15)],
            validator: (v) => (v == null || v.length < 9) ? context.l10n.validationEnterValidPhoneNumber : null,
          ),
        ),
      ],
    );
  }
}