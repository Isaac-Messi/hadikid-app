import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/services/rating_service.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../data/app_data.dart';
import '../carpools/carpool_profile_screen.dart';
import '../carpools/rating_screen.dart';

class ReviewsRatingsScreen extends StatefulWidget {
  const ReviewsRatingsScreen({super.key});

  @override
  State<ReviewsRatingsScreen> createState() => _ReviewsRatingsScreenState();
}

class _ReviewsRatingsScreenState extends State<ReviewsRatingsScreen>
    with SingleTickerProviderStateMixin {
  static const _sortRecent = 'recent';
  static const _sortHighest = 'highest';

  late TabController _tabController;

  String _selectedSort = _sortRecent;
  bool _positiveOnly = false;

  bool _isLoadingIncoming = true;
  bool _isLoadingOutgoing = true;

  List<Map<String, dynamic>> _incomingReviews = [];
  List<Map<String, dynamic>> _outgoingReviews = [];

  Map<int, int> _incomingBreakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
  Map<int, int> _outgoingBreakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

  int _incomingTotal = 0;
  int _outgoingTotal = 0;

  bool get _isIncomingTab => _tabController.index == 0;

  List<Map<String, dynamic>> get _activeReviews =>
      _isIncomingTab ? _incomingReviews : _outgoingReviews;

  Map<int, int> get _activeBreakdown =>
      _isIncomingTab ? _incomingBreakdown : _outgoingBreakdown;

  int get _activeTotal => _isIncomingTab ? _incomingTotal : _outgoingTotal;

  List<Map<String, dynamic>> get _filtered {
    List<Map<String, dynamic>> list = List.from(_activeReviews);

    if (_positiveOnly) {
      list = list.where((r) => (r['rating'] as int) >= 4).toList();
    }

    if (_selectedSort == _sortHighest) {
      list.sort((a, b) => (b['rating'] as int).compareTo(a['rating'] as int));
    } else {
      list.sort((a, b) {
        final aDate = DateTime.tryParse(a['createdAt']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = DateTime.tryParse(b['createdAt']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
    }

    return list;
  }

  double get _averageRating => _averageFromBreakdown(_activeBreakdown);

  int get _totalReviews => _activeTotal;

  int get _positiveCount {
    final dist = _activeBreakdown;
    return (dist[5] ?? 0) + (dist[4] ?? 0);
  }

  int get _positivePercent {
    if (_totalReviews == 0) return 0;
    return (_positiveCount * 100 / _totalReviews).round();
  }

  Map<int, int> get _dynamicStarDist => _activeBreakdown;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });
    _loadIncomingReviews();
    _loadOutgoingReviews();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadIncomingReviews() async {
    setState(() => _isLoadingIncoming = true);

    final result = await RatingService.getReceivedRatings(page: 1, limit: 50);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as List<dynamic>? ?? [];
      final stats = RatingService.parseReceivedStats(result);

      setState(() {
        _incomingReviews =
            data.map((e) => _parseIncomingReview(e as Map<String, dynamic>)).toList();
        _incomingBreakdown = _parseBreakdown(
          result['meta'] as Map<String, dynamic>? ?? {},
        );
        if (_incomingBreakdown.values.every((v) => v == 0) &&
            _incomingReviews.isNotEmpty) {
          _incomingBreakdown = _breakdownFromReviews(_incomingReviews);
        }
        _incomingTotal = stats.total;
        _isLoadingIncoming = false;
      });

      AppData().receivedRatingStats.value = stats;
    } else {
      setState(() => _isLoadingIncoming = false);
    }
  }

  Future<void> _loadOutgoingReviews() async {
    setState(() => _isLoadingOutgoing = true);

    final result = await RatingService.getGivenRatings(page: 1, limit: 50);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as List<dynamic>? ?? [];
      final pagination =
          result['pagination'] as Map<String, dynamic>? ?? {};
      final meta = result['meta'] as Map<String, dynamic>? ?? {};

      setState(() {
        _outgoingReviews =
            data.map((e) => _parseOutgoingReview(e as Map<String, dynamic>)).toList();
        _outgoingBreakdown = _parseBreakdown(meta);
        if (_outgoingBreakdown.values.every((v) => v == 0)) {
          _outgoingBreakdown = _breakdownFromReviews(_outgoingReviews);
        }
        _outgoingTotal = pagination['total'] ?? _outgoingReviews.length;
        _isLoadingOutgoing = false;
      });
    } else {
      setState(() => _isLoadingOutgoing = false);
    }
  }

  Map<String, dynamic> _parseIncomingReview(Map<String, dynamic> json) {
    final reviewer = json['reviewer'] as Map<String, dynamic>? ?? {};
    final profilePicture =
        reviewer['profilePicture'] as Map<String, dynamic>? ?? {};
    final reviewerName = reviewer['name']?.toString() ?? context.l10n.someone;
    final carpool = json['carpool'] as Map<String, dynamic>? ?? {};

    return {
      'ratingId': json['id']?.toString() ?? '',
      'reviewerId': reviewer['id'],
      'reviewerName': reviewerName,
      'avatarUrl': profilePicture['url']?.toString(),
      'date': _formatReviewDate(json['createdAt']?.toString()),
      'rating': int.tryParse(json['rating']?.toString() ?? '') ?? 0,
      'comment': json['comment']?.toString() ?? '',
      'createdAt': json['createdAt']?.toString() ?? '',
      'carpoolId': json['carpoolId']?.toString() ?? carpool['id']?.toString(),
      'tripTitle': carpool['title']?.toString() ??
          json['carpoolTitle']?.toString() ??
          context.l10n.carpoolTripLabel,
    };
  }

  Map<String, dynamic> _parseOutgoingReview(Map<String, dynamic> json) {
    final subject = json['subject'] as Map<String, dynamic>? ?? {};
    final profilePicture =
        subject['profilePicture'] as Map<String, dynamic>? ?? {};
    final subjectName = subject['name']?.toString() ?? context.l10n.userLabel;
    final carpool = json['carpool'] as Map<String, dynamic>? ?? {};

    return {
      'ratingId': json['id']?.toString() ?? '',
      'subjectId': subject['id'],
      'subjectName': subjectName,
      'avatarUrl': profilePicture['url']?.toString(),
      'date': _formatReviewDate(json['createdAt']?.toString()),
      'rating': int.tryParse(json['rating']?.toString() ?? '') ?? 0,
      'comment': json['comment']?.toString() ?? '',
      'createdAt': json['createdAt']?.toString() ?? '',
      'carpoolId': json['carpoolId']?.toString() ?? carpool['id']?.toString(),
      'tripTitle': carpool['title']?.toString() ??
          json['carpoolTitle']?.toString() ??
          context.l10n.carpoolTripLabel,
    };
  }

  Map<int, int> _parseBreakdown(Map<String, dynamic> meta) {
    final dist = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    final breakdown = meta['ratingBreakdown'] as Map<String, dynamic>?;
    if (breakdown == null) return dist;

    breakdown.forEach((key, value) {
      final star = int.tryParse(key);
      if (star != null && dist.containsKey(star)) {
        dist[star] = (value as num?)?.toInt() ?? 0;
      }
    });

    return dist;
  }

  Map<int, int> _breakdownFromReviews(List<Map<String, dynamic>> reviews) {
    final dist = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final r in reviews) {
      final star = r['rating'] as int? ?? 0;
      if (dist.containsKey(star)) {
        dist[star] = (dist[star] ?? 0) + 1;
      }
    }
    return dist;
  }

  double _averageFromBreakdown(Map<int, int> dist) {
    var total = 0;
    var weighted = 0;
    dist.forEach((star, count) {
      total += count;
      weighted += star * count;
    });
    if (total == 0) return 0;
    return weighted / total;
  }

  String _monthName(int month) {
    final l10n = context.l10n;
    switch (month) {
      case 1: return l10n.monthJanuary;
      case 2: return l10n.monthFebruary;
      case 3: return l10n.monthMarch;
      case 4: return l10n.monthApril;
      case 5: return l10n.monthMay;
      case 6: return l10n.monthJune;
      case 7: return l10n.monthJuly;
      case 8: return l10n.monthAugust;
      case 9: return l10n.monthSeptember;
      case 10: return l10n.monthOctober;
      case 11: return l10n.monthNovember;
      case 12: return l10n.monthDecember;
      default: return '';
    }
  }

  String _formatReviewDate(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${_monthName(dt.month)} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  Future<void> _refreshCurrentTab() async {
    if (_isIncomingTab) {
      await _loadIncomingReviews();
    } else {
      await _loadOutgoingReviews();
    }
  }

  void _onReviewTap(Map<String, dynamic> review) {
    if (_isIncomingTab) {
      _openReviewerProfile(review);
      return;
    }
    _openEditRating(review);
  }

  void _openReviewerProfile(Map<String, dynamic> review) {
    final userId = int.tryParse(review['reviewerId']?.toString() ?? '');
    if (userId == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarpoolProfileScreen(
          userId: userId,
          isReadOnly: true,
          familyData: {
            'name': review['reviewerName']?.toString() ?? context.l10n.userLabel,
            'image': review['avatarUrl']?.toString() ?? '',
          },
        ),
      ),
    );
  }

  Future<void> _openEditRating(Map<String, dynamic> review) async {
    final subjectId = int.tryParse(review['subjectId']?.toString() ?? '');
    if (subjectId == null) return;

    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RatingScreen(
          isEditMode: true,
          ratingId: review['ratingId']?.toString(),
          driverInfo: {
            'name': review['subjectName']?.toString() ?? context.l10n.userLabel,
            'avatar': review['avatarUrl']?.toString() ?? '',
            'subjectId': subjectId,
            'userId': subjectId,
          },
          tripTitle: review['tripTitle']?.toString() ?? context.l10n.carpoolTripLabel,
          date: review['date']?.toString() ?? '',
          carpoolId: review['carpoolId']?.toString(),
          initialRating: review['rating'] as int?,
          initialComment: review['comment']?.toString(),
        ),
      ),
    );

    if (updated == true) {
      await _loadOutgoingReviews();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isLoading = _isIncomingTab ? _isLoadingIncoming : _isLoadingOutgoing;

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
        title: Text(l10n.reviewsAndRatings, style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(52.h),
          child: Column(
            children: [
              Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
              TabBar(
                controller: _tabController,
                labelColor: AppColors.primary,
                unselectedLabelColor: const Color(0xFF6A7282),
                indicatorColor: AppColors.primary,
                labelStyle: AppTextStyles.mark,
                unselectedLabelStyle: AppTextStyles.mark,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.transparent,
                tabs: [
                  Tab(text: l10n.incomingTab),
                  Tab(text: l10n.outgoingTab),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTabBody(isLoading),
          _buildTabBody(isLoading),
        ],
      ),
    );
  }

  Widget _buildTabBody(bool isLoading) {
    final l10n = context.l10n;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _refreshCurrentTab,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(24.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSummaryCard().animate().fadeIn(duration: 400.ms),
            SizedBox(height: 24.h),
            _buildSortRow().animate().fadeIn(delay: 100.ms, duration: 300.ms),
            SizedBox(height: 24.h),
            if (_filtered.isEmpty)
              Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 40.h),
                  child: Text(
                    _isIncomingTab
                        ? l10n.noIncomingReviews
                        : l10n.noOutgoingRatings,
                    style: AppTextStyles.medium.copyWith(color: Colors.grey),
                  ),
                ),
              )
            else
              ..._filtered.asMap().entries.map(
                    (e) => _reviewCard(e.value)
                    .animate()
                    .fadeIn(delay: (200 + e.key * 80).ms, duration: 300.ms)
                    .slideY(begin: 0.1),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final l10n = context.l10n;
    final totalLabel = _isIncomingTab
        ? l10n.reviewsReceivedCount(_totalReviews)
        : l10n.ratingsGivenCount(_totalReviews);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: const Color(0xFF2A8D79),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 4.07),
            blurRadius: 6.1,
            spreadRadius: -4.07,
          ),
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 10.16),
            blurRadius: 15.25,
            spreadRadius: -3.05,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _averageRating.toStringAsFixed(1),
                    style: AppTextStyles.average,
                  ),
                  SizedBox(height: 4.h),
                  _starRow(_averageRating, color: Colors.white, size: 20.sp),
                  SizedBox(height: 4.h),
                  Text(
                    _isIncomingTab ? l10n.averageRating : l10n.averageGiven,
                    style: AppTextStyles.school.copyWith(color: Colors.white),
                  ),
                ],
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/car.svg',
                        width: 20.sp,
                        height: 22.sp,
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        totalLabel,
                        style: AppTextStyles.social.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/trending_up.svg',
                        width: 20.sp,
                        height: 22.sp,
                        colorFilter: const ColorFilter.mode(
                          Colors.white,
                          BlendMode.srcIn,
                        ),
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        l10n.positiveReviewsPercent(_positivePercent),
                        style: AppTextStyles.school.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 16.h),
          ...[5, 4, 3, 2, 1].map((star) => _starBar(star)),
        ],
      ),
    );
  }

  Widget _starBar(int star) {
    final dist = _dynamicStarDist;
    final total = _totalReviews == 0 ? 1 : _totalReviews;
    final count = dist[star] ?? 0;
    final ratio = count / total;

    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: Row(
        children: [
          Text(
            '$star',
            style: AppTextStyles.school.copyWith(color: Colors.white),
          ),
          SizedBox(width: 4.w),
          SvgPicture.asset(
            'assets/icons/star.svg',
            width: 14.sp,
            height: 14.sp,
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Container(
              height: 8.h,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4.r),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: ratio.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          SizedBox(
            width: 20.w,
            child: Text(
              '$count',
              style: AppTextStyles.school.copyWith(color: Colors.white),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSortRow() {
    final l10n = context.l10n;

    return Row(
      children: [
        SvgPicture.asset(
          'assets/icons/filter_alt_outlined.svg',
          width: 18.sp,
          height: 20.sp,
          colorFilter: const ColorFilter.mode(
            Color(0xFF4A5565),
            BlendMode.srcIn,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ...[
                  (_sortRecent, l10n.recentReviews),
                  (_sortHighest, l10n.highestRated),
                ].map((option) {
                  final sortKey = option.$1;
                  final label = option.$2;
                  final selected = _selectedSort == sortKey;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedSort = sortKey),
                    child: Container(
                      margin: EdgeInsets.only(right: 8.w),
                      padding: EdgeInsets.symmetric(
                        horizontal: 6.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : const Color(0xFFD1D5DC),
                        ),
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.mark.copyWith(
                          color: selected
                              ? Colors.white
                              : const Color(0xFF364153),
                        ),
                      ),
                    ),
                  );
                }),
                GestureDetector(
                  onTap: () => setState(() => _positiveOnly = !_positiveOnly),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: _positiveOnly ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: _positiveOnly
                            ? AppColors.primary
                            : const Color(0xFFD1D5DC),
                      ),
                    ),
                    child: Text(
                      l10n.positiveOnly,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.mark.copyWith(
                        color: _positiveOnly
                            ? Colors.white
                            : const Color(0xFF364153),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _reviewCard(Map<String, dynamic> r) {
    final l10n = context.l10n;
    final comment = r['comment']?.toString().trim() ?? '';
    final titleLine = _isIncomingTab
        ? l10n.nameRatedYou(r['reviewerName']?.toString() ?? l10n.someone)
        : l10n.youRatedName(r['subjectName']?.toString() ?? l10n.userLabel);

    return GestureDetector(
      onTap: () => _onReviewTap(r),
      child: Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(22.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 1.02),
            blurRadius: 2.03,
            spreadRadius: -1.02,
          ),
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 1.02),
            blurRadius: 3.05,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 24.r,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                backgroundImage: (r['avatarUrl'] != null &&
                    r['avatarUrl'].toString().startsWith('http'))
                    ? NetworkImage(r['avatarUrl'].toString())
                    : null,
                child: (r['avatarUrl'] == null ||
                    !r['avatarUrl'].toString().startsWith('http'))
                    ? ClipOval(
                  child: Image.asset(
                    'assets/images/avatar.jpg',
                    width: 48.r,
                    height: 48.r,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return SvgPicture.asset(
                        'assets/icons/person_outline.svg',
                        width: 24.w,
                        height: 24.w,
                        colorFilter: const ColorFilter.mode(
                          AppColors.primary,
                          BlendMode.srcIn,
                        ),
                      );
                    },
                  ),
                )
                    : null,
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleLine,
                      style: AppTextStyles.action.copyWith(
                        color: const Color(0xFF101828),
                      ),
                    ),
                    Text(
                      r['date']?.toString() ?? '',
                      style: AppTextStyles.time.copyWith(
                        color: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _starRow(
            (r['rating'] as int).toDouble(),
            color: const Color(0xFFFFB900),
            size: 20.sp,
          ),
          SizedBox(height: 12.h),
          Text(
            comment.isNotEmpty ? '"$comment"' : l10n.noWrittenReview,
            style: AppTextStyles.school.copyWith(
              height: 1.62,
              color: comment.isNotEmpty
                  ? const Color(0xFF364153)
                  : const Color(0xFF9CA3AF),
              fontStyle:
              comment.isNotEmpty ? FontStyle.normal : FontStyle.italic,
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _starRow(double rating, {required Color color, required double size}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final String iconPath;
        if (i < rating.floor()) {
          iconPath = 'assets/icons/star_filled.svg';
        } else if (i < rating && rating - i >= 0.5) {
          iconPath = 'assets/icons/star_half.svg';
        } else {
          iconPath = 'assets/icons/star_border.svg';
        }

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: 2.w),
          child: SvgPicture.asset(
            iconPath,
            width: size.sp,
            height: size.sp,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          ),
        );
      }),
    );
  }
}