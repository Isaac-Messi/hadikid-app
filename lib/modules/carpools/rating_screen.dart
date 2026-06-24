import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/services/rating_service.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import 'helpers/carpool_l10n_helper.dart';
import 'my_carpools_screen.dart';

class RatingScreen extends StatefulWidget {
  final Map<String, dynamic> driverInfo;
  final String tripTitle;
  final String date;
  final String? carpoolId;
  final bool isEditMode;
  final String? ratingId;
  final int? initialRating;
  final String? initialComment;

  const RatingScreen({
    super.key,
    required this.driverInfo,
    required this.tripTitle,
    required this.date,
    this.carpoolId,
    this.isEditMode = false,
    this.ratingId,
    this.initialRating,
    this.initialComment,
  });

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _rating = 0;
  bool _isSubmitting = false;

  final _reviewCtrl = TextEditingController();
  final List<String> _quickFeedback = [
    'Punctual',
    'Safe Driver',
    'Friendly',
    'Clean Vehicle',
    'Good with Kids',
    'Professional',
  ];
  final Set<String> _selectedFeedback = {};

  int? get _subjectId {
    return int.tryParse(
      widget.driverInfo['subjectId']?.toString() ??
          widget.driverInfo['userId']?.toString() ??
          '',
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialRating != null && widget.initialRating! > 0) {
      _rating = widget.initialRating!;
    }
    final initialComment = widget.initialComment?.trim() ?? '';
    if (initialComment.isNotEmpty) {
      _applyInitialComment(initialComment);
    }
  }

  void _applyInitialComment(String comment) {
    const quickPrefix = '\n\nQuick feedback: ';
    final prefixIndex = comment.indexOf(quickPrefix);

    if (prefixIndex >= 0) {
      _reviewCtrl.text = comment.substring(0, prefixIndex).trim();
      final tags = comment
          .substring(prefixIndex + quickPrefix.length)
          .split(', ')
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty);
      for (final tag in tags) {
        if (_quickFeedback.contains(tag)) {
          _selectedFeedback.add(tag);
        }
      }
      return;
    }

    _reviewCtrl.text = comment;
  }

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  ImageProvider _driverAvatarImage() {
    final avatar = widget.driverInfo['avatar']?.toString() ?? '';

    if (avatar.startsWith('http')) {
      return NetworkImage(avatar);
    }
    if (avatar.startsWith('assets/')) {
      return AssetImage(avatar);
    }
    return const AssetImage('assets/images/avatar1.jpg');
  }

  String? _buildComment() {
    final review = _reviewCtrl.text.trim();
    final tags = _selectedFeedback.toList()..sort();

    if (review.isEmpty && tags.isEmpty) return null;
    if (tags.isEmpty) return review;
    if (review.isEmpty) return tags.join(', ');
    return '$review\n\nQuick feedback: ${tags.join(', ')}';
  }

  Future<void> _submitRating() async {
    if (_rating == 0 || _isSubmitting) return;

    final subjectId = _subjectId;
    if (subjectId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.driverIdNotFound)),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final result = await RatingService.rateUser(
        subjectId: subjectId,
        rating: _rating,
        comment: _buildComment(),
        carpoolId: widget.carpoolId,
      );

      if (!mounted) return;

      if (result['success'] == true) {
        if (widget.isEditMode) {
          Navigator.pop(context, true);
        } else {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MyCarpoolsScreen()),
            (route) => false,
          );
        }
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? context.l10n.failedToSubmitRating,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.failedWithError(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
        title: Text(
          widget.isEditMode ? context.l10n.editYourRating : context.l10n.rateYourExperience,
          style: AppTextStyles.heading,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Divider(
            color: Colors.grey.shade300,
            height: 2,
            thickness: 2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.26.r),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFDBEAFE),
                        width: 3,
                      ),
                    ),
                    child: CircleAvatar(
                      radius: 48.r,
                      backgroundColor:
                      AppColors.primary.withValues(alpha: 0.15),
                      backgroundImage: _driverAvatarImage(),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Text(
                    widget.driverInfo['name'] ?? context.l10n.unknownDriver,
                    style: AppTextStyles.tagline,
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    widget.tripTitle,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF4A5565),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(widget.date, style: AppTextStyles.notice),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.26.r),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                children: [
                  Text(
                    context.l10n.howWasExperience,
                    style: AppTextStyles.name,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      5,
                          (i) => GestureDetector(
                        onTap: _isSubmitting
                            ? null
                            : () => setState(() => _rating = i + 1),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6.w),
                          child: SvgPicture.asset(
                            i < _rating
                                ? 'assets/icons/star_filled.svg'
                                : 'assets/icons/star_border.svg',
                            width: 48.sp,
                            height: 48.sp,
                            colorFilter: ColorFilter.mode(
                              i < _rating
                                  ? Colors.amber
                                  : const Color(0xFFD1D5DC),
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    _rating == 0 ? context.l10n.tapStarToRate : context.l10n.ratingOutOfFive('$_rating'),
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF6A7282),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.26.r),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.writeReviewOptional, style: AppTextStyles.name),
                  SizedBox(height: 12.h),
                  AppTextField(
                    controller: _reviewCtrl,
                    hintText: context.l10n.shareExperienceHint,
                    maxLines: 4,
                    borderRadius: 14,
                    fillColor: const Color(0xFFFFFFFF),
                    borderColor: const Color(0xFFD1D5DC),
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    context.l10n.beRespectfulFeedback,
                    style: AppTextStyles.notice,
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            Container(
              width: double.infinity,
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.26.r),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.quickFeedback, style: AppTextStyles.name),
                  SizedBox(height: 12.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: _quickFeedback.map((f) {
                      final selected = _selectedFeedback.contains(f);
                      return GestureDetector(
                        onTap: _isSubmitting
                            ? null
                            : () => setState(() {
                          selected
                              ? _selectedFeedback.remove(f)
                              : _selectedFeedback.add(f);
                        }),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 15.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            CarpoolL10nHelper.feedbackLabel(context.l10n, f),
                            style: AppTextStyles.mark.copyWith(
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF364153),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),

            PrimaryButton(
              text: widget.isEditMode ? context.l10n.updateRating : context.l10n.submitRating,
              isLoading: _isSubmitting,
              textColor:
              _rating == 0 ? const Color(0xFF6A7282) : Colors.white,
              backgroundColor: _rating == 0
                  ? const Color(0xFFD1D5DC)
                  : AppColors.primary,
              disabledBackgroundColor: _rating == 0
                  ? const Color(0xFFD1D5DC)
                  : AppColors.primaryLight,
              icon: SvgPicture.asset(
                'assets/icons/send.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: ColorFilter.mode(
                  _rating == 0 ? const Color(0xFF6A7282) : Colors.white,
                  BlendMode.srcIn,
                ),
              ),
              onPressed: _rating == 0 || _isSubmitting ? null : _submitRating,
            ),
            if (_rating == 0)
              Padding(
                padding: EdgeInsets.only(top: 8.h),
                child: Text(
                  context.l10n.pleaseSelectRating,
                  style: AppTextStyles.school.copyWith(
                    color: const Color(0xFF6A7282),
                  ),
                ),
              ),
            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }
}