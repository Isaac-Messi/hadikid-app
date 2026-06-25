import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/ready_to_start_screen.dart';
import 'package:carpooling/modules/carpools/route_map_screen.dart';
import 'package:carpooling/modules/carpools/trip_in_progress_screen.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../services/carpool_service.dart';
import '../../widgets/app_buttons.dart';
import '../inbox/chat_detail_screen.dart';
import '../../widgets/custom_delete_dialog.dart';
import 'carpool_profile_screen.dart';
import 'create_carpool_screen.dart';
import 'helpers/carpool_invite_helper.dart';
import 'helpers/carpool_l10n_helper.dart';
import 'widgets/user_avatar.dart';

class CarpoolDetailScreen extends StatefulWidget {
  final Map<String, dynamic> carpool;
  final int carpoolIndex;

  const CarpoolDetailScreen({
    super.key,
    required this.carpool,
    this.carpoolIndex = -1,
  });

  @override
  State<CarpoolDetailScreen> createState() => _CarpoolDetailScreenState();
}

class _StatusDisplay {
  final String label;
  final bool isActiveStyle;

  const _StatusDisplay({
    required this.label,
    required this.isActiveStyle,
  });
}

enum _TripResumeTarget { none, readyToStart, inProgress }

class _CarpoolDetailScreenState extends State<CarpoolDetailScreen> {
  Map<String, dynamic> _carpool = {};
  List<Map<String, dynamic>> _members = [];
  final Set<int> _expandedMembers = {};

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _hasLoadedOnce = false;
  String? _myUserId;
  bool _isCurrentUserDriver = false;
  bool _isCurrentUserOwner = false;
  bool _isCurrentUserMember = false;
  _TripResumeTarget _tripResumeTarget = _TripResumeTarget.none;
  Map<String, dynamic>? _tripResumePayload;

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  String? get _carpoolId =>
      _carpool['id']?.toString() ?? widget.carpool['id']?.toString();

  Map<String, dynamic> get _carpoolView => _buildCarpoolView(_carpool);

  @override
  void initState() {
    super.initState();
    _carpool = Map<String, dynamic>.from(widget.carpool);
    _initScreen();
  }

  @override
  void activate() {
    super.activate();
    if (_hasLoadedOnce && _carpoolId != null) {
      _loadCarpoolDetails(showLoading: false);
    }
  }

  Future<void> _initScreen() async {
    _myUserId = await AppStorage.getUserId();
    if (_carpoolId != null && _carpoolId!.isNotEmpty) {
      await _loadCarpoolDetails();
    } else {
      setState(() => _isLoading = false);
    }
  }


