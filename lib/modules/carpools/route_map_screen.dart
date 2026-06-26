import 'dart:async';
import 'package:carpooling/core/app_settings.dart';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/core/app_storage.dart';
import 'package:carpooling/modules/carpools/helpers/trip_location_helper.dart';
import 'package:carpooling/modules/carpools/widgets/carpool_action_buttons.dart';
import 'package:carpooling/modules/carpools/widgets/user_avatar.dart';
import 'package:carpooling/services/carpool_service.dart';
import 'package:carpooling/services/directions_service.dart';
import 'package:carpooling/services/vehicle_location_socket_service.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'helpers/map_marker_helper.dart';

class RouteMapScreen extends StatefulWidget {
  final Map<String, dynamic>? carpool;

  const RouteMapScreen({super.key, this.carpool});

  @override
  State<RouteMapScreen> createState() => _RouteMapScreenState();
}

class _RouteMapScreenState extends State<RouteMapScreen> {
  static const _defaultPosition = LatLng(23.8103, 90.4125);
  static const _avgSpeedKmh = 30.0;
  static const _pickupReachedMeters = 150.0;

  GoogleMapController? _mapController;
  LatLng? _vehiclePosition;
  Map<String, dynamic> _carpoolData = {};
  bool _mapReady = false;

  Timer? _driverLocationTimer;
  Timer? _polylineRefreshTimer;

  final VehicleLocationSocketService _socketService =
      VehicleLocationSocketService();
  BitmapDescriptor? _vehicleMarkerIcon;

  Set<Polyline> _polylines = {};
  List<LatLng> _pickupToDropoffPoints = [];
  bool _isLoadingRoutes = false;

  String get _carpoolId =>
      _carpoolData['carpoolId']?.toString() ??
      _carpoolData['id']?.toString() ??
      '';

  LatLng? get _pickupLatLng => TripLocationHelper.readLatLng(_carpoolData['pickup']);
  LatLng? get _dropoffLatLng =>
      TripLocationHelper.readLatLng(_carpoolData['dropoff']);

  LatLng get _initialCameraTarget =>
      _pickupLatLng ?? _dropoffLatLng ?? _defaultPosition;

  bool get _hasReachedPickup {
    if (_vehiclePosition == null || _pickupLatLng == null) return false;

    final meters = Geolocator.distanceBetween(
      _vehiclePosition!.latitude,
      _vehiclePosition!.longitude,
      _pickupLatLng!.latitude,
      _pickupLatLng!.longitude,
    );

    return meters <= _pickupReachedMeters;
  }

  double? get _pickupToDestinationKm =>
      _distanceKmBetween(_pickupLatLng, _dropoffLatLng);

  int? get _pickupToDestinationEtaMinutes {
    final km = _pickupToDestinationKm;
    if (km == null) return null;
    if (km <= 0) return 0;
    return (km / _avgSpeedKmh * 60).ceil();
  }

  double? get _driverToPickupKm {
    if (_vehiclePosition == null || _pickupLatLng == null) return null;
    return _distanceKmBetween(_vehiclePosition, _pickupLatLng);
  }

  int? get _driverToPickupEtaMinutes {
    final km = _driverToPickupKm;
    if (km == null) return null;
    if (km <= 0) return 0;
    return (km / _avgSpeedKmh * 60).ceil();
  }

  int? get _driverTotalEtaMinutes {
    final pickupLeg = _driverToPickupEtaMinutes;
    final destinationLeg = _pickupToDestinationEtaMinutes;
    if (pickupLeg == null || destinationLeg == null) return null;
    return pickupLeg + destinationLeg;
  }

