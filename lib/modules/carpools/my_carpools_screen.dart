import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../services/carpool_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/carpool_card.dart';
import 'helpers/carpool_invite_helper.dart';

class MyCarpoolsScreen extends StatefulWidget {
  final bool showBottomNav;
  const MyCarpoolsScreen({super.key, this.showBottomNav = true});

  @override
  State<MyCarpoolsScreen> createState() => _MyCarpoolsScreenState();
}

class _MyCarpoolsScreenState extends State<MyCarpoolsScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedFilter = 'All';
  final List<String> _filters = ['All', 'Active', 'Upcoming'];

  String _searchQuery = '';
  String _selectedSort = '';
  String _selectedRole = '';

  List<Map<String, dynamic>> _carpools = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCarpools();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchCarpools() async {
    setState(() => _isLoading = true);

    final result = await CarpoolService.getMyCarpools();

    if (result['success'] == true && mounted) {
      final List data = result['data'] ?? [];
      setState(() {
        _carpools = data
            .map((e) => _mapCarpoolForCard(e as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _carpools = [];
        _isLoading = false;
      });
    }
  }

  Map<String, dynamic> _mapCarpoolForCard(Map<String, dynamic> item) {
    final pickup = item['pickup'] as Map<String, dynamic>? ?? {};
    final dropoff = item['dropoff'] as Map<String, dynamic>? ??
        item['destination'] as Map<String, dynamic>? ??
        {};
    final repeatRule = item['repeatRule'] as Map<String, dynamic>? ?? {};
    final stats = CarpoolInviteHelper.joinedMemberStats(item);
    final joinedMembers = CarpoolInviteHelper.joinedMemberMaps(item);

    String driver = 'No Driver';

    if (item['driverId'] != null) {
      final driverObj = item['driver'];
      if (driverObj is Map<String, dynamic>) {
        final name = driverObj['name']?.toString();
        if (name != null && name.isNotEmpty) {
          driver = name;
        }
      }
    }

    if (driver == 'No Driver') {
      for (final member in joinedMembers) {
        final role = member['role']?.toString().toUpperCase();
        if (role == 'DRIVER') {
          final isMe =
              member['isMe'] == true || member['isCurrentUser'] == true;
          driver = isMe
              ? 'You'
              : (member['user']?['name']?.toString() ??
              member['name']?.toString() ??
              'Driver');
          break;
        }
      }
    }

    final startDate = repeatRule['startDate']?.toString() ?? '';
    final timeOfDay = repeatRule['timeOfDay']?.toString() ?? '';
    String date = item['date']?.toString() ?? '';

    if (date.isEmpty && (startDate.isNotEmpty || timeOfDay.isNotEmpty)) {
      date = [startDate, timeOfDay].where((v) => v.isNotEmpty).join(' • ');
    }
    if (date.isEmpty) date = 'Date TBD';

    final displayStatus = _resolveDisplayStatus(
      backendStatus: item['status']?.toString(),
      repeatRule: repeatRule,
    );

    return {
      'id': item['id']?.toString() ?? '',
      'title': item['title']?.toString() ?? 'Carpool',
      'status': item['status']?.toString() ?? '',
      'displayStatus': displayStatus,
      'repeatRule': repeatRule,
      'rounds': item['rounds'],
      'activeRound': item['activeRound'],
      'pickup': item['pickup'],
      'dropoff': item['dropoff'] ?? item['destination'],
      'members': item['members'],
      'date': date,
      'from': pickup['addressLine1']?.toString() ?? '',
      'to': dropoff['addressLine1']?.toString() ?? '',
      'parents': stats.parents,
      'children': stats.children,
      'driver': driver,
    };
  }

  String _resolveDisplayStatus({
    required String? backendStatus,
    required Map<String, dynamic> repeatRule,
  }) {
    final normalized = backendStatus?.toUpperCase();

    if (normalized == 'COMPLETED') return 'Completed';
    if (normalized == 'CANCELLED') return 'Cancelled';
    if (normalized == 'IN_PROGRESS') return 'Active';

    final startDateRaw = repeatRule['startDate']?.toString() ?? '';
    final parsed = DateTime.tryParse(startDateRaw);

    if (parsed != null) {
      final now = DateTime.now();
      final tripDate = DateTime(parsed.year, parsed.month, parsed.day);
      final today = DateTime(now.year, now.month, now.day);

      if (tripDate.isAfter(today)) return 'Upcoming';
      if (tripDate.isAtSameMomentAs(today)) return 'Active';
    }

    if (normalized == 'SCHEDULED') return 'Upcoming';
    return 'Upcoming';
  }

  List<Map<String, dynamic>> get _filtered {
    final all = _carpools;

    var result = _selectedFilter == 'All'
        ? all
        : all
        .where((c) => c['displayStatus'] == _selectedFilter)
        .toList();

    if (_selectedRole.isNotEmpty) {
      result = result.where((c) {
        final driver = (c['driver'] ?? '').toString().toLowerCase();
        if (_selectedRole == 'Driver') return driver == 'you';
        if (_selectedRole == 'Passenger') {
          return driver != 'you' && driver != 'no driver';
        }
        if (_selectedRole == 'Organizer') return driver == 'no driver';
        return true;
      }).toList();
    }

    if (_selectedSort == 'A - Z') {
      result.sort((a, b) => (a['title'] ?? '').compareTo(b['title'] ?? ''));
    } else if (_selectedSort == 'Oldest') {
      result = result.reversed.toList();
    }

    if (_searchQuery.trim().isEmpty) return result;
    final query = _searchQuery.toLowerCase().trim();
    return result.where((c) {
      final title = (c['title'] ?? '').toString().toLowerCase();
      final from = (c['from'] ?? '').toString().toLowerCase();
      final to = (c['to'] ?? '').toString().toLowerCase();
      final driver = (c['driver'] ?? '').toString().toLowerCase();
      return title.contains(query) ||
          from.contains(query) ||
          to.contains(query) ||
          driver.contains(query);
    }).toList();
  }

  String _filterLabel(BuildContext context, String filter) {
    switch (filter) {
      case 'All':
        return context.l10n.filterAll;
      case 'Active':
        return context.l10n.active;
      case 'Upcoming':
        return context.l10n.upcoming;
      default:
        return filter;
    }
  }

  String _sortLabel(BuildContext context, String sort) {
    switch (sort) {
      case 'Newest':
        return context.l10n.sortNewest;
      case 'Oldest':
        return context.l10n.sortOldest;
      case 'A - Z':
        return context.l10n.sortAZ;
      default:
        return sort;
    }
  }

  String _roleLabel(BuildContext context, String role) {
    switch (role) {
      case 'Driver':
        return context.l10n.roleDriver;
      case 'Passenger':
        return context.l10n.rolePassenger;
      case 'Organizer':
        return context.l10n.roleOrganizer;
      default:
        return role;
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _fetchCarpools,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: const Color(0xFFF9FAFB),
              elevation: 0,
              automaticallyImplyLeading: false,
              scrolledUnderElevation: 0,
              centerTitle: false,
              pinned: false,
              floating: true,
              title: Text(context.l10n.myCarpools, style: AppTextStyles.heading),
              titleSpacing: 24.w,
              bottom: PreferredSize(
                preferredSize: Size.fromHeight(64.h),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
                  child: _buildSearchBar(context),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  children: [
                    SizedBox(height: 16.h),
                    _buildFilterRow(context),
                    SizedBox(height: 20.h),
                    Divider(
                      color: Colors.grey.shade300,
                      height: 2,
                      thickness: 2,
                    ),
                    SizedBox(height: 8.h),
                  ],
                ),
              ),
            ),
            if (_isLoading)
             const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (list.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/icons/search_outlined.svg',
                        width: 48.sp,
                        height: 48.sp,
                        colorFilter: const ColorFilter.mode(
                          Color(0xFFD1D5DC),
                          BlendMode.srcIn,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        context.l10n.noCarpoolsFound,
                        style: AppTextStyles.medium.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (_, i) => CarpoolCard(
                      carpool: list[i],
                      onChanged: _fetchCarpools,
                    )
                        .animate()
                        .fadeIn(delay: (i * 80).ms, duration: 300.ms)
                        .slideY(begin: 0.1),
                    childCount: list.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const AppBottomNav(currentIndex: 1)
          : null,
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return AppTextField(
      controller: _searchCtrl,
      hintText: context.l10n.searchCarpoolsHint,
      fillColor: Colors.white,
      borderColor: const Color(0xFFD1D5DC),
      borderRadius: 14.r,
      prefixIcon: SvgPicture.asset(
        'assets/icons/search_outlined.svg',
        width: 20.sp,
        height: 20.sp,
        colorFilter:
        const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn),
      ),
      onChanged: (value) => setState(() => _searchQuery = value),
    );
  }

  Widget _buildFilterRow(BuildContext context) {
    return Row(
      children: [
        ..._filters.map(
              (f) => GestureDetector(
            onTap: () => setState(() => _selectedFilter = f),
            child: Container(
              height: 36.h,
              margin: EdgeInsets.only(right: 7.w),
              padding: EdgeInsets.symmetric(horizontal: 30.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: _selectedFilter == f
                    ? AppColors.primary
                    : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: _selectedFilter == f
                      ? AppColors.primary
                      : const Color(0xFFF3F4F6),
                ),
              ),
              child: Text(
                _filterLabel(context, f),
                style: AppTextStyles.mark.copyWith(
                  color: _selectedFilter == f
                      ? Colors.white
                      : const Color(0xFF4A5565),
                ),
              ),
            ),
          ),
        ),
        GestureDetector(
          onTap: _showFilterSheet,
          child: Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10.r)),
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/filter_alt_outlined.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4A5565),
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showFilterSheet() {
    String tempSort = _selectedSort;
    String tempRole = _selectedRole;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(context.l10n.filterCarpools, style: AppTextStyles.heading),
              SizedBox(height: 20.h),
              Text(
                context.l10n.sortBy,
                style: AppTextStyles.mark.copyWith(
                  color: const Color(0xFF364153),
                ),
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                children: ['Newest', 'Oldest', 'A - Z']
                    .map(
                      (s) => GestureDetector(
                    onTap: () => setSheetState(
                          () => tempSort = tempSort == s ? '' : s,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: tempSort == s
                            ? AppColors.primary
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        _sortLabel(context, s),
                        style: AppTextStyles.mark.copyWith(
                          color: tempSort == s
                              ? Colors.white
                              : const Color(0xFF4A5565),
                        ),
                      ),
                    ),
                  ),
                )
                    .toList(),
              ),
              SizedBox(height: 20.h),
              Text(
                context.l10n.role,
                style: AppTextStyles.mark.copyWith(
                  color: const Color(0xFF364153),
                ),
              ),
              SizedBox(height: 10.h),
              Wrap(
                spacing: 8.w,
                children: ['Driver', 'Passenger', 'Organizer']
                    .map(
                      (s) => GestureDetector(
                    onTap: () => setSheetState(
                          () => tempRole = tempRole == s ? '' : s,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: tempRole == s
                            ? AppColors.primary
                            : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        _roleLabel(context, s),
                        style: AppTextStyles.mark.copyWith(
                          color: tempRole == s
                              ? Colors.white
                              : const Color(0xFF4A5565),
                        ),
                      ),
                    ),
                  ),
                )
                    .toList(),
              ),
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      onPressed: () {
                        setSheetState(() {
                          tempSort = '';
                          tempRole = '';
                        });
                        setState(() {
                          _selectedSort = '';
                          _selectedRole = '';
                        });
                        Navigator.pop(context);
                      },
                      child: Text(context.l10n.reset, style: AppTextStyles.medium),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      onPressed: () {
                        setState(() {
                          _selectedSort = tempSort;
                          _selectedRole = tempRole;
                        });
                        Navigator.pop(context);
                      },
                      child: Text(
                        context.l10n.apply,
                        style: AppTextStyles.medium.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }
}