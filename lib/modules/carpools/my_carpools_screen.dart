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
    final members = item['members'] as List<dynamic>? ?? [];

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
      for (final member in members) {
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

    int childrenCount = item['childrenCount'] is int
        ? item['childrenCount'] as int
        : int.tryParse(item['childrenCount']?.toString() ?? '') ?? 0;

    if (childrenCount == 0) {
      for (final member in members) {
        final children = member['children'] as List<dynamic>? ?? [];
        childrenCount += children.length;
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
      'date': date,
      'from': pickup['addressLine1']?.toString() ?? '',
      'to': dropoff['addressLine1']?.toString() ?? '',
      'parents': item['membersCount'] ?? members.length,
      'children': childrenCount,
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
              title: Text('My Carpools', style: AppTextStyles.heading),
              titleSpacing: 24.w,
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 23.w, vertical: 16.h),
                child: Column(
                  children: [
                    _buildSearchBar(),
                    SizedBox(height: 16.h),
                    _buildFilterRow(),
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
                        'No carpools found',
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

  Widget _buildSearchBar() {
    return AppTextField(
      controller: _searchCtrl,
      hintText: 'Search carpools...',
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

  Widget _buildFilterRow() {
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
                f,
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
              Text('Filter Carpools', style: AppTextStyles.heading),
              SizedBox(height: 20.h),
              Text(
                'Sort By',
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
                        s,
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
                'Role',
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
                        s,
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
                      child: Text('Reset', style: AppTextStyles.medium),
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
                        'Apply',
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