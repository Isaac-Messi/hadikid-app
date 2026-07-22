import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../modules/carpools/helpers/trip_location_helper.dart';
import 'google_map_service.dart';

class DirectionsRoute {
  const DirectionsRoute({
    required this.points,
    required this.durationSeconds,
    required this.distanceMeters,
  });

  final List<LatLng> points;
  final int durationSeconds;
  final int distanceMeters;

  int get durationMinutes {
    if (durationSeconds <= 0) return 0;
    return (durationSeconds / 60).ceil();
  }

  double get distanceKm => distanceMeters / 1000;

  bool get isStraightLineFallback => points.length == 2;
}

class DirectionsService {
  static final Map<String, Future<DirectionsRoute?>> _inFlight = {};

  static String _requestKey(LatLng origin, LatLng destination) {
    String coord(double value) => value.toStringAsFixed(5);
    return '${coord(origin.latitude)}_${coord(origin.longitude)}_'
        '${coord(destination.latitude)}_${coord(destination.longitude)}';
  }

  static Future<List<LatLng>> getRoutePoints(
    LatLng origin,
    LatLng destination,
  ) async {
    final route = await getRoute(origin, destination);
    if (route == null || route.points.length < 2) return [];

    return _anchorEndpoints(route.points, origin, destination);
  }

  static List<LatLng> anchorRouteEndpoints(
    List<LatLng> points,
    LatLng origin,
    LatLng destination,
  ) =>
      _anchorEndpoints(points, origin, destination);

  static Future<DirectionsRoute?> getRoute(
    LatLng origin,
    LatLng destination,
  ) async {
    final key = _requestKey(origin, destination);
    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = _fetchRoute(origin, destination);
    _inFlight[key] = future;

    try {
      return await future;
    } finally {
      _inFlight.remove(key);
    }
  }

  static Future<DirectionsRoute?> _fetchRoute(
    LatLng origin,
    LatLng destination,
  ) async {
    try {
      final call = await GoogleMapService.getDirections(
        origin: '${origin.latitude},${origin.longitude}',
        destination: '${destination.latitude},${destination.longitude}',
        mode: 'driving',
      );

      final data = call.data;
      if (data == null) return null;

      final encoded = data.polyline?.trim() ?? '';
      final points = encoded.isEmpty ? <LatLng>[] : _decodePolyline(encoded);
      final distanceMeters = data.distanceMeters ?? 0;
      final durationSeconds = data.durationSeconds ?? 0;

      return _validRoute(
        DirectionsRoute(
          points: points,
          durationSeconds: durationSeconds,
          distanceMeters: distanceMeters,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns a real driving route when available, otherwise a straight-line estimate.
  static Future<DirectionsRoute> getRouteOrFallback(
    LatLng origin,
    LatLng destination,
  ) async {
    final route = await getRoute(origin, destination);
    if (route != null) return route;
    return buildStraightLineFallback(origin, destination);
  }

  /// Used when Directions API is unavailable.
  static DirectionsRoute buildStraightLineFallback(
    LatLng origin,
    LatLng destination,
  ) {
    final distanceMeters = Geolocator.distanceBetween(
      origin.latitude,
      origin.longitude,
      destination.latitude,
      destination.longitude,
    ).round();

    final distanceKm = distanceMeters / 1000;
    final etaMinutes = TripLocationHelper.etaMinutes(distanceKm) ?? 1;

    return DirectionsRoute(
      points: [origin, destination],
      durationSeconds: etaMinutes * 60,
      distanceMeters: distanceMeters > 0 ? distanceMeters : 1,
    );
  }

  static DirectionsRoute? _validRoute(DirectionsRoute? route) {
    if (route == null) return null;
    if (route.points.length < 2) return null;
    if (route.durationSeconds <= 0 || route.distanceMeters <= 0) return null;
    return route;
  }

  static List<LatLng> _anchorEndpoints(
    List<LatLng> points,
    LatLng origin,
    LatLng destination,
  ) {
    if (points.isEmpty) return points;

    final anchored = List<LatLng>.from(points);
    anchored.first = origin;
    if (anchored.length > 1) {
      anchored.last = destination;
    }
    return anchored;
  }

  static List<LatLng> _decodePolyline(String encoded) {
    final points = <LatLng>[];
    int index = 0;
    int lat = 0;
    int lng = 0;

    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int b;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      final dlat = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lat += dlat;

      shift = 0;
      result = 0;

      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);

      final dlng = (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
      lng += dlng;

      points.add(LatLng(lat / 1e5, lng / 1e5));
    }

    return points;
  }
}