  @override
  void initState() {
    super.initState();
    _carpoolData = widget.carpool != null
        ? Map<String, dynamic>.from(widget.carpool!)
        : {};

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _initializeMapData();
    });
  }

  Future<void> _initializeMapData() async {
    await _ensureCarpoolData();
    if (!mounted) return;

    unawaited(_loadVehicleMarkerIcon());
    unawaited(_loadPickupToDropoffRoute());
    unawaited(_initTracking());
  }

  Future<void> _ensureCarpoolData() async {
    final hasCoords = _pickupLatLng != null && _dropoffLatLng != null;
    if (hasCoords) return;

    final carpoolId = _carpoolId;
    if (carpoolId.isEmpty) return;

    final result = await CarpoolService.getCarpoolDetails(carpoolId);
    if (!mounted || result['success'] != true) return;

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final driverMember = _findDriverMember(data['members'] as List<dynamic>? ?? []);

    setState(() {
      _carpoolData = {
        ..._carpoolData,
        ...data,
        'carpoolId': carpoolId,
        'id': data['id']?.toString() ?? carpoolId,
        'pickup': data['pickup'] ?? _carpoolData['pickup'],
        'dropoff': data['dropoff'] ?? _carpoolData['dropoff'],
        'title': data['title']?.toString() ?? _carpoolData['title'],
        if (driverMember != null) ...{
          'driver': driverMember['name'] ?? _carpoolData['driver'],
          'driver_avatar':
              driverMember['avatar'] ?? _carpoolData['driver_avatar'],
          'driver_user_id':
              driverMember['userId'] ?? _carpoolData['driver_user_id'],
          'driver_raw_name':
              driverMember['rawName'] ?? _carpoolData['driver_raw_name'],
        },
      };
    });

    _scheduleFitCameraToRoute();
    await _loadPickupToDropoffRoute();
  }

  Map<String, dynamic>? _findDriverMember(List<dynamic> members) {
    final driverId = _carpoolData['driverId']?.toString();

    for (final member in members) {
      if (member is! Map<String, dynamic>) continue;
      final user = member['user'] as Map<String, dynamic>? ?? {};
      final userId =
          member['userId']?.toString() ?? user['id']?.toString() ?? '';
      final role = member['role']?.toString().toUpperCase() ?? '';

      if (driverId != null && driverId.isNotEmpty && userId == driverId) {
        return {
          'userId': userId,
          'name': user['name']?.toString() ?? 'Driver',
          'rawName': user['name']?.toString() ?? 'Driver',
          'avatar': _extractAvatarUrl(user),
        };
      }

      if (role == 'DRIVER') {
        return {
          'userId': userId,
          'name': user['name']?.toString() ?? 'Driver',
          'rawName': user['name']?.toString() ?? 'Driver',
          'avatar': _extractAvatarUrl(user),
        };
      }
    }

    return null;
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

  Future<void> _loadVehicleMarkerIcon() async {
    try {
      final icon = await MapMarkerHelper.vehicleMarkerFromCarSvg();
      if (!mounted) return;
      setState(() => _vehicleMarkerIcon = icon);
    } catch (_) {}
  }

  @override
  void dispose() {
    _driverLocationTimer?.cancel();
    _polylineRefreshTimer?.cancel();
    _socketService.disconnect();
    super.dispose();
  }

  Future<void> _initTracking() async {
    if (!AppSettings.instance.childPickupDropoff) return;
    if (_carpoolId.isEmpty) return;

    await _socketService.connectAndListen(
      carpoolId: _carpoolId,
      onLocationUpdated: (data) {
        final coords = TripLocationHelper.readCoords(data);
        if (coords == null) return;

        final next = LatLng(coords['lat']!, coords['lng']!);
        if (!mounted) return;

        setState(() => _vehiclePosition = next);
        _schedulePolylineRefresh();
      },
    );

    await _startDriverLocationUpdatesIfNeeded();
  }

  Future<void> _startDriverLocationUpdatesIfNeeded() async {
    final myUserId = await AppStorage.getUserId();
    final driverUserId = _carpoolData['driver_user_id']?.toString();

    if (driverUserId != null &&
        driverUserId.isNotEmpty &&
        myUserId != null &&
        driverUserId != myUserId) {
      return;
    }

    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    _driverLocationTimer?.cancel();
    _driverLocationTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _sendCurrentLocation(),
    );

    await _sendCurrentLocation();
  }

  Future<void> _sendCurrentLocation() async {
    if (_carpoolId.isEmpty) return;

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: AppSettings.instance.locationSettings,
      );
      final latLng = LatLng(pos.latitude, pos.longitude);

      if (mounted) {
        setState(() => _vehiclePosition = latLng);
      }

      await CarpoolService.updateVehicleLocation(
        carpoolId: _carpoolId,
        latitude: pos.latitude,
        longitude: pos.longitude,
      );

      _schedulePolylineRefresh();
    } catch (_) {}
  }

  void _schedulePolylineRefresh() {
    _polylineRefreshTimer?.cancel();
    _polylineRefreshTimer = Timer(
      const Duration(seconds: 3),
      _refreshPolylines,
    );
  }

  Future<void> _loadPickupToDropoffRoute() async {
    final pickup = _pickupLatLng;
    final dropoff = _dropoffLatLng;
    if (pickup == null || dropoff == null) return;

    final points = await DirectionsService.getRoutePoints(pickup, dropoff);

    if (!mounted) return;

    setState(() => _pickupToDropoffPoints = points);
    await _refreshPolylines();
    _scheduleFitCameraToRoute();
  }

  void _scheduleFitCameraToRoute() {
    if (!_mapReady) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fitCameraToRoute();
    });
  }

  void _addPolylineIfValid({
    required Set<Polyline> polylines,
    required String id,
    required List<LatLng> points,
    required Color color,
  }) {
    if (points.length < 2) return;

    polylines.add(
      Polyline(
        polylineId: PolylineId(id),
        points: points,
        color: color,
        width: 5,
        geodesic: false,
      ),
    );
  }

  Future<void> _refreshPolylines() async {
    if (_isLoadingRoutes) return;
    _isLoadingRoutes = true;

    try {
      final polylines = <Polyline>{};

      _addPolylineIfValid(
        polylines: polylines,
        id: 'pickup_to_dropoff',
        points: _pickupToDropoffPoints,
        color: const Color(0xFF155DFC),
      );

      final vehicle = _vehiclePosition;
      final pickup = _pickupLatLng;
      final dropoff = _dropoffLatLng;

      if (vehicle != null && pickup != null && dropoff != null) {
        if (!_hasReachedPickup) {
          final driverToPickup =
              await DirectionsService.getRoutePoints(vehicle, pickup);

          _addPolylineIfValid(
            polylines: polylines,
            id: 'driver_to_pickup',
            points: driverToPickup,
            color: const Color(0xFF009966),
          );
        } else {
          final driverToDropoff =
              await DirectionsService.getRoutePoints(vehicle, dropoff);

          _addPolylineIfValid(
            polylines: polylines,
            id: 'driver_to_dropoff',
            points: driverToDropoff,
            color: const Color(0xFF3B82F6),
          );
        }
      }

      if (!mounted) return;
      setState(() => _polylines = polylines);
    } finally {
      _isLoadingRoutes = false;
    }
  }

  int? _driverUserId() {
    return int.tryParse(_carpoolData['driver_user_id']?.toString() ?? '');
  }

  double? _distanceKmBetween(LatLng? from, LatLng? to) {
    if (from == null || to == null) return null;

    final meters = Geolocator.distanceBetween(
      from.latitude,
      from.longitude,
      to.latitude,
      to.longitude,
    );
    return meters / 1000;
  }

  String _formatDistance(double? km) {
    if (km == null) return '-- km';
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(km >= 10 ? 0 : 1)} km';
  }

  String _formatTravelTime(int? minutes) {
    if (minutes == null) return '-- min';
    if (minutes <= 0) return '0 min';
    if (minutes < 60) return '$minutes min';

    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
  }

  String _arrivesInText(BuildContext context, int? minutes) {
    if (minutes == null) return context.l10n.calculatingArrival;
    if (minutes <= 0) return context.l10n.arrived;
    if (minutes == 1) return context.l10n.arrivesInOneMinute;
    return context.l10n.arrivesInMinutes(minutes);
  }

  Future<void> _fitCameraToRoute() async {
    final controller = _mapController;
    if (controller == null || !_mapReady) return;

    final points = <LatLng>[
      if (_pickupLatLng != null) _pickupLatLng!,
      if (_dropoffLatLng != null) _dropoffLatLng!,
      if (_vehiclePosition != null) _vehiclePosition!,
      ..._pickupToDropoffPoints,
    ];

    if (points.isEmpty) return;

    if (points.length == 1) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(points.first, 14),
      );
      return;
    }

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final point in points) {
      minLat = minLat < point.latitude ? minLat : point.latitude;
      maxLat = maxLat > point.latitude ? maxLat : point.latitude;
      minLng = minLng < point.longitude ? minLng : point.longitude;
      maxLng = maxLng > point.longitude ? maxLng : point.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 80),
      );
    } catch (_) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2),
          13,
        ),
      );
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
    _mapReady = true;
    _scheduleFitCameraToRoute();
  }

  EdgeInsets _mapPadding(BuildContext context) {
    return EdgeInsets.only(
      top: 120.h,
      bottom: 280.h,
      left: 16.w,
      right: 72.w,
    );
  }

  Set<Marker> _buildMarkers(BuildContext context) {
    final markers = <Marker>{};

    if (_pickupLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('pickup'),
          position: _pickupLatLng!,
          infoWindow: InfoWindow(title: context.l10n.pickup),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
        ),
      );
    }

    if (_dropoffLatLng != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: _dropoffLatLng!,
          infoWindow: InfoWindow(title: context.l10n.destination),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
        ),
      );
    }

    if (_vehiclePosition != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('vehicle'),
          position: _vehiclePosition!,
          anchor: const Offset(0.5, 0.5),
          flat: true,
          zIndexInt: 3,
          icon: _vehicleMarkerIcon ??
              BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              ),
          infoWindow: InfoWindow(title: context.l10n.vehicleMarker),
        ),
      );
    }

    return markers;
  }

  Future<void> _zoomIn() async {
    final controller = _mapController;
    if (controller == null) return;
    await controller.animateCamera(CameraUpdate.zoomIn());
  }

  Future<void> _zoomOut() async {
    final controller = _mapController;
    if (controller == null) return;
    await controller.animateCamera(CameraUpdate.zoomOut());
  }

  Future<void> _recenterMap() async {
    final controller = _mapController;
    if (controller == null) return;

    final target = _vehiclePosition ?? _pickupLatLng ?? _dropoffLatLng;
    if (target == null) return;

    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: target, zoom: 15),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FAFB),
        body: Stack(
          children: [
            Positioned.fill(
              child: GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: _initialCameraTarget,
                  zoom: 13,
                ),
                mapType: AppSettings.instance.googleMapType,
                padding: _mapPadding(context),
                onMapCreated: _onMapCreated,
                markers: _buildMarkers(context),
                polylines: _polylines,
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                compassEnabled: false,
                mapToolbarEnabled: false,
              ),
            ),
            Positioned(
              top: 50.h,
              left: 16.w,
              right: 16.w,
              child: Row(
                children: [
                  _circleButton(
                    Icons.arrow_back,
                    onTap: () => Navigator.pop(context),
                  ),
                  SizedBox(width: 16.w),
                  Text(context.l10n.liveTracking, style: AppTextStyles.tagline),
                ],
              ),
            ),
            Positioned(
              top: 120.h,
              left: 16.w,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _statChip(
                      _formatDistance(_pickupToDestinationKm),
                      context.l10n.distance,
                    ),
                    Container(
                      width: 1.w,
                      height: 32.h,
                      color: const Color(0xFFE2E8F0),
                      margin: EdgeInsets.symmetric(horizontal: 16.w),
                    ),
                    _statChip(
                      _formatTravelTime(_pickupToDestinationEtaMinutes),
                      context.l10n.travelTime,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 120.h,
              right: 16.w,
              child: Column(
                children: [
                  _mapControlButton(Icons.zoom_in, onTap: _zoomIn),
                  SizedBox(height: 12.h),
                  _mapControlButton(Icons.zoom_out, onTap: _zoomOut),
                  SizedBox(height: 12.h),
                  _mapControlButton(Icons.gps_fixed, onTap: _recenterMap),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Container(
                padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 32.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(24.r)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 24,
                      offset: const Offset(0, -8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        UserAvatar(
                          userId: _driverUserId(),
                          imageUrl:
                              _carpoolData['driver_avatar']?.toString(),
                          fallbackName:
                              _carpoolData['driver_raw_name']?.toString() ??
                                  _carpoolData['driver']?.toString(),
                          radius: 32.r,
                        ),
                        SizedBox(width: 16.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _carpoolData['title']?.toString() ??
                                    context.l10n.morningSchoolRunDefault,
                                style: AppTextStyles.name,
                              ),
                              SizedBox(height: 4.h),
                              Text(
                                context.l10n.driverLabel(
                                  _carpoolData['driver']?.toString() ??
                                      context.l10n.unknownDriver,
                                ),
                                style: AppTextStyles.school.copyWith(
                                  color: const Color(0xFF4A5565),
                                ),
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                children: [
                                  SvgPicture.asset(
                                    'assets/icons/clock.svg',
                                    width: 16.sp,
                                    height: 16.sp,
                                    colorFilter: const ColorFilter.mode(
                                      Color(0xFF009966),
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                  SizedBox(width: 6.w),
                                  Flexible(
                                    child: Text(
                                      _arrivesInText(
                                        context,
                                        _driverTotalEtaMinutes,
                                      ),
                                      style: AppTextStyles.action.copyWith(
                                        color: const Color(0xFF009966),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24.w),
                      child: CarpoolActionButtons(
                        carpool: _carpoolData,
                        mode: CarpoolActionButtonMode.routeMap,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statChip(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: AppTextStyles.heading),
        SizedBox(height: 2.h),
        Text(
          label,
          style: AppTextStyles.notice.copyWith(
            color: const Color(0xFF4A5565),
          ),
        ),
      ],
    );
  }

  Widget _circleButton(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48.w,
        height: 48.w,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: 20.sp, color: const Color(0xFF364153)),
      ),
    );
  }

  Widget _mapControlButton(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48.w,
        height: 48.w,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, size: 20.sp, color: const Color(0xFF364153)),
      ),
    );
  }
}
