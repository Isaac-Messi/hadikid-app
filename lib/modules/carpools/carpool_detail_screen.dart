import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/ready_to_start_screen.dart';
import 'package:carpooling/modules/carpools/trip_in_progress_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../core/app_storage.dart';
import '../../services/carpool_service.dart';
import 'carpool_profile_screen.dart';
import 'create_carpool_screen.dart';
import 'helpers/carpool_detail_mapper.dart';
import 'helpers/trip_resume_storage.dart';
import 'widgets/carpool_detail_action_buttons.dart';
import 'widgets/carpool_detail_app_bar_actions.dart';
import 'widgets/carpool_detail_members_section.dart';
import 'widgets/carpool_detail_sections.dart';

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

  String? get _carpoolId =>
      _carpool['id']?.toString() ?? widget.carpool['id']?.toString();

  Map<String, dynamic> _carpoolViewFor(AppLocalizations l10n) =>
      CarpoolDetailMapper.buildCarpoolView(
        raw: _carpool,
        members: _members,
        l10n: l10n,
        myUserId: _myUserId,
      );

  Map<String, dynamic> _driverDataFor(Map<String, dynamic> view) {
    return CarpoolDetailMapper.findDriverMember(
          rawCarpool: _carpool,
          members: _members,
          myUserId: _myUserId,
        ) ??
        {
          'name': view['driver'] ?? 'Driver',
          'rawName': view['driver'] ?? 'Driver',
          'avatar': view['driver_avatar'],
          'userId': view['driver_user_id'],
          'children': <String>[],
          'info': 'Community Member',
          'rating': 0,
          'reviews': 0,
        };
  }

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
      _restoreTripResume();
    }
  }

  Future<void> _initScreen() async {
    _myUserId = await AppStorage.getUserId();
    if (_carpoolId != null && _carpoolId!.isNotEmpty) {
      await _loadCarpoolDetails();
      await _restoreTripResume();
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
        _members = CarpoolDetailMapper.parseMembers(
          members: data['members'] as List<dynamic>? ?? [],
          myUserId: _myUserId,
        );
        _isCurrentUserDriver = CarpoolDetailMapper.resolveIsCurrentUserDriver(
          data: data,
          myUserId: _myUserId,
        );
        _isCurrentUserOwner = CarpoolDetailMapper.resolveIsCurrentUserOwner(
          data: data,
          myUserId: _myUserId,
        );
        _isCurrentUserMember = CarpoolDetailMapper.resolveIsCurrentUserMember(
          data: data,
          myUserId: _myUserId,
        );
        _expandedMembers
          ..clear()
          ..addAll(List.generate(_members.length, (i) => i));
        _isLoading = false;
        _hasLoadedOnce = true;
      });
    } else {
      final messenger = ScaffoldMessenger.of(context);
      final failedMessage =
          result['message']?.toString() ?? context.l10n.failedToLoadCarpool;

      setState(() {
        _isLoading = false;
        _hasLoadedOnce = true;
      });
      messenger.showSnackBar(SnackBar(content: Text(failedMessage)));
    }
  }

  Future<void> _restoreTripResume() async {
    if (_carpoolId == null) return;

    final stored = await TripResumeStorage.loadForCarpool(_carpoolId!);
    if (stored == null || !mounted) return;

    final target = stored['target']?.toString();
    final payload = stored['payload'];
    if (payload is! Map<String, dynamic>) return;

    setState(() {
      _tripResumePayload = Map<String, dynamic>.from(payload);
      _tripResumeTarget = target == 'inProgress'
          ? _TripResumeTarget.inProgress
          : _TripResumeTarget.readyToStart;
    });
  }

  Future<void> _persistTripResume() async {
    if (_carpoolId == null ||
        _tripResumePayload == null ||
        _tripResumeTarget == _TripResumeTarget.none) {
      return;
    }

    await TripResumeStorage.save(
      carpoolId: _carpoolId!,
      target: _tripResumeTarget == _TripResumeTarget.inProgress
          ? 'inProgress'
          : 'readyToStart',
      payload: _tripResumePayload!,
    );
  }

  void _handleTripFlowResult(String? result) {
    if (result == 'completed') {
      _tripResumeTarget = _TripResumeTarget.none;
      _tripResumePayload = null;
      TripResumeStorage.clear();
      _loadCarpoolDetails(showLoading: false);
      return;
    }
    if (result == 'inProgress') {
      setState(() => _tripResumeTarget = _TripResumeTarget.inProgress);
      _persistTripResume();
      return;
    }
    if (result == 'ready') {
      setState(() => _tripResumeTarget = _TripResumeTarget.readyToStart);
      _persistTripResume();
    }
  }

  Future<void> _openReadyToStart(Map<String, dynamic> payload) async {
    _tripResumePayload = payload;
    _tripResumeTarget = _TripResumeTarget.readyToStart;
    final navigator = Navigator.of(context);
    await _persistTripResume();
    final result = await navigator.push<String>(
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
    final navigator = Navigator.of(context);
    await _persistTripResume();
    final result = await navigator.push<String>(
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

  Future<void> _deleteCarpool() async {
    if (_carpoolId == null) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final failedMessage = l10n.failedToDeleteCarpool;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.deleteCarpool(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      navigator.pop(true);
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? failedMessage)),
      );
    }
  }

  Future<void> _leaveCarpool() async {
    if (_carpoolId == null) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final failedMessage = l10n.failedToLeaveCarpool;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.leaveCarpool(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      navigator.pop(true);
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? failedMessage)),
      );
    }
  }

  Future<void> _assignMyselfAsDriver() async {
    if (_carpoolId == null) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final failedMessage = l10n.failedToAssignDriver;
    final successMessage = l10n.youAreNowDriver;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.assignMyselfAsDriver(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      await _loadCarpoolDetails();
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(successMessage)));
      }
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? failedMessage)),
      );
    }
  }

  Future<void> _resignFromDrivingSeat() async {
    if (_carpoolId == null) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final failedMessage = l10n.failedToRemoveDriver;
    final successMessage = l10n.removedFromDriverSeat;

    setState(() => _isSubmitting = true);
    final result = await CarpoolService.resignFromDrivingSeat(_carpoolId!);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      await _loadCarpoolDetails();
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(successMessage)));
      }
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? failedMessage)),
      );
    }
  }

  Future<void> _startTrip(Map<String, dynamic> c) async {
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

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final freshView = _carpoolViewFor(l10n);
    final roundId = freshView['roundId']?.toString() ?? '';
    if (roundId.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.roundNotFoundForCarpool)),
      );
      return;
    }

    final payload = CarpoolDetailMapper.buildTripNavigationPayload(
      view: freshView,
      carpoolId: _carpoolId,
      rawCarpool: _carpool,
    );

    if (CarpoolDetailMapper.isRoundInProgress(_carpool)) {
      if (CarpoolDetailMapper.shouldOpenTripInProgress(_carpool)) {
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
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? l10n.failedToStartTrip,
          ),
        ),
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
          userId: CarpoolDetailMapper.memberUserId(member),
        ),
      ),
    );
  }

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

  Future<void> _onEditCarpool() async {
    await _loadCarpoolDetails(showLoading: false);
    if (!mounted) return;

    final navigator = Navigator.of(context);
    await navigator.push(
      MaterialPageRoute(
        builder: (_) => CreateCarpoolScreen(
          carpoolToEdit: _carpoolViewFor(context.l10n),
        ),
      ),
    );
    if (mounted) {
      await _loadCarpoolDetails(showLoading: false);
    }
  }

  void _toggleMemberExpanded(int index) {
    setState(() {
      if (_expandedMembers.contains(index)) {
        _expandedMembers.remove(index);
      } else {
        _expandedMembers.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _carpoolViewFor(context.l10n);
    final hasDriver = CarpoolDetailMapper.hasDriver(
      rawCarpool: _carpool,
      view: c,
    );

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
        actions: [
          CarpoolDetailAppBarActions(
            isOwner: _isCurrentUserOwner,
            isSubmitting: _isSubmitting,
            onEdit: _onEditCarpool,
            onDelete: _deleteCarpool,
            onLeave: _leaveCarpool,
          ),
        ],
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
                CarpoolDetailHeader(carpoolView: c),
                SizedBox(height: 20.32.h),
                if (!hasDriver && _isCurrentUserMember)
                  CarpoolDetailNoDriverAlert(
                    isSubmitting: _isSubmitting,
                    onBecomeDriver: _onBecomeDriverTap,
                  ),
                if (!hasDriver && _isCurrentUserMember)
                  SizedBox(height: 20.32.h),
                if (hasDriver) ...[
                  CarpoolDetailDriverBanner(
                    carpoolView: c,
                    driverData: _driverDataFor(c),
                    isCurrentUserDriver: _isCurrentUserDriver,
                    isSubmitting: _isSubmitting,
                    onDriverTap: () => _openMemberProfile(_driverDataFor(c)),
                    onResignFromDriving: _resignFromDrivingSeat,
                  ),
                  SizedBox(height: 20.32.h),
                ],
                CarpoolDetailRouteSection(carpoolView: c),
                SizedBox(height: 20.32.h),
                CarpoolDetailMembersSection(
                  members: _members,
                  expandedMembers: _expandedMembers,
                  onToggleMember: _toggleMemberExpanded,
                ),
                SizedBox(height: 20.32.h),
                CarpoolDetailNotesSection(carpoolView: c),
                SizedBox(height: 20.32.h),
                CarpoolDetailActionButtons(
                  carpoolView: c,
                  rawCarpool: _carpool,
                  hasDriver: hasDriver,
                  isCurrentUserDriver: _isCurrentUserDriver,
                  isSubmitting: _isSubmitting,
                  onStartTrip: () => _startTrip(c),
                ),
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
}
