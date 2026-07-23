import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../services/directions_service.dart';

abstract final class DirectionsRouteCache {

  static const _coordPrecision = 3;

  static const _maxEntries = 48;

  /// Callers: only request a refresh after the vehicle moved this far.
  static const minMovementMeters = 250.0;

  /// Hard cap: no Directions network hit sooner than this (same destination).
  static const minRefetchInterval = Duration(seconds: 40);

  static final Map<String, DirectionsRoute> _memory = {};
  static final Map<String, Future<DirectionsRoute?>> _inFlight = {};
  static final Map<String, DateTime> _lastNetworkByDest = {};

  static String _coord(double value) => value.toStringAsFixed(_coordPrecision);

  static String _destKey(LatLng to) =>
      '${_coord(to.latitude)}_${_coord(to.longitude)}';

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

  /// Cached leg to [to] whose start is closest to [from], if within reuse radius.
  static DirectionsRoute? peekNearbyLeg(LatLng from, LatLng to) {
    final exact = _memory[legKey(from, to)];
    if (exact != null) return exact;

    DirectionsRoute? best;
    var bestMeters = double.infinity;
    final wantDest = _destKey(to);

    for (final entry in _memory.entries) {
      final key = entry.key;
      if (!key.startsWith('leg_')) continue;
      final parts = key.split('_');
      // leg_fromLat_fromLng_toLat_toLng
      if (parts.length < 5) continue;
      final fromLat = double.tryParse(parts[1]);
      final fromLng = double.tryParse(parts[2]);
      final destPart = '${parts[3]}_${parts[4]}';
      if (fromLat == null || fromLng == null) continue;
      if (destPart != wantDest) continue;

      final fromMeters = Geolocator.distanceBetween(
        fromLat,
        fromLng,
        from.latitude,
        from.longitude,
      );
      if (fromMeters < bestMeters) {
        bestMeters = fromMeters;
        best = entry.value;
      }
    }

    if (best != null && bestMeters <= minMovementMeters * 1.25) {
      return best;
    }
    return null;
  }

  static bool _withinRefetchInterval(LatLng to) {
    final last = _lastNetworkByDest[_destKey(to)];
    if (last == null) return false;
    return DateTime.now().difference(last) < minRefetchInterval;
  }

  static Future<DirectionsRoute?> getOrFetchLeg(
    LatLng from,
    LatLng to, {
    bool force = false,
  }) async {
    final key = legKey(from, to);
    final reusable = peekNearbyLeg(from, to);

    // While the interval is active, never hit the network again for this dest.
    if (!force && _withinRefetchInterval(to)) {
      return reusable;
    }

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = DirectionsService.getRoute(from, to).then((route) {
      _inFlight.remove(key);
      if (route != null && !route.isStraightLineFallback) {
        _memory[key] = route;
        _lastNetworkByDest[_destKey(to)] = DateTime.now();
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
