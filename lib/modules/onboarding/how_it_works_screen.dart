import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';


class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  List<(String, String)> _steps(BuildContext context) => [
    (context.l10n.step01Title, context.l10n.step01Desc),
    (context.l10n.step02Title, context.l10n.step02Desc),
    (context.l10n.step03Title, context.l10n.step03Desc),
    (context.l10n.step04Title, context.l10n.step04Desc),
  ];

  @override
  Widget build(BuildContext context) {
    final steps = _steps(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 12.h),
              Text(context.l10n.howItWorks,
                  style: AppTextStyles.headlineLarge.copyWith(height: 1.2)),

              SizedBox(height: 16.h),

              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                  itemCount: steps.length,
                  separatorBuilder: (_, __) => SizedBox(height: 16.h),
                  itemBuilder: (context, i) {
                    final (title, desc) = steps[i];
                    return _StepTile(title: title, description: desc, index: i)
                        .animate()
                        .fadeIn(delay: Duration(milliseconds: 100 * i), duration: 400.ms)
                        .slideX(begin: 0.1);
                  },
                ),

              SizedBox(height: 20.h),

              PrimaryButton(
                text: context.l10n.hemenBasla,
                  onPressed: () => context.push(AppRoutes.signUp)),

              SizedBox(height: 20.h),
              PrimaryButton(
                text: context.l10n.explore,
                onPressed: () => context.push(AppRoutes.explore),
              ),
               SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final String title;
  final String description;
  final int index;

  const _StepTile({
    required this.title,
    required this.description,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: AppTextStyles.title),
         SizedBox(height: 8.h),
        Text(description,
            style: AppTextStyles.medium),
      ],
    );
  }
}
