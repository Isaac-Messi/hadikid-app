import 'dart:async';
import 'package:carpooling/core/app_settings.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/widgets/carpool_action_buttons.dart';
import 'package:carpooling/core/phone_launcher_helper.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../services/carpool_service.dart';
import '../../services/directions_service.dart';
import '../../widgets/custom_delete_dialog.dart';
import 'helpers/trip_child_mapper.dart';
import 'helpers/trip_location_helper.dart';
import 'helpers/carpool_route_cache.dart';
import 'helpers/directions_route_cache.dart';
import 'helpers/trip_route_metrics_helper.dart';
import 'helpers/trip_resume_storage.dart';
import 'my_carpools_screen.dart';
import 'widgets/trip_checklist.dart';
import 'widgets/trip_emergency_button.dart';
import 'widgets/trip_in_progress_header.dart';
import 'widgets/trip_progress_actions.dart';

class TripInProgressScreen extends StatefulWidget {
  final Map<String, dynamic> carpool;

  const TripInProgressScreen({super.key, required this.carpool});

  @override
  State<TripInProgressScreen> createState() => _TripInProgressScreenState();
}

class _TripInProgressScreenState extends State<TripInProgressScreen> {
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isPickupPhase = true;
  bool _arrivedManually = false;
  late List<Map<String, dynamic>> _children;
  late Map<String, dynamic> _carpoolData;

  Timer? _driverLocationTimer;
  Timer? _routeMetricsTimer;
  double? _driverLat;
  double? _driverLng;

  DirectionsRoute? _pickupToDropoffRoute;
  DirectionsRoute? _vehicleToDropoffRoute;
  LatLng? _lastLegFetchPosition;
  bool _isRefreshingRouteMetrics = false;

  String get _roundId => _carpoolData['roundId']?.toString() ?? '';

  String? get _carpoolId =>
      _carpoolData['carpoolId']?.toString() ??
      _carpoolData['id']?.toString();

  LatLng? get _pickupLatLng =>
      TripLocationHelper.readLatLng(_carpoolData['pickup']);

  LatLng? get _dropoffLatLng =>
      TripLocationHelper.readLatLng(_carpoolData['dropoff']);

  LatLng? get _vehicleLatLng {
    if (_driverLat == null || _driverLng == null) return null;
    return LatLng(_driverLat!, _driverLng!);
  }

  TripRouteMetrics get _routeMetrics => TripRouteMetricsHelper.forTripInProgress(
        vehicle: _vehicleLatLng,
        pickup: _pickupLatLng,
        dropoff: _dropoffLatLng,
        pickupToDropoffRoute: _pickupToDropoffRoute,
        vehicleToDropoffRoute: _vehicleToDropoffRoute,
      );

  String get _etaText => TripLocationHelper.formatTravelTime(
        _routeMetrics.displayEtaMinutes,
      );

  String get _remainingText =>
      TripLocationHelper.formatDistance(_routeMetrics.displayDistanceKm);

  int get _pickedUpCount => TripChildMapper.pickedUpCount(_children);

  int get _droppedOffCount => TripChildMapper.droppedOffCount(_children);

  bool get _allDroppedOff => TripChildMapper.allDroppedOff(_children);

  bool get _showMarkArrived =>
      !_isPickupPhase && !_allDroppedOff && !_arrivedManually;

  bool get _showCompleteTrip => !_isPickupPhase && _allDroppedOff;

  @override
  void initState() {
    super.initState();
    _carpoolData = Map<String, dynamic>.from(widget.carpool);
    _children = TripChildMapper.initChildrenFromCarpool(widget.carpool);
    _syncPhaseFromChildren();
    _loadTripData();
    _startDriverLocationTracking();
  }

