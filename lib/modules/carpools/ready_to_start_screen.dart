import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/trip_in_progress_screen.dart';
import 'package:carpooling/services/carpool_service.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../widgets/app_buttons.dart';
import 'helpers/carpool_l10n_helper.dart';
import 'helpers/trip_resume_storage.dart';

class ReadyToStartScreen extends StatefulWidget {
  final Map<String, dynamic> carpool;

  const ReadyToStartScreen({super.key, required this.carpool});

  @override
  State<ReadyToStartScreen> createState() => _ReadyToStartScreenState();
}

class _ReadyToStartScreenState extends State<ReadyToStartScreen> {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  bool _isLoading = true;
  String? _errorMessage;
  bool _reachedTripInProgress = false;
  Map<String, dynamic> _carpoolView = {};
  List<Map<String, dynamic>> _children = [];

  String? get _carpoolId =>
      widget.carpool['carpoolId']?.toString() ??
      widget.carpool['id']?.toString() ??
      _carpoolView['carpoolId']?.toString() ??
      _carpoolView['id']?.toString();

  String get _title =>
      _carpoolView['title']?.toString().trim().isNotEmpty == true
          ? _carpoolView['title'].toString()
          : 'Carpool Trip';

  String get _date =>
      _carpoolView['date']?.toString().trim().isNotEmpty == true
          ? _carpoolView['date'].toString()
          : 'Date & Time TBD';

  String get _pickupAddress =>
      _carpoolView['from']?.toString().trim().isNotEmpty == true
          ? _carpoolView['from'].toString()
          : 'No pickup address';

  String get _destinationAddress =>
      _carpoolView['to']?.toString().trim().isNotEmpty == true
          ? _carpoolView['to'].toString()
          : 'No destination address';

  bool get _hasFallbackData =>
      _title != 'Carpool Trip' ||
      _pickupAddress != 'No pickup address' ||
      _destinationAddress != 'No destination address';

  @override
  void initState() {
    super.initState();
    _carpoolView = _buildFallbackView(widget.carpool);
    _children = _childrenFromPassedData(widget.carpool['tripChildren']);
    _loadCarpoolData();
  }

  Future<void> _loadCarpoolData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final carpoolId = _carpoolId;
    if (carpoolId == null || carpoolId.isEmpty) {
      setState(() {
        _isLoading = false;
        _errorMessage = _hasFallbackData ? null : 'Carpool not found';
      });
      return;
    }

    final result = await CarpoolService.getCarpoolDetails(carpoolId);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final members = data['members'] as List<dynamic>? ?? [];
      final pickupChecklist = _extractPickupChecklist(data);
      final apiChildren = _extractChildrenFromMembers(
        members,
        pickupChecklist: pickupChecklist,
      );

