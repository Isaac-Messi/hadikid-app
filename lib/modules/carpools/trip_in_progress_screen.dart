import 'dart:async';

import 'package:carpooling/core/app_settings.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/core/system_emergency_contacts.dart';
import 'package:carpooling/modules/carpools/widgets/carpool_action_buttons.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/carpool_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/custom_delete_dialog.dart';
import 'helpers/trip_resume_storage.dart';
import 'my_carpools_screen.dart';

class TripInProgressScreen extends StatefulWidget {
  final Map<String, dynamic> carpool;

  const TripInProgressScreen({super.key, required this.carpool});

  @override
  State<TripInProgressScreen> createState() => _TripInProgressScreenState();
}

class _TripInProgressScreenState extends State<TripInProgressScreen> {
  static const _avgSpeedKmh = 30.0;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _isPickupPhase = true;
  bool _arrivedManually = false;
  late List<Map<String, dynamic>> _children;
  late Map<String, dynamic> _carpoolData;

  Timer? _driverLocationTimer;
  double? _driverLat;
  double? _driverLng;

  String get _roundId => _carpoolData['roundId']?.toString() ?? '';

  String? get _carpoolId =>
      _carpoolData['carpoolId']?.toString() ??
      _carpoolData['id']?.toString();

  Future<void> _persistTripResume() async {
    final carpoolId = _carpoolId;
    if (carpoolId == null || carpoolId.isEmpty) return;

    await TripResumeStorage.save(
      carpoolId: carpoolId,
      target: 'inProgress',
      payload: _carpoolData,
    );
  }

  Map<String, double>? get _pickupCoords => _readCoords(_carpoolData['pickup']);

  Map<String, double>? get _dropoffCoords =>
      _readCoords(_carpoolData['dropoff']);

  Map<String, double>? get _driverCoords {
    if (_driverLat == null || _driverLng == null) return null;
    return {'lat': _driverLat!, 'lng': _driverLng!};
  }

  double? get _pickupToDestinationKm {
    final pickup = _pickupCoords;
    final dropoff = _dropoffCoords;
    if (pickup == null || dropoff == null) return null;
    return _distanceKmBetweenCoords(pickup, dropoff);
  }

  /// Live remaining: driver current location → destination.
  double? get _driverToDestinationKm {
    final driver = _driverCoords;
    final dropoff = _dropoffCoords;
    if (driver == null || dropoff == null) {
      return _pickupToDestinationKm;
    }
    return _distanceKmBetweenCoords(driver, dropoff);
  }

  int? get _driverToDestinationEtaMinutes {
    final km = _driverToDestinationKm;
    if (km == null) return null;
    if (km <= 0) return 0;
    return (km / _avgSpeedKmh * 60).ceil();
  }

  String get _etaText => _formatTravelTime(_driverToDestinationEtaMinutes);

  String get _remainingText => _formatDistance(_driverToDestinationKm);

  @override
  void initState() {
    super.initState();
    _carpoolData = Map<String, dynamic>.from(widget.carpool);
    _children = _initChildren();
    _syncPhaseFromChildren();
    _loadTripData();
    _startDriverLocationTracking();
  }

  @override
  void dispose() {
    _driverLocationTimer?.cancel();
    super.dispose();
  }

  List<Map<String, dynamic>> _initChildren() {
    final passed = widget.carpool['tripChildren'];
    if (passed is! List || passed.isEmpty) return [];

    return passed.whereType<Map>().map((item) {
      final child = Map<String, dynamic>.from(item);
      final pickedUp = child['pickedUp'] == true;
      final droppedOff = child['droppedOff'] == true;

      return {
        'childId': child['childId']?.toString() ?? '',
        'name': child['name']?.toString() ?? 'Child',
        'status': child['status']?.toString() ??
            (pickedUp ? 'On board' : 'Waiting for pickup'),
        'pickedUp': pickedUp,
        'droppedOff': droppedOff,
        'absent': child['absent'] == true || child['unattended'] == true,
        if (child['unattended'] == true) 'unattended': true,
      };
    }).toList();
  }