  @override
  void dispose() {
    _driverLocationTimer?.cancel();
    _routeMetricsTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPlannedRoute() async {
    final pickup = _pickupLatLng;
    final dropoff = _dropoffLatLng;
    if (pickup == null || dropoff == null) return;

    final carpoolId = _carpoolId;
    final route = carpoolId != null && carpoolId.isNotEmpty
        ? await CarpoolRouteCache.getOrFetch(
            carpoolId: carpoolId,
            pickup: pickup,
            dropoff: dropoff,
          )
        : await DirectionsService.getRoute(pickup, dropoff);

    final resolved = route ??
        DirectionsService.buildStraightLineFallback(pickup, dropoff);
    if (!mounted) return;

    setState(() => _pickupToDropoffRoute = resolved);
    _scheduleRouteMetricsRefresh();
  }

  void _scheduleRouteMetricsRefresh() {
    _routeMetricsTimer?.cancel();
    _routeMetricsTimer = Timer(
      const Duration(seconds: 3),
      _refreshRouteMetrics,
    );
  }

  Future<void> _refreshRouteMetrics() async {
    if (_isRefreshingRouteMetrics) return;
    _isRefreshingRouteMetrics = true;

    try {
      final vehicle = _vehicleLatLng;
      final dropoff = _dropoffLatLng;

      DirectionsRoute? vehicleToDropoffRoute;

      if (vehicle != null &&
          dropoff != null &&
          TripRouteMetricsHelper.isVehicleNearTrip(
            vehicle: vehicle,
            pickup: _pickupLatLng,
            dropoff: dropoff,
          )) {
        _lastLegFetchPosition = vehicle;
        final fetched =
            await DirectionsRouteCache.getOrFetchLeg(vehicle, dropoff);
        vehicleToDropoffRoute = fetched ??
            _vehicleToDropoffRoute ??
            DirectionsService.buildStraightLineFallback(vehicle, dropoff);
      }

      if (!mounted) return;
      setState(() => _vehicleToDropoffRoute = vehicleToDropoffRoute);
    } finally {
      _isRefreshingRouteMetrics = false;
    }
  }

  Future<void> _persistTripResume() async {
    final carpoolId = _carpoolId;
    if (carpoolId == null || carpoolId.isEmpty) return;

    await TripResumeStorage.save(
      carpoolId: carpoolId,
      target: 'inProgress',
      payload: _carpoolData,
    );
  }

  Future<void> _loadTripData() async {
    final carpoolId = _carpoolId;
    if (carpoolId == null || carpoolId.isEmpty) {
      setState(() => _isLoading = false);
      await _loadPlannedRoute();
      return;
    }

    final result = await CarpoolService.getCarpoolDetails(carpoolId);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final members = data['members'] as List<dynamic>? ?? [];
      final pickupChecklist =
          TripChildMapper.extractChecklist(data, isPickup: true);
      final dropoffChecklist =
          TripChildMapper.extractChecklist(data, isPickup: false);
      final apiChildren = TripChildMapper.buildChildrenFromApi(
        members,
        pickupChecklist: pickupChecklist,
        dropoffChecklist: dropoffChecklist,
      );

      setState(() {
        _carpoolData = {
          ..._carpoolData,
          'pickup': data['pickup'] ?? _carpoolData['pickup'],
          'dropoff': data['dropoff'] ?? _carpoolData['dropoff'],
          'members': members,
          'driverId': data['driverId'],
        };
        if (apiChildren.isNotEmpty) {
          _children = apiChildren;
        }
        _syncPhaseFromChildren();
        _isLoading = false;
      });
      _scheduleRouteMetricsRefresh();
      await _loadPlannedRoute();
      return;
    }

    setState(() => _isLoading = false);
    await _loadPlannedRoute();
  }

  void _syncPhaseFromChildren() {
    _isPickupPhase = TripChildMapper.isPickupPhase(_children);
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _dialPhone(String phone) async {
    final launched = await PhoneLauncherHelper.dial(phone);
    if (launched) return;

    if (!mounted) return;
    _showSnack(context.l10n.couldNotOpenPhoneDialer);
  }

  Future<void> _startDriverLocationTracking() async {
    if (!AppSettings.instance.childPickupDropoff) return;

    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    _driverLocationTimer?.cancel();
    _driverLocationTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _updateDriverLocation(),
    );

    await _updateDriverLocation();
  }

