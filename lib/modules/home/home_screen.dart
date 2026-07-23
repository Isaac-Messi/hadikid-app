import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../data/app_data.dart';
import '../../models/child_model.dart';
import '../../models/profile_model.dart';
import '../../services/carpool_service.dart';
import '../../services/child_service.dart';
import '../../services/contact_service.dart';
import '../../services/nearby_families_service.dart';
import '../../services/profile_service.dart';
import '../../services/rating_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/carpool_card.dart';
import '../carpools/carpool_profile_screen.dart';
import '../carpools/create_carpool_screen.dart';
import '../carpools/helpers/carpool_invite_helper.dart';
import '../carpools/my_carpools_screen.dart';
import '../carpools/nearby_families_screen.dart';
import '../carpools/widgets/user_avatar.dart';
import '../inbox/messages_screen.dart';
import '../profile/manage_children/manage_children_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = 'User';

  List<Map<String, dynamic>> _carpools = [];
  List<Map<String, dynamic>> _parents = [];
  int _joinedCarpoolCount = 0;

  bool _isLoadingCarpools = true;
  bool _isLoadingParents = true;

  final Set<int> _sendingInvite = {};

  @override
  void initState() {
    super.initState();
    _fetchProfile();
    _fetchCarpools();
    _fetchNearbyParents();
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _fetchProfile(),
      _fetchCarpools(),
      _fetchNearbyParents(),
    ]);
  }

  Future<void> _fetchProfile() async {
    final savedName = await AppStorage.getUserName();
    if (savedName != null && savedName.isNotEmpty && mounted) {
      setState(() => _userName = savedName.split(' ').first);
    }

    final profileResponse = await ProfileService.getProfile();
    final childrenResponse = await ChildService.getChildren();

    await AppData().fetchReceivedRatingStats();

    if (profileResponse['success'] == true && mounted) {
      final profile = ProfileModel.fromJson(profileResponse);
      setState(() {
        if (profile.name != null && profile.name!.isNotEmpty) {
          _userName = profile.name!.split(' ').first;
        }
      });
    }

    if (childrenResponse['success'] == true && mounted) {
      final data = childrenResponse['data'] as List<dynamic>;
      AppData().children.value =
          data.map((e) => ChildModel.fromJson(e)).toList();
    }
  }

  Future<void> _fetchCarpools() async {
    setState(() => _isLoadingCarpools = true);

    final myUserId = await AppStorage.getUserId();
    final result = await CarpoolService.getMyCarpools();

    if (result['success'] == true && mounted) {
      final List data = result['data'] ?? [];
      final mapped = data
          .map((e) => _mapCarpoolForCard(e as Map<String, dynamic>))
          .toList();

      setState(() {
        _carpools = mapped;
        _joinedCarpoolCount =
            CarpoolInviteHelper.countUserJoinedCarpools(data, myUserId);
        _isLoadingCarpools = false;
      });
    } else if (mounted) {
      setState(() {
        _carpools = [];
        _joinedCarpoolCount = 0;
        _isLoadingCarpools = false;
      });
    }
  }

  Future<void> _fetchNearbyParents() async {
    setState(() => _isLoadingParents = true);

    final result = await NearbyFamiliesService.getNearbyFamilies(
      page: 1,
      limit: 3,
    );

    if (result['success'] == true && mounted) {
      final List data = result['data'] ?? [];
      final families = NearbyFamiliesService.parseList(data);

      setState(() {
        _parents = families.take(3).map((f) {
          return {
            ...f.toMap(),
            'childrenCount': f.childrenCount,
            'distanceKm': f.distanceKm,
            'sentRequest': f.sentRequest || f.isAccepted,
            'status': 'Invite',
          };
        }).toList();
        _isLoadingParents = false;
      });
    } else if (mounted) {
      setState(() {
        _parents = [];
        _isLoadingParents = false;
      });
    }
  }

  void _openParentProfile(Map<String, dynamic> parent) {
    final userId = parent['userId'] as int?;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarpoolProfileScreen(
          familyData: parent,
          userId: userId,
        ),
      ),
    );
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

    return {
      'id': item['id']?.toString() ?? '',
      'title': item['title']?.toString() ?? 'Carpool',
      'status': item['status']?.toString() ?? '',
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

  List<Map<String, dynamic>> get _carpoolPreview {
    if (_carpools.length <= 2) return _carpools;
    return _carpools.sublist(_carpools.length - 2);
  }

  Future<void> _openCreateCarpool() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateCarpoolScreen()),
    );
    if (result == true) _fetchCarpools();
  }

  Future<void> _onInviteTap(int index) async {
    final userId = _parents[index]['userId'];
    if (userId == null) return;

    setState(() => _sendingInvite.add(index));

    final result = await ContactService.sendContactRequest(userId as int);

    if (!mounted) return;

    setState(() => _sendingInvite.remove(index));

    if (result['success'] == true) {
      setState(() => _parents[index]['sentRequest'] = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.invitationSent)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToSendInvitation)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  children: [
                    _buildHeaderWithStats(),
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: 24.37.w, vertical: 24.38.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildQuickActions(context),
                          SizedBox(height: 24.37.h),
                          _buildUpcomingCarpools(context),
                          SizedBox(height: 24.37.h),
                          _buildNearbyParents(context),
                          SizedBox(height: 20.h),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        width: 56.w,
        height: 56.w,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.0),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              offset: Offset(0, 4),
              blurRadius: 6,
              spreadRadius: -4,
            ),
            BoxShadow(
              color: Color(0x1A000000),
              offset: Offset(0, 10),
              blurRadius: 15,
              spreadRadius: -3,
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _openCreateCarpool,
            child: Center(
              child: Icon(Icons.add, color: Colors.white, size: 28.sp),
            ),
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    ),
    );
  }

  Widget _buildHeaderWithStats() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF66B2A3),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24.38.r),
          bottomRight: Radius.circular(24.38.r),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 6.1,
            spreadRadius: -4.06,
            offset: Offset(0, 4.06),
          ),
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 15.24,
            spreadRadius: -3.05,
            offset: Offset(0, 10.16),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(24.w, 0, 24.w, 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            SizedBox(height: 24.37.h),
            _buildStats(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 24.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Tooltip(
                  message: context.l10n.welcomeBackName(_userName),
                  triggerMode: TooltipTriggerMode.tap,
                  waitDuration: const Duration(milliseconds: 0),
                  showDuration: const Duration(seconds: 2),
                  child: _DoubleDotEllipsisText(
                    context.l10n.welcomeBackName(_userName),
                    style: AppTextStyles.heading.copyWith(color: Colors.white),
                  ),
                ).animate().fadeIn(duration: 400.ms),
                SizedBox(height: 3.h),
                Text(
                  context.l10n.homeTagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.emptyText.copyWith(
                    color: const Color(0xFFDBEAFE),
                  ),
                ).animate().fadeIn(delay: 100.ms),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          CircleAvatar(
            radius: 24.r,
            backgroundColor: Colors.white,
            child: SvgPicture.asset(
              'assets/icons/car.svg',
              width: 24.sp,
              height: 24.sp,
              colorFilter: const ColorFilter.mode(
                AppColors.primary,
                BlendMode.srcIn,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _statBox('$_joinedCarpoolCount', context.l10n.carpools),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: ValueListenableBuilder<ReceivedRatingStats>(
              valueListenable: AppData().receivedRatingStats,
              builder: (context, stats, _) =>
                  _statBox(stats.displayAverage, context.l10n.rating),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: ValueListenableBuilder<List<ChildModel>>(
              valueListenable: AppData().children,
              builder: (context, list, _) =>
                  _statBox('${list.length}', context.l10n.children),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.15);
  }

  Widget _statBox(String value, String label) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.18.h, horizontal: 4.w),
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
          SizedBox(height: 3.h),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.time.copyWith(color: const Color(0xFFDBEAFE)),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.quickActions, style: AppTextStyles.name),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _actionButton(
                svgIconPath: 'assets/icons/add_icon.svg',
                label: context.l10n.createCarpool,
                gradient: AppColors.primaryGradient,
                onTap: _openCreateCarpool,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _actionButton(
                svgIconPath: 'assets/icons/double_chat.svg',
                label: context.l10n.carpoolInvitations,
                gradient: AppColors.successGradient,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MessagesScreen(
                      initialTab: 2,
                      showBottomNav: false,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: _actionButton(
                svgIconPath: 'assets/icons/search_outlined.svg',
                label: context.l10n.findFamilies,
                gradient: AppColors.purpleGradient,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NearbyFamiliesScreen(),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: _actionButton(
                svgIconPath: 'assets/icons/carpool_outlined.svg',
                label: context.l10n.manageChildren,
                gradient: AppColors.orangeGradient,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ManageChildrenScreen(),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _actionButton({
    required String svgIconPath,
    required String label,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 31.h, horizontal: 13.w),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: AppColors.commonBoxShadow,
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              svgIconPath,
              width: 24.sp,
              height: 24.sp,
              colorFilter:
              const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.action.copyWith(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingCarpools(BuildContext context) {
    final preview = _carpoolPreview;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(context.l10n.upcomingCarpools, style: AppTextStyles.name),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const MyCarpoolsScreen(showBottomNav: false),
                ),
              ),
              child: Text(
                context.l10n.viewAll,
                style: AppTextStyles.mark.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.18.h),
        if (_isLoadingCarpools)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: const Center(child: CircularProgressIndicator()),
          )
        else if (preview.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: Center(
              child: Text(
                context.l10n.noUpcomingCarpools,
                style: AppTextStyles.medium.copyWith(color: Colors.grey),
              ),
            ),
          )
        else
          ...preview.map(
                (c) => CarpoolCard(
              carpool: c,
              onChanged: () async {
                await _fetchCarpools();
                await _fetchProfile();
              },
            ),
          ),
      ],
    ).animate().fadeIn(delay: 400.ms);
  }

  Widget _buildNearbyParents(BuildContext context) {
    final visibleParents = _parents
        .asMap()
        .entries
        .where((e) => e.value['sentRequest'] == false)
        .toList();

    if (_isLoadingParents) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.nearbyParents, style: AppTextStyles.name),
          SizedBox(height: 12.h),
          const Center(child: CircularProgressIndicator()),
        ],
      ).animate().fadeIn(delay: 500.ms);
    }

    if (visibleParents.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.nearbyParents, style: AppTextStyles.name),
        SizedBox(height: 12.h),
        ...visibleParents.map((e) => _parentTile(context, e.key, e.value)),
      ],
    ).animate().fadeIn(delay: 500.ms);
  }

  Widget _parentTile(BuildContext context, int index, Map<String, dynamic> p) {
    final bool isVerified = p['isVerified'] ?? p['verified'] ?? false;
    final String name = p['name'] ?? context.l10n.unknown;
    final childrenCount = p['childrenCount'] as int? ?? 0;
    final distanceKm = p['distanceKm']?.toString() ?? '0';
    final String info = context.l10n.parentDistanceInfo(
      distanceKm,
      context.l10n.childCountLabel(childrenCount),
    );
    final String status = _sendingInvite.contains(index)
        ? context.l10n.sending
        : (p['status'] == 'Invite' ? context.l10n.invite : p['status']?.toString() ?? context.l10n.invite);

    return GestureDetector(
      onTap: () => _openParentProfile(p),
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        padding: EdgeInsets.symmetric(horizontal: 16.25.w, vertical: 16.75.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: AppColors.softCardShadow,
        ),
        child: Row(
          children: [
            UserAvatar(
              userId: p['userId'] as int?,
              imageUrl: p['image']?.toString(),
              fallbackName: name,
              radius: 24.r,
            ),
            SizedBox(width: 16.25.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Tooltip(
                          message: name,
                          triggerMode: TooltipTriggerMode.tap,
                          waitDuration: const Duration(milliseconds: 0),
                          showDuration: const Duration(seconds: 2),
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.head.copyWith(height: 1.5),
                          ),
                        ),
                      ),
                      SizedBox(width: 2.w),
                      if (isVerified)
                        SvgPicture.asset(
                          'assets/icons/shield_outlined.svg',
                          width: 16.sp,
                          height: 16.sp,
                          colorFilter: const ColorFilter.mode(
                            AppColors.primary,
                            BlendMode.srcIn,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    info,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF4A5565),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: _sendingInvite.contains(index)
                  ? null
                  : () => _onInviteTap(index),
              child: Container(
                padding:
                EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10.16.r),
                ),
                child: Text(
                  status,
                  style: AppTextStyles.mark.copyWith(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DoubleDotEllipsisText extends StatelessWidget {
  final String text;
  final TextStyle style;

  const _DoubleDotEllipsisText(
    this.text, {
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;

        final truncated = _truncateWithEllipsis(
          text: text,
          style: style,
          maxWidth: maxWidth,
          ellipsis: '..',
        );

        return Text(
          truncated,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: style,
        );
      },
    );
  }
}

String _truncateWithEllipsis({
  required String text,
  required TextStyle style,
  required double maxWidth,
  required String ellipsis,
}) {
  final basePainter = TextPainter(
    text: TextSpan(text: text, style: style),
    maxLines: 1,
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: maxWidth);

  if (!basePainter.didExceedMaxLines) return text;

  int low = 0;
  int high = text.length;
  int best = 0;

  while (low <= high) {
    final mid = (low + high) >> 1;
    final candidate = '${text.substring(0, mid)}$ellipsis';
    final painter = TextPainter(
      text: TextSpan(text: candidate, style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);

    if (!painter.didExceedMaxLines) {
      best = mid;
      low = mid + 1;
    } else {
      high = mid - 1;
    }
  }

  final cut = best.clamp(0, text.length);
  if (cut == 0) return ellipsis;
  return '${text.substring(0, cut)}$ellipsis';
}