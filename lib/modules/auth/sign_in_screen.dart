import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_storage.dart';
import '../../core/current_location_helper.dart';
import '../../data/app_data.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/one_signle_notificaiton_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import 'package:country_picker/country_picker.dart';
import 'package:carpooling/core/l10n_extension.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey      = GlobalKey<FormState>();
  final _phoneCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String _selectedCode = '+880';
  String _selectedFlag = '🇧🇩';
  bool _obscurePassword = true;
  bool _rememberMe      = false;


  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
        ),
      ),
    );

    final phone =
        '$_selectedCode ${_phoneCtrl.text.startsWith("0") ? _phoneCtrl.text.substring(1) : _phoneCtrl.text}';
    print('Trying login with phone: $phone');

    final pushToken = await OneSignalHelper.getPushToken();
    if (pushToken != null) {
      print('Login OneSignal player ID: $pushToken');
    }

    final address = await CurrentLocationHelper.getCurrentAddress();
    if (address != null) {
      print('Login address: lat=${address['latitude']}, lng=${address['longitude']}');
    }

    final response = await AuthService.login(
      phone: phone,
      password: _passwordCtrl.text,
      pushToken: pushToken,
      address: address,
    );


    print('Login result: $response');

    if (!mounted) return;
    context.pop();

    if (response['success'] == true) {
      final user = UserModel.fromLoginJson(response);

      print('ACCESS TOKEN: ${user.tokens?.accessToken}');

      await AppStorage.saveLoginData(
        accessToken: user.tokens?.accessToken ?? '',
        refreshToken: user.tokens?.refreshToken ?? '',
        userId: user.id?.toString() ?? '',
        userName: user.name ?? '',
        hasChildren: user.hasChildren ?? false,
      );

      AppData().fetchInitialCount();

      if (!mounted) return;
      if (user.hasChildren == true) {
        context.go(AppRoutes.home);
      } else {
        context.go(AppRoutes.addChild);
      }
    } else {
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.loginFailed,
        backgroundColor: Colors.red,
      );
    }
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.offWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 100.h),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: SvgPicture.asset(
                        'assets/icons/signup.svg',
                        height: 150.sp,
                        width: 150.sp,
                        alignment: Alignment.center,
                      ),
                    ),
                  ],
                ),

                Center(
                  child: Text(
                    context.l10n.signInYourAccount,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.large.copyWith(fontWeight: FontWeight.w600),
                  ),
                ).animate().fadeIn(duration: 400.ms),

                SizedBox(height: 12.h),

                Text(
                  context.l10n.signInSubtitle,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.medium.copyWith(fontSize: 13),
                ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

                SizedBox(height: 24.h),

                _buildPhoneField()
                    .animate()
                    .fadeIn(delay: 100.ms, duration: 400.ms),

                SizedBox(height: 16.h),

                AppTextField(
                  controller: _passwordCtrl,
                  hintText: context.l10n.password,
                  obscureText: _obscurePassword,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.muted,
                      size: 24,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  validator: (v) =>
                  (v == null || v.isEmpty) ? context.l10n.validationEnterPassword : null,
                ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

                SizedBox(height: 12.h),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Checkbox(
                          value: _rememberMe,
                          visualDensity: const VisualDensity(
                              horizontal: -4, vertical: -4),
                          materialTapTargetSize:
                          MaterialTapTargetSize.shrinkWrap,
                          side: const BorderSide(
                              color: AppColors.primary, width: 1.5),
                          activeColor: const Color(0xFF3B8677),
                          checkColor: Colors.white,
                          onChanged: (v) =>
                              setState(() => _rememberMe = v ?? false),
                        ),
                        SizedBox(width: 8.w),
                        Text(
                          context.l10n.rememberMe,
                          style: AppTextStyles.buttonText
                              .copyWith(color: const Color(0xFF707070)),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => context.push(AppRoutes.forgotPassword),
                      child: Text(
                        context.l10n.forgotPassword,
                        style: AppTextStyles.buttonText
                            .copyWith(color: AppColors.primary),
                      ),
                    ),
                  ],
                ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

                SizedBox(height: 24.h),

                PrimaryButton(
                  text: context.l10n.signIn,
                  onPressed: _submit,
                ).animate().fadeIn(delay: 250.ms, duration: 400.ms),

                SizedBox(height: 32.h),

                Center(
                  child: RichText(
                    text: TextSpan(
                      style: AppTextStyles.hintText,
                      children: [
                        TextSpan(text: context.l10n.dontHaveAccount),
                        TextSpan(
                          text: context.l10n.signUp,
                          style: AppTextStyles.buttonText
                              .copyWith(color: AppColors.primary),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => context.push(AppRoutes.signUp),
                        ),
                      ],
                    ),
                  ),
                ),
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
              Icon(Icons.keyboard_arrow_down,
                  size: 18.sp, color: const Color(0xFF707070)),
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
            fillColor: AppColors.bg,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(15),
            ],
            validator: (v) {
              if (v == null || v.isEmpty) return context.l10n.validationEnterPhoneNumber;
              if (v.length < 9) return context.l10n.validationEnterValidPhoneNumber;
              return null;
            },
          ),
        ),
      ],
    );
  }
}