  Future<void> _updateDriverLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: AppSettings.instance.locationSettings,
      );
      if (!mounted) return;

      setState(() {
        _driverLat = pos.latitude;
        _driverLng = pos.longitude;
      });

      final next = LatLng(pos.latitude, pos.longitude);
      if (DirectionsRouteCache.hasMovedEnough(_lastLegFetchPosition, next)) {
        _scheduleRouteMetricsRefresh();
      }

      final carpoolId = _carpoolId;
      if (carpoolId != null && carpoolId.isNotEmpty) {
        await CarpoolService.updateVehicleLocation(
          carpoolId: carpoolId,
          latitude: pos.latitude,
          longitude: pos.longitude,
        );
      }
    } catch (_) {}
  }

  Future<bool> _updatePickupChecklist({
    required String childId,
    required String status,
    String? note,
  }) async {
    if (_roundId.isEmpty || childId.isEmpty) return false;

    final failureMessage = context.l10n.failedToUpdatePickup;

    final body = <String, dynamic>{
      'childId': childId,
      'status': status,
    };
    if (note != null && note.isNotEmpty) {
      body['note'] = note;
    }

    final result = await CarpoolService.updatePickupChecklist(
      roundId: _roundId,
      checklist: [body],
    );

    if (result['success'] != true) {
      _showSnack(result['message']?.toString() ?? failureMessage);
      return false;
    }
    return true;
  }

  Future<bool> _updateDropoffChecklist({
    required String childId,
    required String status,
    String? note,
  }) async {
    if (_roundId.isEmpty || childId.isEmpty) return false;

    final failureMessage = context.l10n.failedToUpdateDropoff;

    final body = <String, dynamic>{
      'childId': childId,
      'status': status,
    };
    if (note != null && note.isNotEmpty) {
      body['note'] = note;
    }

    final result = await CarpoolService.updateDropoffChecklist(
      roundId: _roundId,
      checklist: [body],
    );

    if (result['success'] != true) {
      _showSnack(result['message']?.toString() ?? failureMessage);
      return false;
    }
    return true;
  }

  Future<void> _onPickupTap(int index) async {
    if (_isSubmitting || _children[index]['absent'] == true) return;

    final wasPickedUp = _children[index]['pickedUp'] == true;
    final newPickedUp = !wasPickedUp;
    final childId = _children[index]['childId']?.toString() ?? '';

    setState(() {
      _children[index]['pickedUp'] = newPickedUp;
      _children[index]['status'] =
          newPickedUp ? 'On board' : 'Waiting for pickup';
      if (_children.every((c) => c['pickedUp'] == true || c['absent'] == true)) {
        _isPickupPhase = false;
      } else {
        _isPickupPhase = true;
      }
    });

    setState(() => _isSubmitting = true);
    final ok = await _updatePickupChecklist(
      childId: childId,
      status: newPickedUp ? 'PRESENT' : 'PENDING',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      setState(() {
        _children[index]['pickedUp'] = wasPickedUp;
        _children[index]['status'] =
            wasPickedUp ? 'On board' : 'Waiting for pickup';
        _syncPhaseFromChildren();
      });
    }
  }

  Future<void> _onDropoffTap(int index) async {
    if (_isSubmitting || _children[index]['absent'] == true) return;

    final wasDroppedOff = _children[index]['droppedOff'] == true;
    final newDroppedOff = !wasDroppedOff;
    final childId = _children[index]['childId']?.toString() ?? '';

    setState(() {
      _children[index]['droppedOff'] = newDroppedOff;
    });

    setState(() => _isSubmitting = true);
    final ok = await _updateDropoffChecklist(
      childId: childId,
      status: newDroppedOff ? 'PRESENT' : 'PENDING',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      setState(() {
        _children[index]['droppedOff'] = wasDroppedOff;
      });
    }
  }

  Future<void> _undoPickup(int index) async {
    if (_isSubmitting) return;

    final childId = _children[index]['childId']?.toString() ?? '';

    setState(() {
      _children[index]['pickedUp'] = false;
      _children[index]['status'] = 'Waiting for pickup';
      _isPickupPhase = true;
    });

    setState(() => _isSubmitting = true);
    final ok = await _updatePickupChecklist(childId: childId, status: 'PENDING');
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      setState(() {
        _children[index]['pickedUp'] = true;
        _children[index]['status'] = 'On board';
        _syncPhaseFromChildren();
      });
    }
  }

  Future<void> _undoDropoff(int index) async {
    if (_isSubmitting) return;

    final childId = _children[index]['childId']?.toString() ?? '';

    setState(() => _children[index]['droppedOff'] = false);

    setState(() => _isSubmitting = true);
    final ok =
        await _updateDropoffChecklist(childId: childId, status: 'PENDING');
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      setState(() => _children[index]['droppedOff'] = true);
    }
  }

  void _showAbsentConfirmation(BuildContext dialogContext, int index) {
    CustomDeleteDialog.show(
      context: dialogContext,
      title: dialogContext.l10n.confirmation,
      message: dialogContext.l10n.markChildAbsentConfirmFull,
      onConfirm: () => _markChildAbsent(index),
    );
  }

  Future<void> _markChildAbsent(int index) async {
    if (_isSubmitting) return;

    final childId = _children[index]['childId']?.toString() ?? '';

    setState(() {
      _children[index]['absent'] = true;
      _children[index]['unattended'] = true;
      _children[index]['pickedUp'] = false;
      _children[index]['status'] = 'Absent';
      if (_children.every((c) => c['pickedUp'] == true || c['absent'] == true)) {
        _isPickupPhase = false;
      }
    });

    setState(() => _isSubmitting = true);
    final ok = await _updatePickupChecklist(
      childId: childId,
      status: 'ABSENT',
      note: 'Unattended',
    );
    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!ok) {
      setState(() {
        _children[index]['absent'] = false;
        _children[index].remove('unattended');
        _children[index]['status'] = 'Waiting for pickup';
        _syncPhaseFromChildren();
      });
    }
  }

  Future<void> _onMarkArrived() async {
    if (_isSubmitting || _roundId.isEmpty) return;

    setState(() => _isSubmitting = true);

    final checklist = _children
        .where((c) => c['absent'] != true)
        .map((c) => {
              'childId': c['childId']?.toString() ?? '',
              'status': 'PRESENT',
            })
        .where((item) => (item['childId'] as String).isNotEmpty)
        .toList();

    final result = await CarpoolService.updateDropoffChecklist(
      roundId: _roundId,
      checklist: checklist,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      setState(() {
        _arrivedManually = true;
        _isPickupPhase = false;
        for (final child in _children) {
          if (child['absent'] != true) {
            child['droppedOff'] = true;
          }
        }
      });
    } else {
      _showSnack(
        result['message']?.toString() ?? context.l10n.failedToMarkArrived,
      );
    }
  }

  Future<void> _onBackPressed() async {
    await _persistTripResume();
    if (!mounted) return;
    Navigator.pop(context, 'inProgress');
  }

  void _showCompleteTripDialog() {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);

    CustomDeleteDialog.show(
      context: context,
      title: l10n.completeThisTripTitle,
      message: l10n.completeThisTripMessageFull,
      confirmText: l10n.completeTrip,
      confirmColor: AppColors.primary,
      icon: Container(
        width: 64.w,
        height: 64.w,
        decoration: const BoxDecoration(
          color: Color(0xFFD0FAE5),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: SvgPicture.asset(
            'assets/icons/check1.svg',
            width: 32.sp,
            height: 32.sp,
            colorFilter: const ColorFilter.mode(
              Color(0xFF009966),
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
      onConfirm: () async {
        if (_roundId.isEmpty) {
          _showSnack(l10n.roundNotFound);
          return;
        }

        setState(() => _isSubmitting = true);
        final result = await CarpoolService.completeRound(_roundId);
        if (!mounted) return;
        setState(() => _isSubmitting = false);

        if (result['success'] == true) {
          await TripResumeStorage.clear();
          if (!mounted) return;
          navigator.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const MyCarpoolsScreen()),
            (route) => false,
          );
        } else {
          _showSnack(
            result['message']?.toString() ?? l10n.failedToCompleteTrip,
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      extendBodyBehindAppBar: false,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                TripInProgressHeader(
                  title: _carpoolData['title']?.toString() ?? l10n.carpoolTrip,
                  isPickupPhase: _isPickupPhase,
                  progressCount:
                      _isPickupPhase ? _pickedUpCount : _droppedOffCount,
                  totalChildren: _children.length,
                  etaText: _etaText,
                  remainingText: _remainingText,
                  onBack: () => _onBackPressed(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TripEmergencyButton(onPressed: () => _dialPhone('112')),
                        SizedBox(height: 12.h),
                        if (_showMarkArrived) ...[
                          TripMarkArrivedButton(
                            isLoading: _isSubmitting,
                            onPressed: _isSubmitting ? null : _onMarkArrived,
                          ),
                          SizedBox(height: 16.h),
                        ],
                        TripChecklist(
                          children: _children,
                          isPickupPhase: _isPickupPhase,
                          isSubmitting: _isSubmitting,
                          onPickupTap: _onPickupTap,
                          onDropoffTap: _onDropoffTap,
                          onUndoPickup: _undoPickup,
                          onUndoDropoff: _undoDropoff,
                          onMarkAbsent: _showAbsentConfirmation,
                        ),
                        SizedBox(height: 16.h),
                        CarpoolActionButtons(carpool: _carpoolData),
                        SizedBox(height: _showMarkArrived ? 40.h : 16.h),
                        if (_showCompleteTrip) ...[
                          SizedBox(height: 16.h),
                          TripCompleteButton(
                            isLoading: _isSubmitting,
                            onPressed:
                                _isSubmitting ? null : _showCompleteTripDialog,
                          ),
                          SizedBox(height: 24.h),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    ),
    );
  }
}
