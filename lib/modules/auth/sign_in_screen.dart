import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_storage.dart';
import '../../core/current_location_helper.dart';
import '../../data/app_data.dart';
import '../../models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/one_signle_notificaiton_service.dart';
import '../../services/revenue_cat_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/core/turkey_phone.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  static const _pushTokenTimeout = Duration(seconds: 4);
  static const _addressTimeout = Duration(seconds: 8);

  final _formKey      = GlobalKey<FormState>();
  final _phoneCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe      = false;

  Future<String?> _getLoginPushToken() async {
    try {
      return await OneSignalHelper.getPushToken().timeout(
        _pushTokenTimeout,
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _getLoginAddress() async {
    try {
      return await CurrentLocationHelper.getCurrentAddress(
        positionTimeout: _addressTimeout,
      ).timeout(
        _addressTimeout + const Duration(seconds: 1),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    }
  }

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

    final phone = TurkeyPhone.formatDigits(_phoneCtrl.text);

    final optionalData = await Future.wait<dynamic>([
      _getLoginPushToken(),
      _getLoginAddress(),
    ]);
    final pushToken = optionalData[0] as String?;
    final address = optionalData[1] as Map<String, dynamic>?;

    final response = await AuthService.login(
      phone: phone,
      password: _passwordCtrl.text,
      pushToken: pushToken,
      address: address,
    );


    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (response['success'] == true) {
      final user = UserModel.fromLoginJson(response);

      final userId = user.id?.toString() ?? '';

      await AppStorage.saveLoginData(
        accessToken: user.tokens?.accessToken ?? '',
        refreshToken: user.tokens?.refreshToken ?? '',
        userId: userId,
        userName: user.name ?? '',
        hasChildren: user.hasChildren ?? false,
      );

      unawaited(RevenueCatService.identifyUser(userId));

      unawaited(AppData().fetchInitialCount());

      if (!mounted) return;

      final pendingCarpoolId = await AppStorage.takePendingCarpoolId();
      if (!mounted) return;

      if (pendingCarpoolId != null && pendingCarpoolId.isNotEmpty) {
        context.go(AppRoutes.carpoolDetailPath(pendingCarpoolId));
      } else if (user.hasChildren == true) {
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
                const SizedBox(height: 100),
                Center(
                  child: Text(
                    context.l10n.signInYourAccount,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.large.copyWith(fontWeight: FontWeight.w600),
                  ),
                ).animate().fadeIn(duration: 400.ms),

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
            validator: (v) {
              if (v == null || v.isEmpty) {
                return context.l10n.validationEnterPhoneNumber;
              }
              if (!TurkeyPhone.isValidDigits(v)) {
                return context.l10n.validationEnterValidPhoneNumber;
              }
              return null;
            },
          ),
        ),
      ],
    );
  }
}