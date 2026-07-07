import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/profile/helpers/subscription_config.dart';
import 'package:carpooling/services/subscription_service.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<bool> _isYearlyByPlan = [true, true];
  SubscriptionPlan _currentPlan = SubscriptionPlan.free;
  bool _isLoadingPlan = true;
  bool _isPurchasing = false;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadCurrentPlan();
  }

  Future<void> _loadCurrentPlan() async {
    final plan = await SubscriptionService.getCurrentPlan();
    if (!mounted) return;
    setState(() {
      _currentPlan = plan;
      _isLoadingPlan = false;
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _launchPackageDetailPage() async {
    final uri = Uri.parse(SubscriptionConfig.packageDetailUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return;
    }

    if (!mounted) return;
    AppSnackBar.show(
      context: context,
      message: context.l10n.couldNotOpenLink,
      backgroundColor: Colors.red,
    );
  }

  Future<void> _onUpgradePressed({
    required SubscriptionPlanType plan,
    required int planIndex,
  }) async {
    if (_isPurchasing || _isRestoring) return;

    final period = _isYearlyByPlan[planIndex]
        ? SubscriptionBillingPeriod.yearly
        : SubscriptionBillingPeriod.monthly;

    setState(() => _isPurchasing = true);

    final result = await SubscriptionService.purchase(
      plan: plan,
      period: period,
    );

    if (!mounted) return;
    setState(() => _isPurchasing = false);

    switch (result) {
      case SubscriptionPurchaseResult.success:
        await _loadCurrentPlan();
        if (!mounted) return;
        AppSnackBar.show(
          context: context,
          message: context.l10n.subscriptionPurchaseSuccess,
          backgroundColor: AppColors.primary,
        );
      case SubscriptionPurchaseResult.cancelled:
        break;
      case SubscriptionPurchaseResult.unavailable:
        AppSnackBar.show(
          context: context,
          message: context.l10n.subscriptionProductsUnavailable,
          backgroundColor: Colors.red,
        );
      case SubscriptionPurchaseResult.failed:
        AppSnackBar.show(
          context: context,
          message: context.l10n.subscriptionPurchaseFailed,
          backgroundColor: Colors.red,
        );
    }
  }

  Future<void> _onRestorePressed() async {
    if (_isPurchasing || _isRestoring) return;

    setState(() => _isRestoring = true);

    final result = await SubscriptionService.restorePurchases();

    if (!mounted) return;
    setState(() => _isRestoring = false);

    switch (result) {
      case SubscriptionPurchaseResult.success:
        await _loadCurrentPlan();
        if (!mounted) return;
        AppSnackBar.show(
          context: context,
          message: context.l10n.subscriptionRestoreSuccess,
          backgroundColor: AppColors.primary,
        );
      case SubscriptionPurchaseResult.cancelled:
        break;
      case SubscriptionPurchaseResult.unavailable:
        AppSnackBar.show(
          context: context,
          message: context.l10n.subscriptionProductsUnavailable,
          backgroundColor: Colors.red,
        );
      case SubscriptionPurchaseResult.failed:
        AppSnackBar.show(
          context: context,
          message: context.l10n.subscriptionRestoreFailed,
          backgroundColor: Colors.red,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFB),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leadingWidth: 72.w,
        titleSpacing: 8.w,
        leading: Padding(
          padding: EdgeInsets.only(left: 24.w),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_back,
                size: 22.sp,
                color: const Color(0xFF364153),
              ),
            ),
          ),
        ),
        title: Text(l10n.subscription, style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(2 + 50.h),
          child: Column(
            children: [
              Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
              TabBar(
                isScrollable: true,
                controller: _tabController,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: AppColors.primary,
                unselectedLabelColor: const Color(0xFF707070),
                indicatorColor: AppColors.primary,
                labelStyle: AppTextStyles.display,
                unselectedLabelStyle: AppTextStyles.display,
                tabs: [
                  Tab(text: l10n.hadikidNoAds),
                  Tab(text: l10n.hadikidPremium),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPlanTab(
            planIndex: 0,
            plan: SubscriptionPlanType.noAds,
            features: [
              l10n.subscriptionFeatureInvitationSystem,
              l10n.subscriptionFeatureEventCreation,
              l10n.subscriptionFeatureStandardMessaging,
              l10n.subscriptionFeatureStandardNotifications,
              l10n.subscriptionFeatureAdFree,
            ],
            yearlyPrice: l10n.subscriptionNoAdsYearlyPrice,
            monthlyPrice: l10n.subscriptionNoAdsMonthlyPrice,
            buttonLabel: l10n.upgradeToNoAds,
          ),
          _buildPlanTab(
            planIndex: 1,
            plan: SubscriptionPlanType.premium,
            features: [
              l10n.hadikidNoAds,
              l10n.liveTracking,
              l10n.subscriptionFeatureAddedNotification,
              l10n.subscriptionFeatureAddedMessaging,
            ],
            yearlyPrice: l10n.subscriptionPremiumYearlyPrice,
            monthlyPrice: l10n.subscriptionPremiumMonthlyPrice,
            buttonLabel: l10n.upgradeToPremium,
          ),
        ],
      ),
    );
  }

  Widget _buildPlanTab({
    required int planIndex,
    required SubscriptionPlanType plan,
    required List<String> features,
    required String yearlyPrice,
    required String monthlyPrice,
    required String buttonLabel,
  }) {
    final l10n = context.l10n;
    final isYearly = _isYearlyByPlan[planIndex];
    final currentPlanLabel = _isLoadingPlan
        ? '--'
        : SubscriptionService.currentPlanLabel(l10n, _currentPlan);

    return SingleChildScrollView(
      padding: EdgeInsets.all(20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 4.h),
          ...features.map(
            (feature) => Padding(
              padding: EdgeInsets.only(bottom: 20.h),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/tick.svg',
                    width: 24.sp,
                    height: 24.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF3B8677),
                      BlendMode.srcIn,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Text(
                      feature,
                      style: AppTextStyles.social.copyWith(
                        color: const Color(0xFF0C0C0C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 20.h),
          Text(
            l10n.subscriptionBillingDescription,
            style: AppTextStyles.social.copyWith(
              color: const Color(0xFF424242),
            ),
          ),
          SizedBox(height: 32.h),
          Row(
            children: [
              Expanded(
                child: _billingOption(
                  price: yearlyPrice,
                  selected: isYearly,
                  onTap: () => setState(() => _isYearlyByPlan[planIndex] = true),
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: _billingOption(
                  price: monthlyPrice,
                  selected: !isYearly,
                  onTap: () =>
                      setState(() => _isYearlyByPlan[planIndex] = false),
                ),
              ),
            ],
          ),
          SizedBox(height: 40.h),
          PrimaryButton(
            text: buttonLabel,
            textColor: const Color(0xFFFCFCFC),
            height: 56.h,
            isLoading: _isPurchasing,
            onPressed: _isRestoring
                ? null
                : () => _onUpgradePressed(
                      plan: plan,
                      planIndex: planIndex,
                    ),
          ),
          SizedBox(height: 20.h),
          Center(
            child: Text(
              currentPlanLabel,
              textAlign: TextAlign.center,
              style: AppTextStyles.title.copyWith(
                color: const Color(0xFF424242),
              ),
            ),
          ),
          SizedBox(height: 40.h),
          Row(
            children: [
              Expanded(
                child: OutlineButton2(
                  text: l10n.packageDetailPage,
                  height: 56.h,
                  backgroundColor: Colors.white,
                  borderColor: AppColors.primary,
                  textColor: AppColors.primary,
                  fontSize: 13.sp,
                  onPressed: _launchPackageDetailPage,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(child: _buildRestoreButton(l10n)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRestoreButton(dynamic l10n) {
    return SizedBox(
      height: 56.h,
      child: OutlinedButton(
        onPressed: (_isPurchasing || _isRestoring) ? null : _onRestorePressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: AppColors.primary, width: 1.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
        child: _isRestoring
            ? SizedBox(
                width: 22.w,
                height: 22.w,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              )
            : Text(
                l10n.restorePurchases,
                textAlign: TextAlign.center,
                style: AppTextStyles.display.copyWith(
                  color: AppColors.primary,
                  fontSize: 13.sp,
                ),
              ),
      ),
    );
  }

  Widget _billingOption({
    required String price,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 32.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: const Color(0xFFFCFCFC),
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFE0E0E0),
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: const Color(0xFF3E9987).withValues(alpha: 0.15),
                    offset: const Offset(2, 4),
                    blurRadius: 20,
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            price,
            textAlign: TextAlign.center,
            style: AppTextStyles.social.copyWith(
              color: const Color(0xFF0C0C0C),
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