  Future<void> _loadCarpoolDetails({bool showLoading = true}) async {
    if (_carpoolId == null || _carpoolId!.isEmpty) return;

    if (showLoading) {
      setState(() => _isLoading = true);
    }

    final result = await CarpoolService.getCarpoolDetails(_carpoolId!);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      setState(() {
        _carpool = data;
        _members = _parseMembers(data['members'] as List<dynamic>? ?? []);
        _isCurrentUserDriver = _resolveIsCurrentUserDriver(data);
        _isCurrentUserOwner = _resolveIsCurrentUserOwner(data);
        _isCurrentUserMember = _resolveIsCurrentUserMember(data);
        _expandedMembers
          ..clear()
          ..addAll(List.generate(_members.length, (i) => i));
        _isLoading = false;
        _hasLoadedOnce = true;
      });
    } else {
      setState(() {
        _isLoading = false;
        _hasLoadedOnce = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToLoadCarpool)),
      );
    }
  }

  bool _resolveIsCurrentUserOwner(Map<String, dynamic> data) {
    if (_myUserId == null) return false;

    final ownerId = data['ownerId']?.toString() ??
        data['owner']?['id']?.toString() ??
        data['user']?['id']?.toString() ??
        data['createdBy']?.toString();

    if (ownerId != null && ownerId == _myUserId) return true;

    final members = data['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      final map = member as Map<String, dynamic>;
      final role = map['role']?.toString().toUpperCase() ?? '';
      final userId =
          map['userId']?.toString() ?? map['user']?['id']?.toString();
      if ((role == 'ORGANIZER' || role == 'OWNER') && userId == _myUserId) {
        return true;
      }
    }
    return false;
  }

  bool _resolveIsCurrentUserMember(Map<String, dynamic> data) {
    if (_myUserId == null) return false;
    if (_resolveIsCurrentUserOwner(data)) return true;

    for (final map in CarpoolInviteHelper.activeMemberMaps(data)) {
      final user = map['user'] as Map<String, dynamic>? ?? {};
      final userId =
          user['id']?.toString() ?? map['userId']?.toString();
      if (userId == _myUserId) return true;
    }
    return false;
  }

  bool _resolveIsCurrentUserDriver(Map<String, dynamic> data) {
    final driverId = data['driverId']?.toString();
    if (_myUserId != null && driverId != null && driverId == _myUserId) {
      return true;
    }

    final members = data['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      final map = member as Map<String, dynamic>;
      final role = map['role']?.toString().toUpperCase();
      final userId =
          map['userId']?.toString() ?? map['user']?['id']?.toString();
      if (role == 'DRIVER' && _myUserId != null && userId == _myUserId) {
        return true;
      }
    }
    return false;
  }

  String _extractRoundId(Map<String, dynamic> raw) {
    final activeRound = raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;

    if (activeRound != null) {
      final id = activeRound['id']?.toString();
      if (id != null && id.isNotEmpty) return id;
    }

    final rounds = raw['rounds'] as List<dynamic>?;
    if (rounds != null && rounds.isNotEmpty) {
      for (final item in rounds.reversed) {
        if (item is Map<String, dynamic>) {
          final id = item['id']?.toString();
          if (id != null && id.isNotEmpty) return id;
        }
      }
    }

    return raw['roundId']?.toString() ?? '';
  }

  Map<String, dynamic>? _activeRound(Map<String, dynamic> raw) {
    return raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;
  }

  bool _isRoundInProgress(Map<String, dynamic> raw) {
    final round = _activeRound(raw);
    final roundStatus = round?['status']?.toString().toUpperCase();
    final carpoolStatus = raw['status']?.toString().toUpperCase();
    return roundStatus == 'IN_PROGRESS' || carpoolStatus == 'IN_PROGRESS';
  }

  bool _shouldOpenTripInProgress(Map<String, dynamic> raw) {
    final round = _activeRound(raw);
    if (round == null) return false;

    for (final key in [
      'pickupChecklist',
      'pickup_checklist',
      'dropoffChecklist',
      'dropoff_checklist',
    ]) {
      final list = round[key] as List? ?? [];
      for (final item in list) {
        if (item is! Map) continue;
        final status = item['status']?.toString().toUpperCase();
        if (status == 'PRESENT' || status == 'ABSENT') return true;
      }
    }
    return false;
  }

  Map<String, dynamic> _buildTripNavigationPayload(Map<String, dynamic> c) {
    return {
      ...c,
      'carpoolId': _carpoolId,
      'roundId': c['roundId']?.toString() ?? _extractRoundId(_carpool),
      'pickup': c['pickup'] ?? _carpool['pickup'],
      'dropoff': c['dropoff'] ?? _carpool['dropoff'],
    };
  }

  void _handleTripFlowResult(String? result) {
    if (result == 'completed') {
      _tripResumeTarget = _TripResumeTarget.none;
      _tripResumePayload = null;
      _loadCarpoolDetails(showLoading: false);
      return;
    }
    if (result == 'inProgress') {
      _tripResumeTarget = _TripResumeTarget.inProgress;
      return;
    }
    if (result == 'ready') {
      _tripResumeTarget = _TripResumeTarget.readyToStart;
    }
  }

  Future<void> _openReadyToStart(Map<String, dynamic> payload) async {
    _tripResumePayload = payload;
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ReadyToStartScreen(carpool: payload),
      ),
    );
    if (!mounted) return;
    _handleTripFlowResult(result);
  }

  Future<void> _openTripInProgress(Map<String, dynamic> payload) async {
    _tripResumePayload = payload;
    _tripResumeTarget = _TripResumeTarget.inProgress;
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => TripInProgressScreen(carpool: payload),
      ),
    );
    if (!mounted) return;
    if (result == 'completed') {
      _handleTripFlowResult('completed');
    } else {
      _tripResumeTarget = _TripResumeTarget.inProgress;
    }
  }

  String _displayName(String? name, dynamic userId) {
    if (_myUserId != null && userId?.toString() == _myUserId) {
      return 'You';
    }
    return name?.toString().isNotEmpty == true ? name.toString() : 'Member';
  }

  String? _extractAvatarUrl(Map<String, dynamic> source) {
    final profilePicture = source['profilePicture'];

    if (profilePicture is Map<String, dynamic>) {
      final url = profilePicture['url']?.toString();
      if (url != null && url.isNotEmpty) return url;
    }

    if (profilePicture is String && profilePicture.isNotEmpty) {
      return profilePicture;
    }

    final direct = source['profilePictureUrl'] ??
        source['avatarUrl'] ??
        source['image'] ??
        source['imageUrl'];
    if (direct != null && direct.toString().isNotEmpty) {
      return direct.toString();
    }
    return null;
  }

  List<Map<String, dynamic>> _parseMembers(List<dynamic> members) {
    return members
        .whereType<Map>()
        .map((member) => Map<String, dynamic>.from(member))
        .where(CarpoolInviteHelper.isActiveCarpoolMember)
        .map((map) {
      final user = map['user'] as Map<String, dynamic>? ?? {};
      final avatarUrl = _extractAvatarUrl(user) ?? _extractAvatarUrl(map);

      final children = (map['children'] as List<dynamic>? ?? [])
          .map((child) {
        if (child is Map<String, dynamic>) {
          final name = child['name']?.toString() ?? '';
          final age = child['age'];
          if (age != null) return '$name, $age years';
          return name;
        }
        return child.toString();
      })
          .where((name) => name.isNotEmpty)
          .toList();

      final userId = user['id'] ?? map['userId'];
      final rawName = user['name']?.toString() ?? 'Member';

      return {
        'userId': userId,
        'name': _displayName(rawName, userId),
        'rawName': rawName,
        'avatar': avatarUrl,
        'children': children,
        'role': map['role']?.toString() ?? '',
        'info': user['bio']?.toString() ?? 'Community Member',
        'rating': user['rating'] ?? 0,
        'reviews': user['ratingCount'] ?? 0,
      };
    }).toList();
  }

  Map<String, dynamic>? _findDriverMember() {
    final driverId = _carpool['driverId']?.toString();

    if (driverId != null) {
      for (final m in _members) {
        if (m['userId']?.toString() == driverId) return m;
      }

      final driverObj = _carpool['driver'] as Map<String, dynamic>?;
      if (driverObj != null) {
        return {
          'userId': driverObj['id'],
          'name': _displayName(driverObj['name']?.toString(), driverObj['id']),
          'rawName': driverObj['name']?.toString() ?? 'Driver',
          'avatar': _extractAvatarUrl(driverObj),
          'children': <String>[],
          'info': 'Community Member',
          'rating': driverObj['rating'] ?? 0,
          'reviews': driverObj['ratingCount'] ?? 0,
        };
      }
    }

    for (final m in _members) {
      if (m['role']?.toString().toUpperCase() == 'DRIVER') return m;
    }
    return null;
  }

  String _formatTime12h(String? time) {
    if (time == null || time.isEmpty) return '';
    final parts = time.split(':');
    if (parts.length < 2) return time;

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minStr $period';
  }

  _StatusDisplay _resolveDisplayStatus(Map<String, dynamic> raw) {
    final normalized = raw['status']?.toString().toUpperCase();
    final repeatRule = raw['repeatRule'] as Map<String, dynamic>? ?? {};

    if (normalized == 'COMPLETED') {
      return const _StatusDisplay(label: 'Completed', isActiveStyle: false);
    }
    if (normalized == 'CANCELLED') {
      return const _StatusDisplay(label: 'Cancelled', isActiveStyle: false);
    }
    if (normalized == 'IN_PROGRESS') {
      return const _StatusDisplay(label: 'Active', isActiveStyle: true);
    }
    if (normalized == 'PENDING') {
      return const _StatusDisplay(label: 'Pending', isActiveStyle: false);
    }

    var startDateRaw = repeatRule['startDate']?.toString() ?? '';
    if (startDateRaw.isEmpty) {
      startDateRaw = raw['date']?.toString() ?? '';
    }

    final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
    if (parsed != null) {
      final now = DateTime.now();
      final tripDate = DateTime(parsed.year, parsed.month, parsed.day);
      final today = DateTime(now.year, now.month, now.day);

      if (tripDate.isAfter(today)) {
        return const _StatusDisplay(label: 'Upcoming', isActiveStyle: false);
      }
      if (tripDate.isAtSameMomentAs(today)) {
        return const _StatusDisplay(label: 'Active', isActiveStyle: true);
      }
    }

    if (normalized == 'SCHEDULED') {
      return const _StatusDisplay(label: 'Upcoming', isActiveStyle: false);
    }

    return const _StatusDisplay(label: 'Upcoming', isActiveStyle: false);
  }

  String _formatScheduleHeader(Map<String, dynamic> raw) {
    final repeatRule = raw['repeatRule'] as Map<String, dynamic>? ?? {};
    var startDateRaw = repeatRule['startDate']?.toString() ?? '';

    if (startDateRaw.isEmpty) {
      startDateRaw = raw['date']?.toString() ?? '';
    }

    var startTime = _formatTime12h(repeatRule['timeOfDay']?.toString());
    if (startTime.isEmpty && startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        startTime = _formatTime12h(
          '${parsed.hour.toString().padLeft(2, '0')}:'
              '${parsed.minute.toString().padLeft(2, '0')}',
        );
      }
    }

    final endTime = _formatTime12h(
      raw['estimatedArrivalTime']?.toString() ??
          raw['arrivalTime']?.toString(),
    );

    String datePart = 'No Date';
    if (startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        datePart =
        '${_months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
      }
    }

    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      return '$datePart • $startTime - $endTime';
    }
    if (startTime.isNotEmpty) return '$datePart • $startTime';
    return datePart;
  }

  Map<String, dynamic> _buildCarpoolView(Map<String, dynamic> raw) {
    final pickup = raw['pickup'] as Map<String, dynamic>? ??
        raw['pickupAddress'] as Map<String, dynamic>? ??
        {};
    final dropoff = raw['dropoff'] as Map<String, dynamic>? ??
        raw['dropoffAddress'] as Map<String, dynamic>? ??
        {};
    final driverMember = _findDriverMember();
    final statusInfo = _resolveDisplayStatus(raw);
    final roundId = _extractRoundId(raw);

    String driver = 'No Driver';
    String? driverAvatar;

    if (driverMember != null) {
      driver = driverMember['name']?.toString() ?? 'Driver';
      driverAvatar = driverMember['avatar']?.toString();
    }

    return {
      'id': raw['id']?.toString() ?? '',
      'carpoolId': raw['id']?.toString() ?? '',
      'roundId': roundId,
      'title': raw['title']?.toString() ?? '',
      'status': statusInfo.label,
      'statusIsActive': statusInfo.isActiveStyle,
      'date': _formatScheduleHeader(raw),
      'from': pickup['addressLine1']?.toString() ?? '',
      'to': dropoff['addressLine1']?.toString() ?? '',
      'notes': raw['notes']?.toString() ?? '',
      'driver': driver,
      'driver_avatar': driverAvatar,
      'driver_user_id': driverMember?['userId'],
      'conversationId': raw['conversationId']?.toString(),
      'pickup': pickup,
      'dropoff': dropoff,
    };
  }

  bool _hasDriver(Map<String, dynamic> c) {
    if (_carpool['driverId'] != null) return true;
    return (c['driver'] ?? '').toString().toLowerCase() != 'no driver';
  }

  Widget _verifiedIcon() {
    return SvgPicture.asset(
      'assets/icons/shield_outlined.svg',
      width: 16.sp,
      height: 16.sp,
      colorFilter: const ColorFilter.mode(
        AppColors.primary,
        BlendMode.srcIn,
      ),
    );
  }

  int? _memberUserId(Map<String, dynamic> member) {
    return int.tryParse(member['userId']?.toString() ?? '');
  }

  Future<void> _deleteCarpool() async {
    if (_carpoolId == null) return;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.deleteCarpool(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToDeleteCarpool)),
      );
    }
  }

  Future<void> _leaveCarpool() async {
    if (_carpoolId == null) return;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.leaveCarpool(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToLeaveCarpool)),
      );
    }
  }


  Future<void> _assignMyselfAsDriver() async {
    if (_carpoolId == null) {
      return;
    }


    setState(() => _isSubmitting = true);
    final result = await CarpoolService.assignMyselfAsDriver(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      await _loadCarpoolDetails();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.youAreNowDriver)),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToAssignDriver)),
      );
    }
  }

  Future<void> _resignFromDrivingSeat() async {
    if (_carpoolId == null) return;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.resignFromDrivingSeat(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      await _loadCarpoolDetails();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.removedFromDriverSeat)),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToRemoveDriver)),
      );
    }
  }

  Future<void> _startTrip(BuildContext context, Map<String, dynamic> c) async {
    if (_carpoolId == null) return;

    if (_tripResumeTarget == _TripResumeTarget.inProgress &&
        _tripResumePayload != null) {
      await _openTripInProgress(_tripResumePayload!);
      return;
    }

    if (_tripResumeTarget == _TripResumeTarget.readyToStart &&
        _tripResumePayload != null) {
      await _openReadyToStart(_tripResumePayload!);
      return;
    }

    await _loadCarpoolDetails(showLoading: false);
    if (!mounted) return;

    final freshView = _carpoolView;
    final roundId = freshView['roundId']?.toString() ?? '';
    if (roundId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.roundNotFoundForCarpool)),
      );
      return;
    }

    final payload = _buildTripNavigationPayload(freshView);

    if (_isRoundInProgress(_carpool)) {
      if (_shouldOpenTripInProgress(_carpool)) {
        await _openTripInProgress(payload);
      } else {
        await _openReadyToStart(payload);
      }
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.startRound(roundId);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      final startedRoundId =
          result['data']?['id']?.toString() ?? roundId;

      _tripResumeTarget = _TripResumeTarget.readyToStart;
      await _openReadyToStart({
        ...payload,
        'roundId': startedRoundId,
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToStartTrip)),
      );
    }
  }

  void _openMemberProfile(Map<String, dynamic> member) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarpoolProfileScreen(
          familyData: {
            'name': member['rawName'] ?? member['name'],
            'image': member['avatar'] ?? '',
            'distance': '',
            'info': member['info'] ?? 'Community Member',
            'sentRequest': false,
          },
          userId: _memberUserId(member),
        ),
      ),
    );
  }

  /// Owner + member
  void _onBecomeDriverTap() {
    if (!_isCurrentUserMember) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.onlyMembersCanBecomeDriver),
        ),
      );
      return;
    }
    _assignMyselfAsDriver();
  }

  List<Widget> _buildAppBarActions() {
    if (_isCurrentUserOwner) {
      return [
        Padding(
          padding: EdgeInsets.only(right: 8.w),
          child: GestureDetector(
            onTap: _isSubmitting
                ? null
                : () async {
              await _loadCarpoolDetails(showLoading: false);
              if (!mounted) return;
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateCarpoolScreen(
                    carpoolToEdit: _carpoolView,
                  ),
                ),
              );
              if (mounted) {
                await _loadCarpoolDetails(showLoading: false);
              }
            },
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/edit_outlined.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF364153),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(right: 24.38.w),
          child: GestureDetector(
            onTap: _isSubmitting
                ? null
                : () => CustomDeleteDialog.show(
              context: context,
              title: context.l10n.deleteCarpool,
              message: context.l10n.deleteCarpoolConfirm,
              onConfirm: _deleteCarpool,
            ),
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: Color(0xFFFFE2E2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/icons/delete_outline.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFFE7000B),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      Padding(
        padding: EdgeInsets.only(right: 24.38.w),
        child: GestureDetector(
          onTap: _isSubmitting
              ? null
              : () => CustomDeleteDialog.show(
            context: context,
            title: context.l10n.leaveCarpool,
            message: context.l10n.leaveCarpoolConfirm,
            onConfirm: _leaveCarpool,
          ),
          child: Container(
            width: 40.w,
            height: 40.w,
            decoration: const BoxDecoration(
              color: Color(0xFFFFE2E2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.logout,
                size: 20.sp,
                color: const Color(0xFFE7000B),
              ),
            ),
          ),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = _carpoolView;
    final hasDriver = _hasDriver(c);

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
        actions: _buildAppBarActions(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6.0),
          child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.all(24.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(c),
                SizedBox(height: 20.32.h),
                if (!hasDriver && _isCurrentUserMember)
                  _buildNoDriverAlert(context),
                if (!hasDriver && _isCurrentUserMember)
                  SizedBox(height: 20.32.h),
                if (hasDriver) _buildDriverBanner(c),
                if (hasDriver) SizedBox(height: 20.32.h),
                _buildRoute(context, c),
                SizedBox(height: 20.32.h),
                _buildMembers(),
                SizedBox(height: 20.32.h),
                _buildNotes(c),
                SizedBox(height: 20.32.h),
                _buildActionButtons(context, c),
                SizedBox(height: 24.h),
              ],
            ),
          ),
          if (_isLoading || _isSubmitting)
            Container(
              color: Colors.black.withValues(alpha: 0.05),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> c) {
    final statusLabel = c['status']?.toString() ?? 'Upcoming';
    final isActiveStyle = c['statusIsActive'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(c['title'] ?? '', style: AppTextStyles.heading),
            ),
            SizedBox(width: 10.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: isActiveStyle
                    ? const Color(0xFFD0FAE5)
                    : const Color(0xFFFFEDD4),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Text(
                CarpoolL10nHelper.displayStatus(context.l10n, statusLabel),
                style: AppTextStyles.status.copyWith(
                  color: isActiveStyle
                      ? AppColors.primary
                      : const Color(0xFFCA3500),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Row(
          children: [
            SvgPicture.asset(
              'assets/icons/clock.svg',
              width: 16.sp,
              height: 16.sp,
              colorFilter: const ColorFilter.mode(
                Color(0xFF4A5565),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                c['date'] ?? context.l10n.noDate,
                style: AppTextStyles.school.copyWith(
                  color: const Color(0xFF4A5565),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNoDriverAlert(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(17.5.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(14.23.r),
        border: Border.all(color: const Color(0xFFFFC9C9), width: 1.24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/warning.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFE7000B),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 12.w),
              Text(
                context.l10n.noDriverAssigned,
                style: AppTextStyles.display.copyWith(
                  color: const Color(0xFF82181A),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Padding(
            padding: EdgeInsets.only(left: 32.5.w),
            child: Text(
              context.l10n.carpoolNeedsDriver,
              style: AppTextStyles.school.copyWith(
                color: const Color(0xFFC10007),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Padding(
            padding: EdgeInsets.only(left: 32.5.w),
            child: SizedBox(
              width: 182.w,
              height: 35.h,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE7000B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.16.r),
                  ),
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 7.h),
                ),
                onPressed: _isSubmitting ? null : _onBecomeDriverTap,
                child: Text(
                  context.l10n.becomeADriver,
                  style: AppTextStyles.mark.copyWith(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDriverBanner(Map<String, dynamic> c) {
    final driverData = _findDriverMember() ??
        {
          'name': c['driver'] ?? 'Driver',
          'rawName': c['driver'] ?? 'Driver',
          'avatar': c['driver_avatar'],
          'userId': c['driver_user_id'],
          'children': <String>[],
          'info': 'Community Member',
          'rating': 0,
          'reviews': 0,
        };

    final driverName = driverData['name']?.toString() ?? 'Driver';

    return Column(
      children: [
        GestureDetector(
          onTap: () => _openMemberProfile(driverData),
          child: Container(
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.26.r),
              boxShadow: AppColors.cardShadow,
            ),
            child: Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFDBEAFE), width: 2),
                  ),
                  child: UserAvatar(
                    userId: _memberUserId(driverData),
                    imageUrl: driverData['avatar']?.toString(),
                    fallbackName:
                    driverData['rawName']?.toString() ?? driverName,
                    radius: 29.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(CarpoolL10nHelper.displayDriver(context.l10n, driverName), style: AppTextStyles.social),
                      SizedBox(height: 2.h),
                      Text(
                        c['date'] ?? '',
                        style: AppTextStyles.school.copyWith(
                          color: const Color(0xFF4A5565),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                  EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: const Color(0x1A66B2A3),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    context.l10n.driver,
                    style: AppTextStyles.status.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_isCurrentUserDriver) ...[
          SizedBox(height: 20.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(24.w),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(14.23.r),
              border: Border.all(color: const Color(0xFFA4F4CF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset(
                      'assets/icons/car.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                        AppColors.primary,
                        BlendMode.srcIn,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      context.l10n.youAreTheDriver,
                      style: AppTextStyles.social.copyWith(
                        color: const Color(0xFF004F3B),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Padding(
                  padding: EdgeInsets.only(left: 32.5.w),
                  child: Text(
                    context.l10n.volunteeredAsDriver,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF007A55),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                Padding(
                  padding: EdgeInsets.only(left: 32.5.w),
                  child: SizedBox(
                    width: 182.w,
                    height: 39.h,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.16.r),
                        ),
                        elevation: 0,
                        side: BorderSide(
                          color: AppColors.primary,
                          width: 1.24.r,
                        ),
                      ),
                      onPressed: _isSubmitting ? null : _resignFromDrivingSeat,
                      child: Text(
                        context.l10n.removeDriverRole,
                        style: AppTextStyles.medium.copyWith(
                          fontSize: 14.sp,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildRoute(BuildContext context, Map<String, dynamic> c) {
    final pickupAddress = c['from'] ?? context.l10n.noPickupAddress;
    final destinationAddress = c['to'] ?? context.l10n.noDestinationAddress;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.route, style: AppTextStyles.message),
          SizedBox(height: 16.h),
          Row(
            children: [
              Container(
                width: 33.w,
                height: 33.w,
                padding: EdgeInsets.all(8.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFD0FAE5),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/location.svg',
                    width: 16.sp,
                    height: 16.sp,
                    colorFilter: const ColorFilter.mode(
                      AppColors.primary,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.pickup,
                      style: AppTextStyles.mark
                          .copyWith(fontSize: 16,color: const Color(0xFF101828)),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      pickupAddress,
                      style: AppTextStyles.school
                          .copyWith(color: const Color(0xFF4A5565)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: 17.w, top: 4.h, bottom: 4.h),
            child: Column(
              children: List.generate(2,
                    (i) => Container(
                  width: 2,
                  height: 5.h,
                  margin: EdgeInsets.only(bottom: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              Container(
                width: 33.w,
                height: 33.w,
                padding: EdgeInsets.all(8.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE2E2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/location.svg',
                    width: 16.sp,
                    height: 16.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFFE7000B),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.destination,
                      style: AppTextStyles.mark
                          .copyWith(fontSize: 16,color: const Color(0xFF101828)),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      destinationAddress,
                      style: AppTextStyles.school
                          .copyWith(color: const Color(0xFF4A5565)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 18.h),
          PrimaryButton(
            text: context.l10n.viewOnMap,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RouteMapScreen(carpool: c),
              ),
            ),
            icon: SvgPicture.asset(
              'assets/icons/send1.svg',
              width: 20.sp,
              height: 20.sp,
              colorFilter:
              const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembers() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/carpool_outlined.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF101828),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                context.l10n.membersCount(_members.length),
                style: AppTextStyles.message,
              ),
            ],
          ),
          SizedBox(height: 16.h),
          if (_members.isEmpty)
            Text(
              context.l10n.noMembersFound,
              style: AppTextStyles.school.copyWith(
                color: const Color(0xFF4A5565),
              ),
            )
          else
            ..._members.asMap().entries.map((entry) {
              final i = entry.key;
              final m = entry.value;
              final children = (m['children'] as List).cast<String>();
              final isExpanded = _expandedMembers.contains(i);
              final isOwner =
                  m['role']?.toString().toUpperCase() == 'OWNER';

              return Padding(
                padding: EdgeInsets.only(
                  bottom: i < _members.length - 1 ? 12.h : 0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () => setState(() {
                        if (isExpanded) {
                          _expandedMembers.remove(i);
                        } else {
                          _expandedMembers.add(i);
                        }
                      }),
                      child: Row(
                        children: [
                          UserAvatar(
                            userId: _memberUserId(m),
                            imageUrl: m['avatar']?.toString(),
                            fallbackName:
                            m['rawName']?.toString() ?? m['name']?.toString(),
                            radius: 22.r,
                          ),
                          SizedBox(width: 12.w),
                          Text(m['name'], style: AppTextStyles.social),
                          SizedBox(width: 6.w),
                          if (isOwner) _verifiedIcon(),
                          const Spacer(),
                        ],
                      ),
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: children.isNotEmpty
                          ? Padding(
                        padding:
                        EdgeInsets.only(left: 31.68.w, top: 8.h),
                        child: Column(
                          children: children.map((child) {
                            final childName =
                            child.split(',').first.trim();
                            return Padding(
                              padding: EdgeInsets.only(bottom: 4.h),
                              child: Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 1.5,
                                    height: 24.w,
                                    margin:
                                    EdgeInsets.only(right: 16.w),
                                    color: const Color(0xFFE5E7EB),
                                  ),
                                  Container(
                                    width: 24.w,
                                    height: 24.w,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFE5E7EB),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: Text(
                                        childName.isNotEmpty
                                            ? childName[0].toUpperCase()
                                            : '?',
                                        style:
                                        AppTextStyles.school.copyWith(
                                          fontSize: 12.sp,
                                          color: const Color(0xFF4A5565),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    child,
                                    style: AppTextStyles.school.copyWith(
                                      color: const Color(0xFF364153),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      )
                          : const SizedBox.shrink(),
                      crossFadeState: isExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 250),
                    ),
                    if (i < _members.length - 1)
                      Padding(
                        padding: EdgeInsets.only(top: 12.h),
                        child: Divider(
                          color: Colors.grey.shade300,
                          height: 1.24,
                          thickness: 1,
                        ),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildNotes(Map<String, dynamic> c) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.notes, style: AppTextStyles.message),
          SizedBox(height: 8.13.h),
          Text(
            c['notes']?.isNotEmpty == true
                ? c['notes']
                : context.l10n.defaultCarpoolNotes,
            style: AppTextStyles.school.copyWith(
              color: const Color(0xFF4A5565),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, Map<String, dynamic> c) {
    final hasDriver = _hasDriver(c);

    return Column(
      children: [
        if (hasDriver && _isCurrentUserDriver) ...[
          PrimaryButton(
            text: context.l10n.startTrip,
            height: 52.h,
            icon: SvgPicture.asset(
              'assets/icons/send1.svg',
              width: 20.sp,
              height: 20.sp,
              colorFilter:
              const ColorFilter.mode(Colors.white, BlendMode.srcIn),
            ),
            onPressed: _isSubmitting ? null : () => _startTrip(context, c),
          ),
          SizedBox(height: 12.h),
        ],
        Row(
          children: [
            Expanded(
              child: OutlineButton2(
                text: context.l10n.chat,
                height: 52.h,
                borderColor: AppColors.primary,
                textColor: AppColors.primary,
                icon: SvgPicture.asset(
                  'assets/icons/chat.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    AppColors.primary,
                    BlendMode.srcIn,
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatDetailScreen(
                      chatName: c['title'] ?? context.l10n.carpoolChat,
                      conversationId: c['conversationId']?.toString(),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: PrimaryButton(
                text: context.l10n.trackLive,
                height: 52.h,
                textColor: AppColors.white,
                icon: SvgPicture.asset(
                  'assets/icons/send1.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    AppColors.white,
                    BlendMode.srcIn,
                  ),
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RouteMapScreen(carpool: c),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}