import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/carpool_profile_screen.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../models/nearby_family_model.dart';
import '../../services/contact_service.dart';
import '../../services/nearby_families_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';

class NearbyFamiliesScreen extends StatefulWidget {
  const NearbyFamiliesScreen({super.key});
  @override
  State<NearbyFamiliesScreen> createState() => _NearbyFamiliesScreenState();
}

class _NearbyFamiliesScreenState extends State<NearbyFamiliesScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  double? _maxDistanceKm;
  bool _isLoading = false;
  String? _errorMessage;
  List<NearbyFamilyModel> _families = [];
  List<NearbyFamilyModel> _filteredFamilies = [];
  final Set<String> _sendingInvite = {};

  @override
  void initState() {
    super.initState();
    _fetchFamilies();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchFamilies([String? searchQuery]) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final query = searchQuery ?? _searchQuery;
    final result = await NearbyFamiliesService.getNearbyFamilies(
      search: query.isNotEmpty ? query : null,
    );
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      setState(() {
        _families = NearbyFamiliesService.parseList(data);
        _isLoading = false;
      });
      _applyFilters();
    } else {
      setState(() {
        _errorMessage = result['message']?.toString() ?? 'Something went wrong';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredFamilies = _families.where((f) {
        final matchesSearch =
            f.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                f.cityName.toLowerCase().contains(_searchQuery.toLowerCase());
        final matchesDistance = _maxDistanceKm == null ||
            f.distanceKm <= _maxDistanceKm!;
        final notSent = !f.sentRequest && !f.isAccepted;
        return matchesSearch && matchesDistance && notSent;
      }).toList();
    });
  }

  Future<void> _onInviteTap(NearbyFamilyModel f) async {
    if (f.userId == null) return;
    setState(() => _sendingInvite.add(f.id.toString()));

    final result = await ContactService.sendContactRequest(f.userId!);

    if (mounted) {
      if (result['success'] == true) {
        setState(() {
          f.sentRequest = true;
          f.requestId = result['data']?['id']?.toString(); // ← request ID store
          _sendingInvite.remove(f.id.toString());
          _applyFilters();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.invitationSent)),
        );
      } else {
        setState(() => _sendingInvite.remove(f.id.toString()));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? context.l10n.failedToSendInvitation)),
        );
      }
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
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              child: Icon(Icons.arrow_back,
                  size: 22.sp, color: const Color(0xFF364153)),
            ),
          ),
        ),
        title: Text(context.l10n.nearbyFamilies, style: AppTextStyles.heading),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: 24.37.w, vertical: 16.25.h),
              child: Column(
                children: [
                  _buildSearchBar(),
                  SizedBox(height: 16.25.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [_buildFilterButton()],
                  ),
                ],
              ),
            ),
            Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
            _buildNoticeBanner(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                  ? Center(
                      child: Text(
                        _errorMessage == 'Something went wrong'
                            ? context.l10n.somethingWentWrong
                            : _errorMessage!,
                      ),
                    )
                  : _filteredFamilies.isEmpty
                  ? Center(
                  child: Text(context.l10n.noFamiliesNearby))
                  : ListView.builder(
                padding: EdgeInsets.symmetric(
                    horizontal: 24.37.w),
                itemCount: _filteredFamilies.length,
                itemBuilder: (_, i) =>
                    _familyCard(_filteredFamilies[i], i)
                        .animate()
                        .fadeIn(
                        delay: (i * 100).ms,
                        duration: 400.ms)
                        .slideY(begin: 0.2),
              ),
            ),
            SizedBox(height: 20.h)
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return AppTextField(
      controller: _searchCtrl,
      hintText: context.l10n.searchFamiliesHint,
      fillColor: Colors.white,
      borderColor: const Color(0xFFD1D5DC),
      borderRadius: 14.22.r,
      prefixIcon: SvgPicture.asset(
        'assets/icons/search_outlined.svg',
        width: 20.sp,
        height: 20.sp,
        colorFilter:
        const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn),
      ),
      onChanged: (value) {
        _searchQuery = value.trim();
        if (_searchQuery.isEmpty || _searchQuery.length >= 3) {
          _fetchFamilies(_searchQuery);
        }
      },
    );
  }

  Widget _buildFilterButton() {
    final isActive = _maxDistanceKm != null;
    return InkWell(
      onTap: () => _showDistanceFilterSheet(),
      borderRadius: BorderRadius.circular(10.16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.25.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(10.16.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              'assets/icons/filter_alt_outlined.svg',
              width: 16.sp,
              height: 16.sp,
              colorFilter: ColorFilter.mode(
                isActive ? Colors.white : const Color(0xFF364153),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 7.w),
            Text(
              isActive ? context.l10n.withinKm(_maxDistanceKm!.toInt().toString()) : context.l10n.filter,
              style: AppTextStyles.mark.copyWith(
                color: isActive ? Colors.white : const Color(0xFF364153),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      margin:
      EdgeInsets.symmetric(horizontal: 24.37.w, vertical: 16.25.h),
      padding:
      EdgeInsets.fromLTRB(28.18.w, 15.24.h, 23.92.w, 16.91.h),
      decoration: BoxDecoration(
        color: const Color(0x3366B2A3),
        borderRadius: BorderRadius.circular(10.16.r),
        border: const Border(
            left: BorderSide(color: Color(0xFF66B2A3), width: 3.81)),
      ),
      child: Text(
        context.l10n.inviteParentsWithChildrenOnly,
        style:
        AppTextStyles.school.copyWith(color: const Color(0xFF66B2A3)),
      ),
    );
  }

  Widget _familyCard(NearbyFamilyModel f, int index) {
    final isSending = _sendingInvite.contains(f.id.toString());
    return Container(
      margin: EdgeInsets.only(bottom: 16.25.h),
      padding: EdgeInsets.all(17.52.w),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: const Color(0xFFE5E7EB)),
          boxShadow: AppColors.cardShadow),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              f.imageUrl.startsWith('http')
                  ? CircleAvatar(
                radius: 32.r,
                backgroundImage: NetworkImage(f.imageUrl),
              )
                  : CircleAvatar(
                radius: 32.r,
                backgroundColor: const Color(0xFFE5E7EB),
                child: SvgPicture.asset(
                  'assets/icons/person_outline.svg',
                  width: 32.sp,
                  height: 32.sp,
                  colorFilter: const ColorFilter.mode(
                      Color(0xFF99A1AF), BlendMode.srcIn),
                ),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(f.name,
                              style: AppTextStyles.head.copyWith(height: 1.5)),
                        ),
                        if (f.isVerified) ...[
                          SizedBox(width: 9.w),
                          SvgPicture.asset(
                            'assets/icons/privacy.svg',
                            width: 20.sp,
                            height: 20.sp,
                            colorFilter: const ColorFilter.mode(
                                AppColors.primary, BlendMode.srcIn),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 4.h),
                    _iconTextRow('assets/icons/location.svg',
                        '${f.distanceText} • ${f.cityName}'),
                    if (f.schoolName.isNotEmpty)
                      _iconTextRow('assets/icons/school_outlined.svg',
                          f.schoolName),
                    _iconTextRow('assets/icons/carpool_outlined.svg',
                        context.l10n.childrenCountLower(f.childrenCount)),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 8.w, vertical: 6.h),
                decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10.16.r)),
                child: Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/star_filled.svg',
                      width: 16.sp,
                      height: 16.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFFFE9A00), BlendMode.srcIn),
                    ),
                    SizedBox(width: 4.w),
                    Text(f.rating.toString(),
                        style: AppTextStyles.action
                            .copyWith(color: const Color(0xFFBB4D00))),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  text: isSending ? context.l10n.sending : context.l10n.invite,
                  height: 39.h,
                  fontWeight: FontWeight.w600,
                  onPressed: isSending ? null : () => _onInviteTap(f),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: OutlineButton2(
                  text: context.l10n.viewProfile,
                  height: 39.h,
                  borderColor: const Color(0xFFD1D5DC),
                  textColor: const Color(0xFF364153),
                  fontWeight: FontWeight.w600,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CarpoolProfileScreen(
                          familyData: f.toMap(), userId: f.userId),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _iconTextRow(String? assetPath, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 5.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (assetPath != null && assetPath.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(top: 1.h),
              child: SvgPicture.asset(
                assetPath,
                width: 16.sp,
                height: 16.sp,
                colorFilter: const ColorFilter.mode(
                    Color(0xFF4A5565), BlendMode.srcIn),
              ),
            ),
            SizedBox(width: 6.w),
          ],
          Flexible(
              child: Text(text, style: AppTextStyles.school)),
        ],
      ),
    );
  }

  void _showDistanceFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      backgroundColor: Colors.white,
      builder: (_) {
        return Padding(
          padding: EdgeInsets.fromLTRB(24.w, 20.h, 24.w, 32.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DC),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 20.h),
              Text(context.l10n.filterByDistance, style: AppTextStyles.heading),
              SizedBox(height: 16.h),
              ...[null, 1.0, 3.0, 5.0].map((distance) {
                final label = distance == null
                    ? context.l10n.allFamilies
                    : context.l10n.withinKm(distance.toInt().toString());
                final isSelected = _maxDistanceKm == distance;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () {
                    setState(() => _maxDistanceKm = distance);
                    _applyFilters();
                    Navigator.pop(context);
                  },
                  leading: Container(
                    width: 20.w,
                    height: 20.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : const Color(0xFFD1D5DC),
                        width: 2,
                      ),
                      color: isSelected ? AppColors.primary : Colors.transparent,
                    ),
                    child: isSelected
                        ? Icon(Icons.check, size: 12.sp, color: Colors.white)
                        : null,
                  ),
                  title: Text(
                    label,
                    style: AppTextStyles.medium.copyWith(
                      color: isSelected
                          ? AppColors.primary
                          : const Color(0xFF364153),
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

}