import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../services/carpool_service.dart';
import '../../services/contact_service.dart';
import '../../services/conversation_service.dart';
import '../../services/profile_service.dart';
import '../inbox/chat_detail_screen.dart';
import 'helpers/carpool_l10n_helper.dart';
import 'helpers/profile_contact_invite_helper.dart';
import 'helpers/profile_carpool_invite_helper.dart';
import 'helpers/carpool_invite_helper.dart';
import 'invite_to_carpool_screen.dart';
import 'widgets/user_avatar.dart';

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
  bool _isLoading = false;
  bool _isLoadingInviteState = true;
  bool _isSendingContactInvite = false;
  bool _hasInvitableCarpools = false;
  bool _hasAnyCarpools = false;
  int _joinedCarpoolCount = 0;
  Map<String, dynamic> _profileData = {};
  List<dynamic> _children = [];
  List<dynamic> _reviews = [];

  ProfileContactStatus get _contactStatus =>
      ProfileContactInviteHelper.resolve(
        profileData: _profileData,
        familyData: widget.familyData,
      );

  @override
  void initState() {
    super.initState();
    _profileData = Map<String, dynamic>.from(widget.familyData);
    final seededCount =
        CarpoolInviteHelper.readFamilyJoinedCarpoolCount(widget.familyData);
    if (seededCount != null) {
      _joinedCarpoolCount = seededCount;
    }
    _initialize();
  }

  Future<void> _initialize() async {
    if (widget.userId == null) {
      if (mounted) setState(() => _isLoadingInviteState = false);
      return;
    }

    await _fetchProfile(showFullScreenLoader: true);
    if (mounted) await _loadCarpoolInviteState();
  }

  Future<void> _refreshAll() async {
    if (widget.userId == null) return;
    await _fetchProfile();
    if (mounted) await _loadCarpoolInviteState();
  }

  Future<void> _fetchProfile({bool showFullScreenLoader = false}) async {
    if (showFullScreenLoader) setState(() => _isLoading = true);

    final myUserId = await AppStorage.getUserId();
    final targetUserId = widget.userId;
    final isSelf = myUserId != null &&
        targetUserId != null &&
        myUserId == targetUserId.toString();

    final results = await Future.wait([
      ProfileService.getUserProfile(widget.userId!),
      CarpoolService.getMyCarpools(),
      if (!isSelf) ContactService.getContacts(),
    ]);

    final response = results[0];
    final carpoolsResult = results[1];
    final contactsResult =
        !isSelf && results.length > 2 ? results[2] : null;

    if (!mounted) return;

    if (response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      final contactStatus = data['contactRequestStatus']?.toString();
      final children = data['children'] as List<dynamic>? ?? [];
      final childrenCount = CarpoolInviteHelper.resolveChildrenCount({
        ...data,
        'children': children,
      });

      final contacts = contactsResult != null &&
              contactsResult['success'] == true
          ? CarpoolInviteHelper.extractContactsList(contactsResult['data'])
          : <dynamic>[];

      final carpools = carpoolsResult['success'] == true
          ? carpoolsResult['data'] as List<dynamic>? ?? []
          : <dynamic>[];

      final joinedCarpoolCount =
          CarpoolInviteHelper.resolveViewedUserJoinedCarpoolCount(
        myUserId: myUserId,
        targetUserId: targetUserId,
        profileData: data,
        contacts: contacts,
        myCarpools: carpools,
        familyData: widget.familyData,
      );

      if (!mounted) return;

      setState(() {
        _joinedCarpoolCount = joinedCarpoolCount;
        _profileData = {
          'name': data['name'] ?? '',
          'image': data['profilePicture']?['url'] ?? '',
          'bio': data['bio'] ?? '',
          'rating': double.tryParse(data['rating']?.toString() ?? '0') ?? 0.0,
          'reviews': data['ratingCount'] ?? 0,
          'distanceKm': data['distanceKm'] ?? 0,
          'distance': '${data['distanceKm'] ?? 0} km away',
          'childrenCount': childrenCount,
          'info': data['school']?['name'] ?? context.l10n.communityMember,
          'contactRequestStatus': contactStatus,
          'sentRequest': contactStatus == 'SENT_PENDING',
          'isAccepted': contactStatus == 'ACCEPTED',
          'isFriend': data['isFriend'] ?? false,
          'carpoolCount': joinedCarpoolCount,
          'publicEmail': data['publicEmail'],
          'publicPhone': data['publicPhone'] ?? data['phone'],
          'createdAt': data['createdAt'],
        };
        _children = children;
        _reviews = data['reviewsReceived'] ?? [];
      });
    }

    if (showFullScreenLoader) setState(() => _isLoading = false);
  }

  Future<void> _loadCarpoolInviteState() async {
    if (widget.userId == null) return;

    if (_contactStatus != ProfileContactStatus.accepted) {
      if (mounted) {
        setState(() {
          _hasAnyCarpools = false;
          _hasInvitableCarpools = false;
          _isLoadingInviteState = false;
        });
      }
      return;
    }

    setState(() => _isLoadingInviteState = true);

    final results = await Future.wait([
      CarpoolService.getMyCarpools(),
      CarpoolService.getOutgoingInvites(),
    ]);

    if (!mounted) return;

    final carpoolsResult = results[0];
    final outgoingResult = results[1];

    if (carpoolsResult['success'] == true) {
      final data = carpoolsResult['data'] as List<dynamic>? ?? [];
      final outgoing = outgoingResult['success'] == true
          ? outgoingResult['data'] as List<dynamic>? ?? []
          : <dynamic>[];

      final invitable = ProfileCarpoolInviteHelper.filterInvitableCarpools(
        carpools: data,
        targetUserId: widget.userId!,
        outgoingInvites: outgoing,
      );

      setState(() {
        _hasAnyCarpools = data.isNotEmpty;
        _hasInvitableCarpools = invitable.isNotEmpty;
        _isLoadingInviteState = false;
      });
    } else {
      setState(() => _isLoadingInviteState = false);
    }
  }

  Future<void> _openCarpoolInvitePicker() async {
    if (widget.userId == null || !_hasInvitableCarpools) return;

    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => InviteToCarpoolScreen(
          targetUserId: widget.userId!,
          targetName: _profileData['name']?.toString() ??
              widget.familyData['name']?.toString() ??
              context.l10n.parent,
        ),
      ),
    );

    if (sent == true) {
      await _loadCarpoolInviteState();
    }
  }

  Future<void> _sendContactInvite() async {
    if (widget.userId == null || _isSendingContactInvite) return;

    setState(() => _isSendingContactInvite = true);

    final result = await ContactService.sendContactRequest(widget.userId!);

    if (!mounted) return;

    setState(() => _isSendingContactInvite = false);

    if (result['success'] == true) {
      setState(() {
        _profileData = {
          ..._profileData,
          'contactRequestStatus': 'SENT_PENDING',
          'sentRequest': true,
          'isAccepted': false,
        };
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.invitationSent)),
      );
      await _fetchProfile();
      if (mounted) await _loadCarpoolInviteState();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? context.l10n.failedToSendInvitation),
        ),
      );
    }
  }

  VoidCallback? _inviteButtonAction(ProfileContactStatus contactStatus) {
    if (contactStatus == ProfileContactStatus.none) {
      return _isSendingContactInvite ? null : _sendContactInvite;
    }
    if (contactStatus == ProfileContactStatus.accepted &&
        !_isLoadingInviteState &&
        _hasInvitableCarpools) {
      return _openCarpoolInvitePicker;
    }
    return null;
  }
  String _formatJoinDate(String? createdAt) {
    if (createdAt == null || createdAt.isEmpty) return context.l10n.joinedRecently;
    try {
      final dt = DateTime.parse(createdAt).toLocal();
      final months = CarpoolL10nHelper.monthNamesFull(context.l10n);
      return context.l10n.joinedMonthYear(months[dt.month - 1], '${dt.year}');
    } catch (_) {
      return context.l10n.joinedRecently;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.white,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFFF9FAFB),
          body: Column(
            children: [
              ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  height: MediaQuery.paddingOf(context).top,
                  width: double.infinity,
                ),
              ),
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          ),
        ),
      );
    }

    final displayName = _profileData['name']?.toString() ??
        widget.familyData['name']?.toString() ??
        '';
    final imageUrl = _profileData['image']?.toString().isNotEmpty == true
        ? _profileData['image'].toString()
        : widget.familyData['image']?.toString() ?? '';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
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
            child: RefreshIndicator(
        onRefresh: _refreshAll,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                    padding: EdgeInsets.only(top: 16.h, left: 24.w),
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
                          SizedBox(height: 10.h),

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
                                    TextSpan( text: context.l10n.reviewsInParens('${_profileData['reviews'] ?? widget.familyData['reviews']}'),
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
                              Text(
                                context.l10n.kmAway(
                                  (_profileData['distanceKm'] ??
                                          widget.familyData['distanceKm'] ??
                                          0)
                                      .toString(),
                                ),
                                  style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565))),
                            ],
                          ),
                          SizedBox(height: 24.h),
                          Divider(color: Colors.grey.shade300, height: 2, thickness: 1),
                          _buildStats(),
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
                      child: UserAvatar(
                        userId: widget.userId,
                        imageUrl: imageUrl,
                        fallbackName: displayName,
                        radius: 56.r,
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
              '$_joinedCarpoolCount', context.l10n.totalCarpools, const Color(0xFF66B2A3)),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _statCard('assets/icons/check.svg',
              '${_profileData['childrenCount'] ?? 0}', context.l10n.children, const Color(0xFF00A63E)),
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

  Future<void> _openChat() async {
    final targetUserId = widget.userId;
    if (targetUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.chatNotAvailable)),
      );
      return;
    }

    final chatName = _profileData['name']?.toString() ??
        widget.familyData['name']?.toString() ??
        context.l10n.chat;
    final imageUrl = _profileData['image']?.toString().isNotEmpty == true
        ? _profileData['image'].toString()
        : widget.familyData['image']?.toString() ?? '';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final myUserId = await AppStorage.getUserId();
    final conversationId =
        await ConversationService.findDirectConversationWithUser(targetUserId);

    if (!mounted) return;
    Navigator.pop(context);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          chatName: chatName,
          conversationId: conversationId,
          recipientId: conversationId == null ? targetUserId : null,
          myUserId: myUserId,
          chatData: {
            'name': chatName,
            'image': imageUrl,
            if (conversationId != null) 'id': conversationId,
          },
        ),
      ),
    );
  }

  Widget _buildInviteButton() {
    if (widget.isReadOnly) return const SizedBox.shrink();

    final contactStatus = _contactStatus;
    final String buttonText;
    final bool isDisabled;
    final VoidCallback? onTap = _inviteButtonAction(contactStatus);

    switch (contactStatus) {
      case ProfileContactStatus.none:
        buttonText =
            _isSendingContactInvite ? context.l10n.sending : context.l10n.inviteToContact;
        isDisabled = _isSendingContactInvite;
        break;
      case ProfileContactStatus.pending:
        buttonText = context.l10n.invitationPending;
        isDisabled = true;
        break;
      case ProfileContactStatus.accepted:
        if (_isLoadingInviteState) {
          buttonText = context.l10n.loading;
          isDisabled = true;
        } else if (!_hasAnyCarpools) {
          buttonText = context.l10n.noCarpools;
          isDisabled = true;
        } else if (!_hasInvitableCarpools) {
          buttonText = context.l10n.alreadyInvited;
          isDisabled = true;
        } else {
          buttonText = context.l10n.inviteToCarpool;
          isDisabled = false;
        }
        break;
    }

    final Color bgColor =
        isDisabled ? const Color(0xFFE5E7EB) : AppColors.primary;
    final Color textColor =
        isDisabled ? const Color(0xFF6A7282) : Colors.white;

    return Padding(
      padding: EdgeInsets.only(top: 24.h),
      child: Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: isDisabled ? null : onTap,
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
          onTap: _openChat,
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
      ),
    );
  }

  Widget _buildAbout() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.about, style: AppTextStyles.name),
        SizedBox(height: 16.25.h),
        Text(
          _profileData['bio']?.isNotEmpty == true
              ? _profileData['bio']
              : context.l10n.noBioAvailable,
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
            (_profileData['info'] ?? widget.familyData['info']) == 'Community Member'
                ? context.l10n.communityMember
                : (_profileData['info'] ?? widget.familyData['info'] ?? context.l10n.communityMember)),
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
        Text(context.l10n.children, style: AppTextStyles.name),
        SizedBox(height: 16.h),
        if (_children.isEmpty)
          Text(context.l10n.noChildrenAdded,
              style: AppTextStyles.school.copyWith(color: Colors.grey))
        else
          ..._children.map((child) {
            final grade = child['grade']?.toString().trim() ?? '';
            final displayGrade = grade.toLowerCase().contains('grade')
                ? grade
                : grade.isNotEmpty
                    ? context.l10n.gradeLabel(grade)
                    : '';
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
        Text(context.l10n.reviewsCount(_reviews.length), style: AppTextStyles.name),
        SizedBox(height: 16.25.h),
        if (_reviews.isEmpty)
          Text(context.l10n.noReviewsYet,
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
                    Text(r['reviewer']?['name'] ?? context.l10n.anonymous,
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