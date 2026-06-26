import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_buttons.dart';

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});

  static const String _supportDestekUrl = 'https://hadikid.com/destek.html';

  Future<void> _launchSupportUrl() async {
    final uri = Uri.parse(_supportDestekUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  List<(String, String)> _menuItems(BuildContext context) => [
    (context.l10n.exploreMenuHomeTitle, context.l10n.exploreMenuHomeDesc),
    (context.l10n.exploreMenuCarpoolTitle, context.l10n.exploreMenuCarpoolDesc),
    (context.l10n.exploreMenuInboxTitle, context.l10n.exploreMenuInboxDesc),
    (context.l10n.exploreMenuNotificationsTitle, context.l10n.exploreMenuNotificationsDesc),
    (context.l10n.exploreMenuProfileTitle, context.l10n.exploreMenuProfileDesc),
  ];

  @override
  Widget build(BuildContext context) {
    final menuItems = _menuItems(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 40.h, 19.h, 40.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.explore,
                  style: AppTextStyles.headlineLarge),

               SizedBox(height: 19.h),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _bodyText(context.l10n.exploreBody1),
                       SizedBox(height: 12.h),
                      _bodyText(context.l10n.exploreBody2),
                      SizedBox(height: 12.h),
                      RichText(
                        text: TextSpan(
                          style: AppTextStyles.medium,
                          children: [
                            TextSpan(text: context.l10n.exploreSupportPrefix),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: _launchSupportUrl,
                                child: Text(
                                  context.l10n.hadikidSupport,
                                  style: AppTextStyles.medium.copyWith(
                                    color: AppColors.primary,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                            TextSpan(text: context.l10n.exploreSupportSuffix),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _bodyText(context.l10n.exploreMenuIntro),
                       SizedBox(height: 20.h),

                      ...menuItems.asMap().entries.map((entry) {
                        final (title, desc) = entry.value;
                        return Padding(
                          padding: EdgeInsets.only(bottom: 19.h),
                          child: RichText(
                            text: TextSpan(
                              style:AppTextStyles.medium,
                              children: [
                                TextSpan(
                                  text: title,
                                  style:AppTextStyles.medium.copyWith(color: AppColors.primary),
                                ),
                                TextSpan(text: ' $desc'),
                              ],
                            ),
                          )
                              .animate()
                              .fadeIn(delay: Duration(milliseconds: 80 * entry.key), duration: 400.ms)
                              .slideX(begin: 0.05),
                        );
                      }),
                    ],
                  ),
                ),
              ),

              PrimaryButton(
                text: context.l10n.next,
                onPressed: () => context.push(AppRoutes.signUp)),
               SizedBox(height: 20.h),
              PrimaryButton(
                text: context.l10n.howItWorks,
                onPressed: () => context.push(AppRoutes.howItWorks),
              ),
               SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bodyText(String text) => Text( text,
    style:AppTextStyles.medium,
  );
}
