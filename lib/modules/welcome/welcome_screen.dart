import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/hadikid_logo.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Column(
            children: [
              SizedBox(height: 140.h),
              Text(
                context.l10n.welcomeToHadikid,
                style: AppTextStyles.displayMedium,
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 200.ms, duration: 500.ms),
              SizedBox(height: 24.h),
              Text(
                context.l10n.welcomeSubtitle,
                style: AppTextStyles.medium,
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 300.ms, duration: 500.ms),
              SizedBox(height: 48.h),
              const HadikidLogo()
                  .animate()
                  .fadeIn(duration: 500.ms),
              SizedBox(height: 48.h),
              PrimaryButton(
                text: context.l10n.letsGetStarted,
                onPressed: () => context.push(AppRoutes.howItWorks),
              ).animate().fadeIn(delay: 400.ms, duration: 500.ms),
              SizedBox(height: 32.h),
            ],
          ),
        ),
      ),
    );
  }
}
