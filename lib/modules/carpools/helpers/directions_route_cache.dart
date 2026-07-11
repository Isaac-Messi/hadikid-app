import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../services/directions_service.dart';

/// In-memory cache for short-lived driving legs (vehicle → pickup/destination).
/// Uses rounded coordinates so nearby positions reuse the same Directions result.
abstract final class DirectionsRouteCache {
  static const _coordPrecision = 4;
  static const _maxEntries = 48;
  static const minMovementMeters = 50.0;

  static final Map<String, DirectionsRoute> _memory = {};
  static final Map<String, Future<DirectionsRoute?>> _inFlight = {};

  static String _coord(double value) => value.toStringAsFixed(_coordPrecision);

  static String legKey(LatLng from, LatLng to) {
    return 'leg_'
        '${_coord(from.latitude)}_${_coord(from.longitude)}_'
        '${_coord(to.latitude)}_${_coord(to.longitude)}';
  }

  static bool hasMovedEnough(LatLng? previous, LatLng next) {
    if (previous == null) return true;

    final meters = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      next.latitude,
      next.longitude,
    );
    return meters >= minMovementMeters;
  }

  static Future<DirectionsRoute?> getOrFetchLeg(
    LatLng from,
    LatLng to,
  ) async {
    final key = legKey(from, to);

    final cached = _memory[key];
    if (cached != null) return cached;

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = DirectionsService.getRoute(from, to).then((route) {
      _inFlight.remove(key);
      if (route != null && !route.isStraightLineFallback) {
        _memory[key] = route;
        _trimMemory();
      }
      return route;
    });

    _inFlight[key] = future;
    return future;
  }

  static void _trimMemory() {
    while (_memory.length > _maxEntries) {
      _memory.remove(_memory.keys.first);
    }
  }
}