  Future<void> _loadTripData() async {
    final carpoolId = _carpoolId;
    if (carpoolId == null || carpoolId.isEmpty) {
      setState(() => _isLoading = false);
      return;
    }

    final result = await CarpoolService.getCarpoolDetails(carpoolId);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final members = data['members'] as List<dynamic>? ?? [];
      final pickupChecklist = _extractChecklist(data, isPickup: true);
      final dropoffChecklist = _extractChecklist(data, isPickup: false);
      final apiChildren = _buildChildrenFromApi(
        members,
        pickupChecklist: pickupChecklist,
        dropoffChecklist: dropoffChecklist,
      );

      setState(() {
        _carpoolData = {
          ..._carpoolData,
          'pickup': data['pickup'] ?? _carpoolData['pickup'],
          'dropoff': data['dropoff'] ?? _carpoolData['dropoff'],
        };
        if (apiChildren.isNotEmpty) {
          _children = apiChildren;
        }
        _syncPhaseFromChildren();
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = false);
  }

  List<Map<String, dynamic>> _extractChecklist(
    Map<String, dynamic> raw, {
    required bool isPickup,
  }) {
    final activeRound = raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;

    final checklist = isPickup
        ? (activeRound?['pickupChecklist'] as List<dynamic>? ??
            activeRound?['pickup_checklist'] as List<dynamic>? ??
            raw['pickupChecklist'] as List<dynamic>?)
        : (activeRound?['dropoffChecklist'] as List<dynamic>? ??
            activeRound?['dropoff_checklist'] as List<dynamic>? ??
            raw['dropoffChecklist'] as List<dynamic>?);

    return (checklist ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> _buildChildrenFromApi(
    List<dynamic> members, {
    required List<Map<String, dynamic>> pickupChecklist,
    required List<Map<String, dynamic>> dropoffChecklist,
  }) {
    final pickupByChildId = <String, String>{};
    final dropoffByChildId = <String, String>{};

    for (final item in pickupChecklist) {
      final childId = item['childId']?.toString() ?? '';
      if (childId.isEmpty) continue;
      pickupByChildId[childId] =
          item['status']?.toString().toUpperCase() ?? 'PENDING';
    }

    for (final item in dropoffChecklist) {
      final childId = item['childId']?.toString() ?? '';
      if (childId.isEmpty) continue;
      dropoffByChildId[childId] =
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
        final pickupStatus = pickupByChildId[childId] ?? 'PENDING';
        final dropoffStatus = dropoffByChildId[childId] ?? 'PENDING';
        final isAbsent = pickupStatus == 'ABSENT';
        final pickedUp = pickupStatus == 'PRESENT';
        final droppedOff = dropoffStatus == 'PRESENT';

        children.add({
          'childId': childId,
          'name': name,
          'status': pickedUp ? 'On board' : 'Waiting for pickup',
          'pickedUp': pickedUp,
          'droppedOff': droppedOff,
          'absent': isAbsent,
          if (isAbsent) 'unattended': true,
        });
      }
    }

    return children;
  }

  void _syncPhaseFromChildren() {
    if (_children.isEmpty) {
      _isPickupPhase = true;
      return;
    }

    final allPickedUp = _children.every(
      (c) => c['pickedUp'] == true || c['absent'] == true,
    );
    _isPickupPhase = !allPickedUp;
  }

  int get _pickedUpCount =>
      _children.where((c) => c['pickedUp'] == true).length;

  int get _droppedOffCount =>
      _children.where((c) => c['droppedOff'] == true).length;

  bool get _allDroppedOff {
    if (_children.isEmpty) return false;
    return _children.every(
      (c) => c['droppedOff'] == true || c['absent'] == true,
    );
  }

  bool get _showMarkArrived =>
      !_isPickupPhase && !_allDroppedOff && !_arrivedManually;

  bool get _showCompleteTrip => !_isPickupPhase && _allDroppedOff;

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _dialPhone(String phone) async {
    final l10n = context.l10n;
    final cleaned = phone.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.isEmpty) {
      _showSnack(l10n.couldNotOpenPhoneDialer);
      return;
    }

    final uri = Uri(scheme: 'tel', path: cleaned);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
      return;
    }

    if (!mounted) return;
    _showSnack(l10n.couldNotOpenPhoneDialer);
  }

  void _onEmergencyTap() {
    _showEmergencyContactsSheet();
  }

