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

  static const double _logoTextGap = 48;
  static const double _buttonLogoGap = 48;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final bodyHeight = constraints.maxHeight;
          final logoHeight = HadikidLogo.logoWidth.w * HadikidLogo.aspectRatio;
          final logoTop = (bodyHeight - logoHeight) / 2;

          return Stack(
            fit: StackFit.expand,
            children: [
              const Center(child: HadikidLogo())
                  .animate()
                  .fadeIn(duration: 500.ms),
              Positioned(
                left: 20.w,
                right: 20.w,
                bottom: bodyHeight - logoTop + _logoTextGap.h,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                  ],
                ),
              ),
              Positioned(
                left: 20.w,
                right: 20.w,
                top: logoTop + logoHeight + _buttonLogoGap.h,
                child: PrimaryButton(
                  text: context.l10n.letsGetStarted,
                  onPressed: () => context.push(AppRoutes.howItWorks),
                ).animate().fadeIn(delay: 400.ms, duration: 500.ms),
              ),
            ],
          );
        },
      ),
    );
  }
}
