import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../services/contact_service.dart';
import '../../services/profile_service.dart';
import '../inbox/chat_detail_screen.dart';

class CarpoolProfileScreen extends StatefulWidget {
  final Map<String, dynamic> familyData;
  final bool isReadOnly;
  final int? userId;

  const CarpoolProfileScreen({
    super.key,
    required this.familyData,
    this.isReadOnly = false,
    this.userId,
  });

  @override
  State<CarpoolProfileScreen> createState() => _CarpoolProfileScreenState();
}

class _CarpoolProfileScreenState extends State<CarpoolProfileScreen> {
  bool _isSendingInvite = false;
  String? _contactRequestStatus;
  bool _isLoading = false;
  Map<String, dynamic> _profileData = {};
  List<dynamic> _children = [];
  List<dynamic> _reviews = [];

  @override
  void initState() {
    super.initState();
    if (widget.familyData['isAccepted'] == true) {
      _contactRequestStatus = 'ACCEPTED';
    } else if (widget.familyData['sentRequest'] == true) {
      _contactRequestStatus = 'SENT_PENDING';
    } else {
      _contactRequestStatus = null;
    }
    _profileData = widget.familyData;
    if (widget.userId != null) _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() => _isLoading = true);
    final response = await ProfileService.getUserProfile(widget.userId!);
    if (response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      setState(() {
        _profileData = {
          'name': data['name'] ?? '',
          'image': data['profilePicture']?['url'] ?? '',
          'bio': data['bio'] ?? '',
          'rating': double.tryParse(data['rating']?.toString() ?? '0') ?? 0.0,
          'reviews': data['ratingCount'] ?? 0,
          'distance': '${data['distanceKm'] ?? 0} km away',
          'childrenCount': data['childrenCount'] ?? 0,
          'info': data['school']?['name'] ?? 'Community Member',
          'sentRequest': data['contactRequestStatus'] == 'ACCEPTED',
          'isFriend': data['isFriend'] ?? false,
          'carpoolCount': data['carpoolCount'] ?? 0,
          'publicEmail': data['publicEmail'],
          'publicPhone': data['publicPhone'] ?? data['phone'],
          'createdAt': data['createdAt'],
        };
        _children = data['children'] ?? [];
        _reviews = data['reviewsReceived'] ?? [];
        _contactRequestStatus = data['contactRequestStatus'] ?? _contactRequestStatus;
      });
    }
    setState(() => _isLoading = false);
  }

  Future<void> _sendInvite() async {
    if (widget.userId == null) return;
    setState(() => _isSendingInvite = true);

    final result = await ContactService.sendContactRequest(widget.userId!);

    if (mounted) {
      setState(() => _isSendingInvite = false);
      if (result['success'] == true) {
        setState(() => _contactRequestStatus = 'SENT_PENDING');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invitation sent!')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Failed to send invitation')),
        );
      }
    }
  }
  String _formatJoinDate(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return 'Joined recently';
    try {
      final dt = DateTime.parse(createdAt).toLocal();
      const months = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];
      return 'Joined ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return 'Joined recently';
    }
  }

  @override
  Widget build(BuildContext context) {

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final imageUrl = _profileData['image']?.toString().isNotEmpty == true
        ? _profileData['image'].toString()
        : widget.familyData['image']?.toString() ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Top green section + overlapping card ──
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  height: 243.h,
                  color: AppColors.primary,
                  width: double.infinity,
                  child: Padding(
                    padding: EdgeInsets.only(top: 48.h, left: 24.w),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: EdgeInsets.all(10.w),
                          decoration: const BoxDecoration(
                              color: Color(0x33FFFFFF),
                              shape: BoxShape.circle),
                          child: Icon(Icons.arrow_back, size: 20.sp, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // ── Card 1
            Transform.translate(
              offset: Offset(0, -140.r),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.37.w),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // কার্ডের মূল বডি
                    Container(
                      margin: EdgeInsets.only(top: 48.h),
                      padding: EdgeInsets.fromLTRB(24.37.w,  69.89.h, 24.37.w, 25.13.h),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                          boxShadow: AppColors.shadow),
                      child: Column(
                        children: [
                          Text(_profileData['name'] ?? widget.familyData['name'],
                              style: AppTextStyles.heading),
                          SizedBox(height: 8.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset( 'assets/icons/star_filled.svg', width: 20.sp, height: 20.sp,
                                  colorFilter: const ColorFilter.mode(Color(0xFFFE9A00), BlendMode.srcIn)),
                              SizedBox(width: 4.w),
                              RichText(
                                text: TextSpan(
                                  children: [
                                    TextSpan( text: '${_profileData['rating'] ?? widget.familyData['rating']} ',
                                        style: AppTextStyles.name.copyWith(fontWeight: FontWeight.w600)),
                                    TextSpan( text:'(${_profileData['reviews'] ?? widget.familyData['reviews']} reviews)',
                                        style: AppTextStyles.medium.copyWith(color: const Color(0xFF4A5565))),
                                  ],
                                ),
                              )
                            ],
                          ),
                          SizedBox(height: 10.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SvgPicture.asset( 'assets/icons/location.svg', width: 16.sp, height: 16.sp,
                                  colorFilter: const ColorFilter.mode(Color(0xFF4A5565), BlendMode.srcIn)),
                              SizedBox(width: 8.w),
                              Text('${_profileData['distance'] ?? widget.familyData['distance']}',
                                  style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565))),
                            ],
                          ),
                          SizedBox(height: 24.h),
                          Divider(color: Colors.grey.shade300, height: 2, thickness: 1),
                          _buildStats(),
                          SizedBox(height: 16.h),
                          _buildInviteButton(),
                        ],
                      ),
                    ),

                    //  (Avatar)
                    Positioned(
                      top: 0,
                      child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3.31),
                        boxShadow: AppColors.shadow),
                      child: imageUrl.startsWith('http')
                          ? CircleAvatar(
                        radius: 48.r,
                        backgroundImage: NetworkImage(imageUrl),
                        backgroundColor: const Color(0x3366B2A3),
                      )
                          : CircleAvatar(
                        radius: 48.r,
                        backgroundColor: const Color(0xFFE5E7EB),
                        child: SvgPicture.asset(
                          'assets/icons/person_outline.svg',
                          width: 48.sp,
                          height: 48.sp,
                          colorFilter: const ColorFilter.mode(
                              Color(0xFF99A1AF), BlendMode.srcIn),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -8,
                      right: -8,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: Colors.white, width: 3.31),
                        ),
                        child: SvgPicture.asset(
                          'assets/icons/privacy.svg',
                          width: 20.sp,
                          height: 20.sp,
                          colorFilter: const ColorFilter.mode(
                              Colors.white, BlendMode.srcIn),
                        ),
                      ),
                    ),
                    ]
                ),
              ),
                  ],
                ),
              ),
            ),


            // ── Card 2, 3, 4 ──
            Transform.translate(
              offset: Offset(0, -125.r),
              child: Padding(
              padding: EdgeInsets.fromLTRB(24.37.w, 0, 24.37.w, 24.37.h),
              child: Column(
                children: [
                  _sectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAbout(),
                        SizedBox(height: 24.37.h),
                        _buildInfo(),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  _sectionCard(child: _buildChildren()),
                  SizedBox(height: 12.h),
                  _sectionCard(child: _buildReviews()),
                ],
              ),
            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.37.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.26.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: child,
    );
  }

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(
          child: _statCard('assets/icons/carpool_outlined.svg',
              '${_profileData['carpoolCount'] ?? 0}', 'Total Carpools', const Color(0xFF66B2A3)),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _statCard('assets/icons/check.svg',
              '${_profileData['childrenCount'] ?? 0}', 'Children', const Color(0xFF00A63E)),
        ),
      ],
    );
  }

  Widget _statCard(
      String assetPath, String value, String label, Color iconColor) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 24.w),
      child: Column(
        children: [
          SvgPicture.asset(
            assetPath,
            width: 20.sp,
            height: 20.sp,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
          SizedBox(height: 2.h),
          Text(value, style: AppTextStyles.heading),
          SizedBox(height: 2.h),
          Text(label,
              style:
              AppTextStyles.school.copyWith(color: const Color(0xFF4A5565))),
        ],
      ),
    );
  }

  Widget _buildInviteButton() {
    final isPending = _contactRequestStatus == 'SENT_PENDING';
    final isAccepted = _contactRequestStatus == 'ACCEPTED';
    final isDisabled = isPending || isAccepted || _isSendingInvite;
    final String buttonText = isAccepted
        ? 'Connected'
        : isPending
        ? 'Already Invited'
        : _isSendingInvite
        ? 'Sending...'
        : 'Invite to Carpool';
    final Color bgColor = isDisabled ? const Color(0xFFE5E7EB) : AppColors.primary;
    final Color textColor = isDisabled ? const Color(0xFF6A7282) : Colors.white;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isDisabled ? null : _sendInvite, // ← API call
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 48.h,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Text(
                    buttonText,
                    key: ValueKey(buttonText),
                    style: AppTextStyles.medium.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 17.w),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ChatDetailScreen(
                  chatName: _profileData['name'] ?? widget.familyData['name'] ?? '',
                ),
              ),
            );
          },
          child: Container(
            height: 48.h,
            width: 48.h,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/chat.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                    Color(0xFF364153), BlendMode.srcIn),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAbout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About', style: AppTextStyles.name),
        SizedBox(height: 16.25.h),
        Text(
          _profileData['bio']?.isNotEmpty == true
              ? _profileData['bio']
              : 'No bio available.',
          style: AppTextStyles.label.copyWith(color: const Color(0xFF364153)),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _buildInfo() {
    final phone = _profileData['publicPhone']?.toString();
    final email = _profileData['publicEmail']?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoRow('assets/icons/school_outlined.svg',
            _profileData['info'] ?? widget.familyData['info'] ?? 'Community Member'),
        SizedBox(height: 14.h),
        _infoRow(
          'assets/icons/calender.svg',
          _formatJoinDate(_profileData['createdAt']?.toString()),
        ),

        if (email != null && email.isNotEmpty) ...[
          SizedBox(height: 14.h),
          _infoRow('assets/icons/email_outlined.svg', email),
        ],
        if (phone != null && phone.isNotEmpty) ...[
          SizedBox(height: 14.h),
          _infoRow('assets/icons/phone_outlined.svg', phone),
        ],
      ],
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _infoRow(String assetPath, String text) {
    return Row(
      children: [
        SvgPicture.asset(
          assetPath,
          width: 20.sp,
          height: 20.sp,
          colorFilter:
          const ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
        ),
        SizedBox(width: 12.w),
        Text(text,
            style:
            AppTextStyles.medium.copyWith(color: const Color(0xFF364153))),
      ],
    );
  }

  Widget _buildChildren() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Children', style: AppTextStyles.name),
        SizedBox(height: 16.h),
        if (_children.isEmpty)
          Text('No children added',
              style: AppTextStyles.school.copyWith(color: Colors.grey))
        else
          ..._children.map((child) {
            final grade = child['grade']?.toString().trim() ?? '';
            final displayGrade = grade.toLowerCase().contains('grade')
                ? grade
                : grade.isNotEmpty ? 'Grade $grade' : '';
            final photoUrl = child['photo']?['url']?.toString() ?? '';

            return Container(
              margin: EdgeInsets.only(bottom: 12.h),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(14.22.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(child['name'] ?? '',
                          style: AppTextStyles.cs.copyWith(
                              color: const Color(0xFF101828))),
                      SizedBox(height: 2.h),
                      Text(displayGrade,
                          style: AppTextStyles.school.copyWith(
                              color: const Color(0xFF4A5565))),
                    ],
                  ),
                  photoUrl.startsWith('http')
                      ? CircleAvatar(
                    radius: 20.r,
                    backgroundImage: NetworkImage(photoUrl),
                  )
                      : SvgPicture.asset(
                      'assets/icons/carpool_outlined.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFF99A1AF), BlendMode.srcIn)),
                ],
              ),
            );
          }),
      ],
    ).animate().fadeIn(delay: 400.ms);
  }


  Widget _buildReviews() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Reviews (${_reviews.length})', style: AppTextStyles.name),
        SizedBox(height: 16.25.h),
        if (_reviews.isEmpty)
          Text('No reviews yet',
              style: AppTextStyles.school.copyWith(color: Colors.grey))
        else
          ..._reviews.asMap().entries.map((entry) {
            final r = entry.value as Map<String, dynamic>;
            final isLast = entry.key == _reviews.length - 1;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(r['reviewer']?['name'] ?? 'Anonymous',
                        style: AppTextStyles.cs.copyWith(color: const Color(0xFF101828))),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(10.16.r),
                      ),
                      child: Row(
                        children: [
                          SvgPicture.asset('assets/icons/star_filled.svg',
                              width: 14.sp, height: 14.sp,
                              colorFilter: const ColorFilter.mode(Color(0xFFFE9A00), BlendMode.srcIn)),
                          SizedBox(width: 4.w),
                          Text('${r['rating'] ?? 0}',
                              style: AppTextStyles.action.copyWith(color: const Color(0xFFBB4D00))),
                        ],
                      ),
                    ),
                  ],
                ),
              SizedBox(height: 2.h),
                Text(r['time'] ?? '',
                  style: AppTextStyles.school
                      .copyWith(color: const Color(0xFF6A7282))),
              SizedBox(height: 8.h),
                Text(r['comment'] ?? '',
                  style: AppTextStyles.school
                      .copyWith(color: const Color(0xFF364153))),
              if (!isLast) ...[
                SizedBox(height: 16.h),
                Divider(
                    color: Colors.grey.shade300, height: 2, thickness: 1),
                SizedBox(height: 16.h),
              ],
            ],
          );
        }),
      ],
    ).animate().fadeIn(delay: 500.ms);
  }
}