  void _showEmergencyContactsSheet() {
    final l10n = context.l10n;
    final contacts = SystemEmergencyContacts.numbers;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          minChildSize: 0.35,
          maxChildSize: 0.85,
          builder: (_, scrollController) {
            return SafeArea(
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 16.h),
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
                  Text(l10n.emergency, style: AppTextStyles.heading),
                  SizedBox(height: 4.h),
                  Text(
                    l10n.selectContactToCall,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF6A7282),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  ...List.generate(contacts.length, (index) {
                    final contact = contacts[index];
                    final label = contact.id.label(l10n);

                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: index < contacts.length - 1 ? 8.h : 0,
                      ),
                      child: Material(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(14.r),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14.r),
                          onTap: () async {
                            Navigator.pop(sheetContext);
                            await _dialPhone(contact.phone);
                          },
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.w,
                              vertical: 14.h,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40.w,
                                  height: 40.w,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFEE2E2),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: SvgPicture.asset(
                                    'assets/icons/phone_outlined.svg',
                                    width: 20.sp,
                                    height: 20.sp,
                                    colorFilter: const ColorFilter.mode(
                                      Color(0xFFDC2626),
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label,
                                        style: AppTextStyles.name.copyWith(
                                          color: const Color(0xFF101828),
                                        ),
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(
                                        contact.phone,
                                        style: AppTextStyles.medium.copyWith(
                                          color: const Color(0xFFDC2626),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  size: 20.sp,
                                  color: const Color(0xFF99A1AF),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Map<String, double>? _readCoords(dynamic location) {
    if (location is! Map) return null;
    final lat = (location['latitude'] as num?)?.toDouble();
    final lng = (location['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    return {'lat': lat, 'lng': lng};
  }

  double? _distanceKmBetweenCoords(
    Map<String, double> from,
    Map<String, double> to,
  ) {
    final meters = Geolocator.distanceBetween(
      from['lat']!,
      from['lng']!,
      to['lat']!,
      to['lng']!,
    );
    return meters / 1000;
  }

  String _formatDistance(double? km) {
    if (km == null) return '--';
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(km >= 10 ? 0 : 1)} km';
  }

  String _formatTravelTime(int? minutes) {
    if (minutes == null) return '--';
    if (minutes <= 0) return '0 min';
    if (minutes < 60) return '$minutes min';

    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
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
      _showSnack(result['message']?.toString() ?? context.l10n.failedToUpdatePickup);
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
      _showSnack(result['message']?.toString() ?? context.l10n.failedToUpdateDropoff);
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

  void _showAbsentConfirmation(BuildContext context, int index) {
    CustomDeleteDialog.show(
      context: context,
      title: context.l10n.confirmation,
      message: context.l10n.markChildAbsentConfirmFull,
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
      _showSnack(result['message']?.toString() ?? context.l10n.failedToMarkArrived);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      extendBodyBehindAppBar: true,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildTripHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildEmergencyButton(),
                        SizedBox(height: 12.h),
                        if (_showMarkArrived) ...[
                          _buildMarkArrivedButton(),
                          SizedBox(height: 16.h),
                        ],
                        _buildChecklist(context),
                        SizedBox(height: 16.h),
                        CarpoolActionButtons(carpool: _carpoolData),
                        SizedBox(height: _showMarkArrived ? 40.h : 16.h),
                        if (_showCompleteTrip) ...[
                          SizedBox(height: 16.h),
                          _buildCompleteButton(context),
                          SizedBox(height: 24.h),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildTripHeader() {
    return Container(
      padding: EdgeInsets.only(top: 60.h, bottom: 24.h),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF66B2A3), Color(0xFF2A8D79)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () async {
                    await _persistTripResume();
                    if (!context.mounted) return;
                    Navigator.pop(context, 'inProgress');
                  },
                  child: Container(
                    padding: EdgeInsets.all(10.w),
                    decoration: const BoxDecoration(
                      color: Color(0x33FFFFFF),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_back,
                      size: 20.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
                SizedBox(width: 16.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8.w,
                            height: 8.w,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Text(
                            context.l10n.tripInProgress,
                            style: AppTextStyles.action.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        _carpoolData['title']?.toString() ?? context.l10n.carpoolTrip,
                        style: AppTextStyles.heading.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 24.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Row(
              children: [
                Expanded(
                  child: _statItem(
                    '${_isPickupPhase ? _pickedUpCount : _droppedOffCount}/${_children.length}',
                    _isPickupPhase ? context.l10n.pickedUp : context.l10n.droppedOff,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(child: _statItem(_etaText, context.l10n.eta)),
                SizedBox(width: 12.w),
                Expanded(child: _statItem(_remainingText, context.l10n.remaining)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(String value, String label) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0x33FFFFFF),
        borderRadius: BorderRadius.circular(14.23.r),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.heading.copyWith(color: Colors.white),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: AppTextStyles.time.copyWith(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildEmergencyButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.red,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.r),
          ),
          padding: EdgeInsets.symmetric(vertical: 12.h),
        ),
        icon: SvgPicture.asset(
          'assets/icons/shield_outlined.svg',
          width: 20.sp,
          height: 20.sp,
          colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
        ),
        label: Text(context.l10n.emergency, style: AppTextStyles.cs),
        onPressed: _onEmergencyTap,
      ),
    );
  }

  Widget _buildMarkArrivedButton() {
    return PrimaryButton(
      text: context.l10n.markAsArrived,
      isLoading: _isSubmitting,
      icon: SvgPicture.asset(
        'assets/icons/flag.svg',
        width: 20.sp,
        height: 20.sp,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
      onPressed: _isSubmitting ? null : _onMarkArrived,
    );
  }

  Widget _buildChecklist(BuildContext context) {
    if (_children.isEmpty) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(24.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: AppColors.cardShadow,
        ),
        child: Text(
          context.l10n.noChildrenInTrip,
          style: AppTextStyles.school.copyWith(color: const Color(0xFF6A7282)),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(24.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_isPickupPhase)
                Container(
                  width: 22.w,
                  height: 22.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.transparent,
                    border: Border.all(color: AppColors.primary, width: 1.69.w),
                  ),
                )
              else
                SvgPicture.asset(
                  'assets/icons/flag.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF9810FA),
                    BlendMode.srcIn,
                  ),
                ),
              SizedBox(width: 8.w),
              Text(
                _isPickupPhase ? context.l10n.pickupChecklist : context.l10n.dropoffChecklist,
                style: AppTextStyles.name,
              ),
            ],
          ),
          SizedBox(height: 16.h),
          ..._children.asMap().entries.map((entry) {
            final i = entry.key;
            final child = entry.value;
            final isAbsent = child['absent'] == true;
            final isDone = _isPickupPhase
                ? child['pickedUp'] == true
                : child['droppedOff'] == true;

            return GestureDetector(
              onTap: _isSubmitting || isAbsent
                  ? null
                  : () => _isPickupPhase
                      ? _onPickupTap(i)
                      : _onDropoffTap(i),
              child: Container(
                margin: EdgeInsets.only(bottom: 12.h),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                decoration: BoxDecoration(
                  color: isDone
                      ? const Color(0xFFFAF5FF)
                      : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14.23.r),
                  border: Border.all(
                    color: isDone
                        ? const Color(0xFFDAB2FF)
                        : const Color(0xFFE5E7EB),
                    width: 1.w,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 25.w,
                      height: 25.w,
                      decoration: BoxDecoration(
                        color: isDone
                            ? const Color(0xFF9810FA)
                            : const Color(0xFF141414),
                        borderRadius: BorderRadius.circular(7.r),
                      ),
                      child: isDone
                          ? Icon(Icons.check, color: Colors.white, size: 18.sp)
                          : null,
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child['name']?.toString() ?? context.l10n.child,
                            style: AppTextStyles.cs.copyWith(
                              color: const Color(0xFF101828),
                            ),
                          ),
                          SizedBox(height: 2.h),
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: isAbsent
                                      ? context.l10n.absent
                                      : isDone
                                          ? (_isPickupPhase
                                              ? context.l10n.onBoardCapitalized
                                              : context.l10n.droppedOff)
                                          : (_isPickupPhase
                                              ? context.l10n.waitingForPickup
                                              : context.l10n.onBoardCapitalized),
                                  style: AppTextStyles.status.copyWith(
                                    color: const Color(0xFF4A5565),
                                  ),
                                ),
                                if (_isPickupPhase &&
                                    !isDone &&
                                    child['unattended'] == true) ...[
                                  const TextSpan(text: ' '),
                                  TextSpan(
                                    text: context.l10n.unattended,
                                    style: AppTextStyles.cs.copyWith(
                                      color: const Color(0xFFFF0000),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!isAbsent)
                      GestureDetector(
                        onTap: _isSubmitting
                            ? null
                            : () {
                                if (isDone) {
                                  if (_isPickupPhase) {
                                    _undoPickup(i);
                                  } else {
                                    _undoDropoff(i);
                                  }
                                } else {
                                  _showAbsentConfirmation(context, i);
                                }
                              },
                        child: isDone
                            ? SvgPicture.asset(
                                'assets/icons/check1.svg',
                                width: 24.sp,
                                height: 24.sp,
                                colorFilter: const ColorFilter.mode(
                                  Color(0xFF9810FA),
                                  BlendMode.srcIn,
                                ),
                              )
                            : Container(
                                width: 24.w,
                                height: 24.w,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFF0000),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.close,
                                  color: Colors.white,
                                  size: 14.sp,
                                ),
                              ),
                      ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCompleteButton(BuildContext context) {
    return PrimaryButton(
      text: context.l10n.completeTrip,
      isLoading: _isSubmitting,
      icon: SvgPicture.asset(
        'assets/icons/complete.svg',
        width: 24.sp,
        height: 24.sp,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
      onPressed: _isSubmitting ? null : () => _showCompleteTripDialog(context),
    );
  }

  void _showCompleteTripDialog(BuildContext context) {
    CustomDeleteDialog.show(
      context: context,
      title: context.l10n.completeThisTripTitle,
      message: context.l10n.completeThisTripMessageFull,
      confirmText: context.l10n.completeTrip,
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
          _showSnack(context.l10n.roundNotFound);
          return;
        }

        setState(() => _isSubmitting = true);
        final result = await CarpoolService.completeRound(_roundId);
        if (!context.mounted) return;
        setState(() => _isSubmitting = false);

        if (result['success'] == true) {
          await TripResumeStorage.clear();
          if (!context.mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const MyCarpoolsScreen()),
            (route) => false,
          );
        } else {
          _showSnack(result['message']?.toString() ?? context.l10n.failedToCompleteTrip);
        }
      },
    );
  }
}
