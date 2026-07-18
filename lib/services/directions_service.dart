import 'package:flutter/foundation.dart';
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
  static String? _lastApiFailureSummary;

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
      final originStr = '${origin.latitude},${origin.longitude}';
      final destStr = '${destination.latitude},${destination.longitude}';

      final call = await GoogleMapService.getDirections(
        origin: originStr,
        destination: destStr,
        mode: 'driving',
      );

      final data = call.data;
      if (data == null) {
        _lastApiFailureSummary =
            'Backend directions failed — success=${call.success}, '
            'statusCode=${call.statusCode}, message=${call.message}. '
            'URL: ${call.requestUrl}';
        _logAllApisFailed();
        return null;
      }

      final encoded = data.polyline?.trim() ?? '';
      final points = encoded.isEmpty ? <LatLng>[] : _decodePolyline(encoded);
      final distanceMeters = data.distanceMeters ?? 0;
      final durationSeconds = data.durationSeconds ?? 0;

      final missing = <String>[];
      if (encoded.isEmpty) missing.add('polyline');
      if (points.length < 2) {
        missing.add('decodedPoints(<2, got ${points.length})');
      }
      if (distanceMeters <= 0) missing.add('distanceMeters');
      if (durationSeconds <= 0) missing.add('durationSeconds');

      final route = DirectionsRoute(
        points: points,
        durationSeconds: durationSeconds,
        distanceMeters: distanceMeters,
      );

      final valid = _validRoute(route);
      if (valid == null) {
        _lastApiFailureSummary =
            'Backend directions response incomplete — missing/invalid: '
            '${missing.join(', ')}. URL: ${call.requestUrl}';
        if (kDebugMode) {
          debugPrint(
            '[DirectionsService] Incomplete directions data for backend:',
          );
          debugPrint('  missing: ${missing.join(', ')}');
          debugPrint('  polyline empty: ${encoded.isEmpty}');
          debugPrint('  decoded points: ${points.length}');
          debugPrint('  distanceMeters: $distanceMeters');
          debugPrint('  durationSeconds: $durationSeconds');
        }
        _logAllApisFailed();
        return null;
      }

      return valid;
    } catch (error) {
      _lastApiFailureSummary = error.toString();
      _logAllApisFailed();
      return null;
    }
  }

  /// Returns a real driving route when available, otherwise a straight-line estimate.
  static Future<DirectionsRoute> getRouteOrFallback(
    LatLng origin,
    LatLng destination,
  ) async {
    final route = await getRoute(origin, destination);
    if (route != null) {
      _logRouteSuccess(route);
      return route;
    }

    final fallback = buildStraightLineFallback(origin, destination);
    _logUsingStraightLineFallback(fallback);
    return fallback;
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

  static void _logAllApisFailed() {
    if (!kDebugMode) return;
    debugPrint(
      '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━',
    );
    debugPrint(
      '[DirectionsService] NO ROAD ROUTE — backend directions failed',
    );
    if (_lastApiFailureSummary != null) {
      debugPrint('Last error: $_lastApiFailureSummary');
    }
    debugPrint(
      'Map will use ESTIMATED straight dashed line until backend returns a route.',
    );
    debugPrint(
      'Share the BACKEND DEBUG block above with the backend developer.',
    );
    debugPrint(
      '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━',
    );
  }

  static void _logRouteSuccess(DirectionsRoute route) {
    if (!kDebugMode) return;
    debugPrint(
      '[DirectionsService] ROAD ROUTE OK — ${route.points.length} points, '
      '${route.distanceKm.toStringAsFixed(1)} km, ${route.durationMinutes} min',
    );
  }

  static void _logUsingStraightLineFallback(DirectionsRoute fallback) {
    if (!kDebugMode) return;
    debugPrint(
      '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━',
    );
    debugPrint(
      '[DirectionsService] USING ESTIMATED STRAIGHT LINE (not road polyline)',
    );
    debugPrint(
      'Distance: ${fallback.distanceKm.toStringAsFixed(1)} km | '
      'ETA: ${fallback.durationMinutes} min',
    );
    if (_lastApiFailureSummary != null) {
      debugPrint('Because: $_lastApiFailureSummary');
    }
    debugPrint(
      '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━',
    );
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