      setState(() {
        _carpoolView = _buildCarpoolView(
          raw: data,
          members: members,
          fallback: widget.carpool,
        );
        _children = apiChildren.isNotEmpty
            ? apiChildren
            : _childrenFromPassedData(widget.carpool['tripChildren']);
        _isLoading = false;
        _errorMessage = null;
      });
      return;
    }

    final message = result['message']?.toString() ?? 'Failed to load carpool';

    setState(() {
      _isLoading = false;
      _errorMessage = _hasFallbackData ? null : message;
    });

    if (_hasFallbackData && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  List<Map<String, dynamic>> _childrenFromPassedData(dynamic passed) {
    if (passed is! List || passed.isEmpty) return [];

    return passed
        .whereType<Map>()
        .map((item) {
          final child = Map<String, dynamic>.from(item);
          final pickedUp = child['pickedUp'] == true;
          return {
            'childId': child['childId']?.toString() ?? '',
            'name': child['name']?.toString() ?? 'Child',
            'status': pickedUp ? 'Ready' : 'Waiting',
            'pickedUp': pickedUp,
            'droppedOff': child['droppedOff'] == true,
          };
        })
        .toList();
  }

  Map<String, dynamic> _buildFallbackView(Map<String, dynamic> source) {
    final pickup = source['pickup'] as Map<String, dynamic>?;
    final dropoff = source['dropoff'] as Map<String, dynamic>?;

    return {
      'id': source['id']?.toString() ?? source['carpoolId']?.toString() ?? '',
      'carpoolId':
          source['carpoolId']?.toString() ?? source['id']?.toString() ?? '',
      'roundId': source['roundId']?.toString() ?? '',
      'title': source['title']?.toString() ?? '',
      'date': source['date']?.toString() ?? '',
      'from': source['from']?.toString() ?? _formatAddress(pickup) ?? '',
      'to': source['to']?.toString() ?? _formatAddress(dropoff) ?? '',
      'driver': source['driver']?.toString() ?? '',
      'driver_avatar': source['driver_avatar']?.toString(),
      'driver_user_id': source['driver_user_id'],
      'conversationId': source['conversationId']?.toString(),
      'pickup': pickup ?? <String, dynamic>{},
      'dropoff': dropoff ?? <String, dynamic>{},
    };
  }

  Map<String, dynamic> _buildCarpoolView({
    required Map<String, dynamic> raw,
    required List<dynamic> members,
    required Map<String, dynamic> fallback,
  }) {
    final pickup = raw['pickup'] as Map<String, dynamic>? ??
        raw['pickupAddress'] as Map<String, dynamic>? ??
        fallback['pickup'] as Map<String, dynamic>? ??
        {};
    final dropoff = raw['dropoff'] as Map<String, dynamic>? ??
        raw['dropoffAddress'] as Map<String, dynamic>? ??
        fallback['dropoff'] as Map<String, dynamic>? ??
        {};

    final driverInfo = _findDriverInfo(raw, members);
    final roundId = _extractRoundId(raw, fallbackRoundId: fallback['roundId']);
    final scheduleHeader = _formatScheduleHeader(raw);

    return {
      'id': raw['id']?.toString() ?? fallback['id']?.toString() ?? '',
      'carpoolId':
          raw['id']?.toString() ?? fallback['carpoolId']?.toString() ?? '',
      'roundId': roundId,
      'title': raw['title']?.toString() ?? fallback['title']?.toString() ?? '',
      'date': scheduleHeader.isNotEmpty && scheduleHeader != 'No Date'
          ? scheduleHeader
          : fallback['date']?.toString() ?? 'Date & Time TBD',
      'from': _formatAddress(pickup) ??
          fallback['from']?.toString() ??
          'No pickup address',
      'to': _formatAddress(dropoff) ??
          fallback['to']?.toString() ??
          'No destination address',
      'notes': raw['notes']?.toString() ?? fallback['notes']?.toString() ?? '',
      'driver': driverInfo['name'] ?? fallback['driver']?.toString() ?? '',
      'driver_avatar':
          driverInfo['avatar'] ?? fallback['driver_avatar']?.toString(),
      'driver_user_id':
          driverInfo['userId'] ?? fallback['driver_user_id'],
      'conversationId': raw['conversationId']?.toString() ??
          fallback['conversationId']?.toString(),
      'pickup': pickup,
      'dropoff': dropoff,
    };
  }

  Map<String, dynamic> _findDriverInfo(
    Map<String, dynamic> raw,
    List<dynamic> members,
  ) {
    final driverId = raw['driverId']?.toString();

    for (final member in members) {
      if (member is! Map<String, dynamic>) continue;

      final user = member['user'] as Map<String, dynamic>? ?? {};
      final userId =
          member['userId']?.toString() ?? user['id']?.toString() ?? '';
      final role = member['role']?.toString().toUpperCase() ?? '';

      if (driverId != null && userId == driverId) {
        return {
          'userId': userId,
          'name': user['name']?.toString() ?? 'Driver',
          'avatar': _extractAvatarUrl(user),
        };
      }

      if (role == 'DRIVER') {
        return {
          'userId': userId,
          'name': user['name']?.toString() ?? 'Driver',
          'avatar': _extractAvatarUrl(user),
        };
      }
    }

    final driverObj = raw['driver'];
    if (driverObj is Map<String, dynamic>) {
      return {
        'userId': driverObj['id']?.toString(),
        'name': driverObj['name']?.toString() ?? 'Driver',
        'avatar': _extractAvatarUrl(driverObj),
      };
    }

    return {};
  }

  String? _extractAvatarUrl(Map<String, dynamic> source) {
    final profilePicture = source['profilePicture'];
    if (profilePicture is Map<String, dynamic>) {
      return profilePicture['url']?.toString();
    }
    if (profilePicture is String && profilePicture.isNotEmpty) {
      return profilePicture;
    }
    return source['avatar']?.toString() ?? source['image']?.toString();
  }

  String _extractRoundId(
    Map<String, dynamic> raw, {
    dynamic fallbackRoundId,
  }) {
    final fallback = fallbackRoundId?.toString() ?? '';
    if (fallback.isNotEmpty) return fallback;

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

  List<Map<String, dynamic>> _extractPickupChecklist(Map<String, dynamic> raw) {
    final activeRound = raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;

    final checklist = activeRound?['pickupChecklist'] as List<dynamic>? ??
        activeRound?['pickup_checklist'] as List<dynamic>? ??
        raw['pickupChecklist'] as List<dynamic>? ??
        [];

    return checklist
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> _extractChildrenFromMembers(
    List<dynamic> members, {
    List<Map<String, dynamic>> pickupChecklist = const [],
  }) {
    final checklistByChildId = <String, String>{};
    for (final item in pickupChecklist) {
      final childId = item['childId']?.toString() ?? '';
      if (childId.isEmpty) continue;
      checklistByChildId[childId] =
          item['status']?.toString().toUpperCase() ?? 'PENDING';
    }

    final children = <Map<String, dynamic>>[];

    for (final member in members) {
      if (member is! Map<String, dynamic>) continue;

      final memberChildren = member['children'] as List<dynamic>? ?? [];
      for (final child in memberChildren) {
        if (child is! Map<String, dynamic>) continue;

        final name = child['name']?.toString().trim() ?? '';
        if (name.isEmpty) continue;

        final childId = child['id']?.toString() ?? '';
        final apiStatus = checklistByChildId[childId];

        children.add({
          'childId': childId,
          'name': name,
          'status': _mapChildStatus(apiStatus),
          'pickedUp': apiStatus == 'PRESENT',
          'droppedOff': false,
        });
      }
    }

    return children;
  }

  String _mapChildStatus(String? apiStatus) {
    switch (apiStatus?.toUpperCase()) {
      case 'PRESENT':
        return 'Ready';
      case 'ABSENT':
        return 'Absent';
      case 'PENDING':
      default:
        return 'Waiting';
    }
  }

  String? _formatAddress(Map<String, dynamic>? address) {
    if (address == null || address.isEmpty) return null;

    final parts = <String>[
      address['addressLine1']?.toString() ?? '',
      address['addressLine2']?.toString() ?? '',
      address['city']?.toString() ?? '',
      address['state']?.toString() ?? '',
      address['postalCode']?.toString() ?? address['zipCode']?.toString() ?? '',
    ]
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return null;
    return parts.join(', ');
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

  Map<String, dynamic> _tripCarpoolPayload() {
    return {
      ...widget.carpool,
      ..._carpoolView,
      'tripChildren': _children.map((child) {
        final pickedUp = child['pickedUp'] == true;
        final isAbsent = child['status']?.toString().toLowerCase() == 'absent';

        return {
          'childId': child['childId']?.toString() ?? '',
          'name': child['name']?.toString() ?? 'Child',
          'status': pickedUp ? 'On board' : 'Waiting for pickup',
          'pickedUp': pickedUp,
          'droppedOff': child['droppedOff'] == true,
          if (isAbsent) 'unattended': true,
        };
      }).toList(),
    };
  }

  Future<void> _popWithResumeResult() async {
    final carpoolId = _carpoolId;
    if (carpoolId != null && carpoolId.isNotEmpty) {
      await TripResumeStorage.save(
        carpoolId: carpoolId,
        target: _reachedTripInProgress ? 'inProgress' : 'readyToStart',
        payload: _tripCarpoolPayload(),
      );
    }

    if (!mounted) return;
    Navigator.pop(
      context,
      _reachedTripInProgress ? 'inProgress' : 'ready',
    );
  }

  Future<void> _openTripInProgress() async {
    setState(() => _reachedTripInProgress = true);
    final payload = _tripCarpoolPayload();
    final carpoolId = _carpoolId;
    if (carpoolId != null && carpoolId.isNotEmpty) {
      await TripResumeStorage.save(
        carpoolId: carpoolId,
        target: 'inProgress',
        payload: payload,
      );
    }

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => TripInProgressScreen(
          carpool: _tripCarpoolPayload(),
        ),
      ),
    );
    if (!mounted) return;
    if (result == 'completed') {
      Navigator.pop(context, 'completed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _popWithResumeResult();
      },
      child: Scaffold(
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
            onTap: _popWithResumeResult,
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
        title: Text(context.l10n.readyToStart, style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Divider(
            color: Colors.grey.shade300,
            height: 2,
            thickness: 2,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? _buildErrorState()
              : SingleChildScrollView(
                  padding: EdgeInsets.all(24.38.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderCard(),
                      SizedBox(height: 20.h),
                      _buildRoute(),
                      SizedBox(height: 20.h),
                      _buildChildrenList(),
                      SizedBox(height: 20.h),
                      _buildBeforeStartingCard(),
                      SizedBox(height: 20.h),
                      PrimaryButton(
                        text: context.l10n.startTrip,
                        icon: SvgPicture.asset(
                          'assets/icons/arrow_send.svg',
                          width: 24.sp,
                          height: 24.sp,
                          colorFilter: const ColorFilter.mode(
                            Colors.white,
                            BlendMode.srcIn,
                          ),
                        ),
                        onPressed: _children.isEmpty
                            ? null
                            : () => _showStartTripDialog(context),
                      ),
                      SizedBox(height: 16.h),
                    ],
                  ),
                ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _errorMessage == 'Carpool not found'
                  ? context.l10n.carpoolNotFound
                  : (_errorMessage == 'Something went wrong'
                      ? context.l10n.somethingWentWrong
                      : (_errorMessage ?? context.l10n.somethingWentWrong)),
              textAlign: TextAlign.center,
              style: AppTextStyles.medium.copyWith(
                color: const Color(0xFF4A5565),
              ),
            ),
            SizedBox(height: 16.h),
            PrimaryButton(
              text: context.l10n.retry,
              onPressed: _loadCarpoolData,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.38.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF155DFC), Color(0xFF9810FA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.26.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _title == 'Carpool Trip' ? context.l10n.carpoolTrip : _title,
            style: AppTextStyles.heading.copyWith(color: Colors.white),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/clock.svg',
                width: 16.sp,
                height: 16.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFDBEAFE),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  _date == 'Date & Time TBD' ? context.l10n.dateTimeTbd : _date,
                  style: AppTextStyles.medium.copyWith(
                    color: const Color(0xFFDBEAFE),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBeforeStartingCard() {
    return Container(
      padding: EdgeInsets.all(24.38.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14.23.r),
        border: Border.all(color: const Color(0xFFFEE685)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/info_outline.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFE17100),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                context.l10n.beforeStarting,
                style: AppTextStyles.head.copyWith(
                  color: const Color(0xFF7B3306),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          ...[
            context.l10n.checklistVehicleReady,
            context.l10n.checklistSeatBelts,
            context.l10n.checklistPhoneCharged,
            context.l10n.checklistRoutePlanned,
          ].map(
            (String item) => Padding(
              padding: EdgeInsets.only(bottom: 4.h),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/tick.svg',
                    width: 20.sp,
                    height: 20.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF973C00),
                      BlendMode.srcIn,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    item,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF973C00),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showStartTripDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 32.r,
                backgroundColor: const Color(0xFFD0FAE5),
                child: SvgPicture.asset(
                  'assets/icons/arrow_send.svg',
                  width: 32.sp,
                  height: 32.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF2A8D79),
                    BlendMode.srcIn,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Text(context.l10n.readyToStartQuestion, style: AppTextStyles.tagline),
              SizedBox(height: 12.h),
              Text(
                context.l10n.readyToStartMessage,
                textAlign: TextAlign.center,
                style: AppTextStyles.medium.copyWith(
                  color: const Color(0xFF4A5565),
                ),
              ),
              SizedBox(height: 26.h),
              Row(
                children: [
                  Expanded(
                    child: OutlineButton2(
                      text: context.l10n.cancel,
                      backgroundColor: const Color(0xFFE5E7EB),
                      height: 44.h,
                      textColor: const Color(0xFF364153),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: PrimaryButton(
                      text: context.l10n.startTrip,
                      textColor: Colors.white,
                      height: 44.h,
                      onPressed: () {
                        Navigator.pop(context);
                        _openTripInProgress();
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoute() {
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                      style: AppTextStyles.mark.copyWith(
                        color: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _pickupAddress == 'No pickup address'
                          ? context.l10n.noPickupAddress
                          : _pickupAddress,
                      style: AppTextStyles.school.copyWith(
                        color: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.only(left: 17.w, top: 4.h, bottom: 4.h),
            child: Column(
              children: List.generate(3,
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                      style: AppTextStyles.mark.copyWith(
                        color: const Color(0xFF101828),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      _destinationAddress == 'No destination address'
                          ? context.l10n.noDestinationAddress
                          : _destinationAddress,
                      style: AppTextStyles.school.copyWith(
                        color: const Color(0xFF4A5565),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChildrenList() {
    if (_children.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(24.38.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.23.r),
          boxShadow: AppColors.cardShadow,
        ),
        child: Text(
          context.l10n.noChildrenForCarpool,
          style: AppTextStyles.school.copyWith(color: const Color(0xFF6A7282)),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24.38.w),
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
                context.l10n.childrenCount(_children.length),
                style: AppTextStyles.name.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          ..._children.map(_buildChildTile),
        ],
      ),
    );
  }

  Widget _buildChildTile(Map<String, dynamic> child) {
    final name = child['name']?.toString() ?? context.l10n.child;
    final status = child['status']?.toString() ?? 'Waiting';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    final isAbsent = status.toLowerCase() == 'absent';
    final isReady = status.toLowerCase() == 'ready';

    final badgeColor = isAbsent
        ? const Color(0xFFFFE2E2)
        : isReady
            ? const Color(0xFFD0FAE5)
            : const Color(0xFFE5E7EB);
    final badgeTextColor = isAbsent
        ? const Color(0xFFE7000B)
        : isReady
            ? const Color(0xFF2A8D79)
            : const Color(0xFF364153);

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10.16.r),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20.r,
            backgroundColor: const Color(0xFFDBEAFE),
            child: Text(
              initial,
              style: AppTextStyles.cs.copyWith(color: AppColors.primary),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              name,
              style: AppTextStyles.display.copyWith(
                color: const Color(0xFF101828),
              ),
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              CarpoolL10nHelper.displayChildStatus(context.l10n, status),
              style: AppTextStyles.time.copyWith(color: badgeTextColor),
            ),
          ),
        ],
      ),
    );
  }
}
