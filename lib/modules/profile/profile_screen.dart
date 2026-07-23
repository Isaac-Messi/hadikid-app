import 'dart:io';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/profile/reviews_ratings_screen.dart';
import 'package:carpooling/modules/profile/subscription_screen.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../data/app_data.dart';
import '../../models/child_model.dart';
import '../../models/profile_model.dart';
import '../../services/carpool_service.dart';
import '../../services/child_service.dart';
import '../../services/profile_service.dart';
import '../../services/rating_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/custom_delete_dialog.dart';
import '../../widgets/logout_button.dart';
import '../carpools/contact_list_screen.dart';
import '../carpools/helpers/carpool_invite_helper.dart';
import 'app_settings_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'manage_children/child_detail_screen.dart';
import 'manage_children/manage_children_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ProfileModel? _profile;
  int _joinedCarpoolCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() => _isLoading = true);

    final myUserId = await AppStorage.getUserId();
    final results = await Future.wait([
      ProfileService.getProfile(),
      ChildService.getChildren(),
      CarpoolService.getMyCarpools(),
    ]);

    await AppData().fetchReceivedRatingStats();

    final profileResponse = results[0];
    final childrenResponse = results[1];
    final carpoolsResponse = results[2];

    if (profileResponse['success'] == true) {
      _profile = ProfileModel.fromJson(profileResponse);
    }

    if (childrenResponse['success'] == true) {
      final data = childrenResponse['data'] as List<dynamic>;
      AppData().children.value =
          data.map((e) => ChildModel.fromJson(e)).toList();
    }

    if (carpoolsResponse['success'] == true) {
      final data = carpoolsResponse['data'] as List<dynamic>? ?? [];
      _joinedCarpoolCount =
          CarpoolInviteHelper.countUserJoinedCarpools(data, myUserId);
    } else {
      _joinedCarpoolCount = 0;
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openEditProfile() async {
    final profile = _profile;
    if (_isLoading || profile == null) return;

    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(profile: profile),
      ),
    );
    if (updated == true && mounted) {
      await _fetchProfile();
    }
  }

  Future<void> _openChildDetail(ChildModel child) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChildDetailScreen(
          child: child,
          onDelete: () => _confirmDeleteChild(child, isFromDetailScreen: true),
        ),
      ),
    );

    if (!mounted) return;

    final childrenResponse = await ChildService.getChildren();
    if (childrenResponse['success'] == true) {
      final data = childrenResponse['data'] as List<dynamic>;
      AppData().children.value =
          data.map((e) => ChildModel.fromJson(e)).toList();
    }
  }

  void _confirmDeleteChild(
      ChildModel childToDelete, {
        bool isFromDetailScreen = false,
      }) {
    if (AppData().children.value.length <= 1) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(context.l10n.unableToDelete),
          content: Text(context.l10n.cannotDeleteLastChildMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.l10n.ok),
            ),
          ],
        ),
      );
      return;
    }

    CustomDeleteDialog.show(
      context: context,
      title: context.l10n.deleteChild,
      message: context.l10n.deleteChildConfirmMessage,
      onConfirm: () async {
        final response = await ChildService.deleteChild(childToDelete.id);
        if (response['success'] == true) {
          final updatedList = List<ChildModel>.from(AppData().children.value);
          updatedList.removeWhere((c) => c.id == childToDelete.id);
          AppData().children.value = updatedList;

          if (isFromDetailScreen && mounted) Navigator.pop(context);
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['message'] ?? context.l10n.failedToDelete),
            ),
          );
        }
      },
    );
  }


  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          ColoredBox(
            color: Colors.white,
            child: SizedBox(
              height: MediaQuery.paddingOf(context).top,
              width: double.infinity,
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // ── One gradient card (header + stats + premium) ──
                  _buildTopCard(context),

                  SizedBox(height: 24.h),

                  // ── Body sections ──
                  _buildMyChildren(context),
                  SizedBox(height: 24.h),
                  _buildSection(l10n.account, [

              _menuItem('assets/icons/person_outline.svg', l10n.editProfile,
                  onTap: _openEditProfile),

              _menuItem('assets/icons/contact_outlined.svg', l10n.myContactList,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ContactListScreen()))),

              _menuItem('assets/icons/carpool_outlined.svg', l10n.manageChildren,
                  onTap: () async {
                    await Navigator.push(context,
                        MaterialPageRoute(
                            builder: (_) => ManageChildrenScreen(
                              initialChildren: AppData().children.value,
                            )));
                    final childrenResponse = await ChildService.getChildren();
                    if (childrenResponse['success'] == true && mounted) {
                      final data = childrenResponse['data'] as List<dynamic>;
                      AppData().children.value =
                          data.map((e) => ChildModel.fromJson(e)).toList();
                    }
                  }),

              _menuItem('assets/icons/shield_outlined.svg', l10n.verificationStatus,
                  trailing: _verifiedBadge()),
            ]),

            SizedBox(height: 12.h),
            _buildSection(l10n.preferencesSection, [
              _menuItem('assets/icons/setting_outlined.svg', l10n.appSettings,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const AppSettingsScreen()))),

              _menuItem('assets/icons/lock.svg', l10n.passwordChange,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const ChangePasswordScreen()))),
            ]),

            SizedBox(height: 12.h),
            _buildSection(l10n.communitySection, [

              _menuItem('assets/icons/star_border.svg', l10n.reviewsAndRatings,
                  trailing: _ratingBadge(),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ReviewsRatingsScreen(),
                      ),
                    );
                    await AppData().fetchReceivedRatingStats();
                  }),

              _menuItem('assets/icons/premium.svg', l10n.subscriptions,
                  trailing: _upgradeBadge(),
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SubscriptionScreen()))),
            ]),

            SizedBox(height: 12.h),
            _buildSection(l10n.supportSection, [

              _menuItem('assets/icons/help_outline.svg', l10n.helpAndSupport,
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const HelpSupportScreen()))),
            ]),
            
            SizedBox(height: 20.h),
            const LogoutButton(),
            SizedBox(height: 30.h),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 4),
    ),
    );
  }

  // TOP GRADIENT CARD  (header + stats + premium banner)

  Widget _buildTopCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        top: 24.h,
        left: 24.w,
        right: 24.w,
        bottom: 24.h,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 1.0],
          colors: [
            Color(0xFF66B2A3),
            Color(0xFF2A8D79),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24.r),
          bottomRight: Radius.circular(24.r),
        ),
        boxShadow: AppColors.shadow,
      ),
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          : Column(
              children: [
                _buildProfileRow(),
                SizedBox(height: 24.h),
                _buildStatsRow(),
                SizedBox(height: 24.h),
                _buildPremiumBanner(context),
              ],
            ),
    );
  }

  // ── Profile row (avatar + name + email + verified badge) ──────────────────

  Widget _buildProfileRow() {
    if (_profile == null) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            CircleAvatar(
              radius: 40.r,
              backgroundColor: const Color(0x3366B2A3),
              backgroundImage: _profile!.profilePictureUrl != null
                  ? NetworkImage(_profile!.profilePictureUrl!) as ImageProvider
                  : null,
              child: _profile!.profilePictureUrl == null
                  ? Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.w),
                  color: const Color(0x3366B2A3),
                ),
                padding: EdgeInsets.all(12.w),
                child: SvgPicture.asset(
                  'assets/icons/person_outline.svg',
                  width: 40.w,
                  height: 40.w,
                  colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
                ),
              )
                  : null,
            ),
            Positioned(
              top: 52.h, left: 52.w,
              child: GestureDetector(
                onTap: _openEditProfile,
                child: Container(
                  width: 28.w, height: 28.w,
                  padding: EdgeInsets.all(6.w),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.2.w),
                  ),
                  child: SvgPicture.asset('assets/icons/edit_outlined.svg',
                      colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn)),
                ),
              ),
            ),
          ],
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_profile!.name ?? '',
                  style: AppTextStyles.heading.copyWith(color: Colors.white)),
              SizedBox(height: 4.h),
              Text(_profile!.phone ?? '',
                  style: AppTextStyles.dropHitText.copyWith(color: Colors.white)),
              SizedBox(height: 8.h),
              if (_profile!.isPhoneVerified == true ||
                  _profile!.isEmailVerified == true ||
                  _profile!.isFaceVerified == true)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6BB2A4),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset('assets/icons/shield_outlined.svg',
                          width: 16.sp, height: 16.sp,
                          colorFilter: const ColorFilter.mode(Color(0xFF5EE9B5), BlendMode.srcIn)),
                      SizedBox(width: 4.w),
                      Text(context.l10n.verifiedParent,
                          style: AppTextStyles.mark.copyWith(color: const Color(0xFF5EE9B5))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Stats row (3 frosted-glass cards) ─────────────────────────────────────

  Widget _buildStatsRow() {
    final l10n = context.l10n;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _statCard('$_joinedCarpoolCount', l10n.carpools),
          SizedBox(width: 12.w),
          ValueListenableBuilder<ReceivedRatingStats>(
            valueListenable: AppData().receivedRatingStats,
            builder: (context, stats, _) =>
                _statCard(stats.displayAverage, l10n.rating),
          ),
          SizedBox(width: 12.w),
          ValueListenableBuilder<List<ChildModel>>(
            valueListenable: AppData().children,
            builder: (context, list, _) =>
                _statCard('${list.length}', l10n.children),
          ),
        ],
      ),
    );
  }


  Widget _statCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 4.w),
        decoration: BoxDecoration(
          color: const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              value,
              textAlign: TextAlign.center,
              style: AppTextStyles.heading.copyWith(color: Colors.white),
            ),
            SizedBox(height: 2.h),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.time.copyWith(
                color: const Color(0xFFDBEAFE),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Premium banner (inside the card) ──────────────────────────────────────

  Widget _buildPremiumBanner(BuildContext context) {
    final l10n = context.l10n;

    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const SubscriptionScreen())),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: const Color(0x33FFFFFF),
          borderRadius: BorderRadius.circular(16.r)),
        child: Row(
          children: [
            // Crown icon in a circle
            Container(
              width: 40.w,
              height: 40.w,
              padding: EdgeInsets.all(10.w),
              decoration:const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle),
              child: SvgPicture.asset('assets/icons/premium.svg', width: 19.sp, height: 19.sp,
                  colorFilter: const ColorFilter.mode(Color(0xFF4A5565), BlendMode.srcIn))),
            SizedBox(width: 16.w),
            Expanded(
              child: Text(
                l10n.premiumMembership,
                textAlign: TextAlign.center,
                style: AppTextStyles.cs.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Upgrade pill
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C6),
                borderRadius: BorderRadius.circular(20.r)),
              child: Text(l10n.upgrade,
                style: AppTextStyles.status.copyWith(color: const Color(0xFFBB4D00)))),
          ],
        ),
      ),
    );
  }

  // BODY SECTIONS
  Widget _buildMyChildren(BuildContext context) {
    final l10n = context.l10n;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.myChildren,
                    style: AppTextStyles.name),
                GestureDetector(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ManageChildrenScreen()),
                    );
                    final childrenResponse = await ChildService.getChildren();
                    if (childrenResponse['success'] == true && mounted) {
                      final data = childrenResponse['data'] as List<dynamic>;
                      AppData().children.value =
                          data.map((e) => ChildModel.fromJson(e)).toList();
                    }
                  },
                  child: Text(l10n.manage, style: AppTextStyles.mark.copyWith(color: AppColors.primary)),
                ),
              ],
            ),
          ),

          // ── child card ──
          ValueListenableBuilder<List<ChildModel>>(
          valueListenable: AppData().children,
            builder: (context, childList, _) {
             if (childList.isEmpty) {
              return Text(l10n.noChildrenAddedYet, style: AppTextStyles.school);
                  }
             return Column(
               children: childList.map((child) {
                 return GestureDetector(
                   onTap: () => _openChildDetail(child),
                   behavior: HitTestBehavior.opaque,
                   child: Container(
                     margin: EdgeInsets.only(bottom: 10.h),
                     decoration: BoxDecoration(
                       color: Colors.white,
                       borderRadius: BorderRadius.circular(14.r),
                       boxShadow: [
                         BoxShadow(
                           color: Colors.black.withValues(alpha: 0.1),
                           blurRadius: 3,
                         ),
                       ],
                     ),
                     child: Padding(
                       padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                       child: Row(
                         children: [
                           CircleAvatar(
                             radius: 24.r,
                             backgroundColor: const Color(0x336DB3A5),
                             backgroundImage:
                             child.photoUrl != null && child.photoUrl!.isNotEmpty
                                 ? NetworkImage(child.photoUrl!) as ImageProvider
                                 : child.photoPath != null &&
                                 child.photoPath!.isNotEmpty
                                 ? FileImage(File(child.photoPath!))
                             as ImageProvider
                                 : null,
                             child: (child.photoUrl == null && child.photoPath == null)
                                 ? SvgPicture.asset(
                               'assets/icons/person_outline.svg',
                               width: 24.sp,
                               height: 24.sp,
                               colorFilter: const ColorFilter.mode(
                                 Color(0xFF66B2A3),
                                 BlendMode.srcIn,
                               ),
                             )
                                 : null,
                           ),
                           SizedBox(width: 16.w),
                           Column(
                             crossAxisAlignment: CrossAxisAlignment.start,
                             children: [
                               Text(
                                 child.fullName,
                                 style: AppTextStyles.name.copyWith(height: 1.5),
                               ),
                               SizedBox(height: 1.h),
                               Text(
                                 child.grade,
                                 style: AppTextStyles.school
                                     .copyWith(color: const Color(0xFF4A5565)),
                               ),
                             ],
                           ),
                         ],
                       ),
                     ),
                   ),
                 );
               }).toList(),
             );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> items) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: Text(title,
                style: AppTextStyles.name)),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              boxShadow: AppColors.softCardShadow),
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  items[i],
                  if (i < items.length - 1)
                    Divider(color: Colors.grey.shade300, height: 2, thickness: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuItem(String svgIcon, String label,
      {Widget? trailing, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap ?? () {},
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              decoration:const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle),
              child: SvgPicture.asset(svgIcon,height: 20.sp, width: 20.sp,
                colorFilter: const ColorFilter.mode(Color(0xFF4A5565), BlendMode.srcIn))),
            SizedBox(width: 16.w),
            Expanded(child: Text(label, style: AppTextStyles.display.copyWith(color: const Color(0xFF101828)))),
            trailing ??
                Icon(Icons.arrow_forward_ios, size: 20.sp, color: const Color(0xFF99A1AF)),
          ],
        ),
      ),
    );
  }

  // ─── Trailing helpers ─────────────────────────────────────────────────────

  Widget _verifiedBadge() => Container(
    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: const Color(0xFFD0FAE5),
      borderRadius: BorderRadius.circular(20.r)),
    child: Text(context.l10n.verified,
        style: AppTextStyles.status.copyWith(color: AppColors.primary)),
  );


  Widget _ratingBadge() => ValueListenableBuilder<ReceivedRatingStats>(
        valueListenable: AppData().receivedRatingStats,
        builder: (context, stats, _) => Row(
          children: [
            SvgPicture.asset(
              'assets/icons/star_filled.svg',
              width: 16.sp,
              height: 16.sp,
              colorFilter: const ColorFilter.mode(
                Color(0xFFFE9A00),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 4.w),
            Text(
              stats.displayAverage,
              style: AppTextStyles.cs.copyWith(color: const Color(0xFF101828)),
            ),
            SizedBox(width: 12.w),
            Icon(Icons.arrow_forward_ios,
                size: 20.sp, color: const Color(0xFF99A1AF)),
          ],
        ),
      );

  Widget _upgradeBadge() => Container(
    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
    decoration: BoxDecoration(
      color:const Color(0xFFFEF3C6),
      borderRadius: BorderRadius.circular(20.r)),
    child: Text(context.l10n.upgrade,
        style: AppTextStyles.status.copyWith(color:const Color(0xFFBB4D00))),
  );
}