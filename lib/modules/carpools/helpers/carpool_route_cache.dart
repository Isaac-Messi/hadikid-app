import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/directions_service.dart';

/// Caches pickup-to-destination routes per carpool so View on Map
/// only hits Directions API once until pickup/dropoff coordinates change.
abstract final class CarpoolRouteCache {
  static final Map<String, DirectionsRoute> _memory = {};
  static const _prefsPrefix = 'carpool_route_cache_';

  static String cacheKey({
    required String carpoolId,
    required LatLng pickup,
    required LatLng dropoff,
  }) {
    String coord(double value) => value.toStringAsFixed(5);
    return '${carpoolId}_'
        '${coord(pickup.latitude)}_${coord(pickup.longitude)}_'
        '${coord(dropoff.latitude)}_${coord(dropoff.longitude)}';
  }

  static Future<DirectionsRoute?> getOrFetch({
    required String carpoolId,
    required LatLng pickup,
    required LatLng dropoff,
  }) async {
    if (carpoolId.isEmpty) return null;

    final key = cacheKey(
      carpoolId: carpoolId,
      pickup: pickup,
      dropoff: dropoff,
    );

    final cached = _memory[key] ?? await _readFromDisk(key);
    if (cached != null) {
      _memory[key] = cached;
      return cached;
    }

    final route = await DirectionsService.getRoute(pickup, dropoff);
    if (route == null) return null;

    _memory[key] = route;
    await _writeToDisk(key, route);
    return route;
  }

  static Future<DirectionsRoute?> _readFromDisk(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefsPrefix$key');
      if (raw == null || raw.isEmpty) return null;
      return _routeFromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeToDisk(String key, DirectionsRoute route) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefsPrefix$key', jsonEncode(_routeToJson(route)));
    } catch (_) {}
  }

  static Map<String, dynamic> _routeToJson(DirectionsRoute route) {
    return {
      'durationSeconds': route.durationSeconds,
      'distanceMeters': route.distanceMeters,
      'points': route.points
          .map((p) => {'lat': p.latitude, 'lng': p.longitude})
          .toList(),
    };
  }

  static DirectionsRoute? _routeFromJson(Map<String, dynamic> json) {
    final durationSeconds = json['durationSeconds'];
    final distanceMeters = json['distanceMeters'];
    final rawPoints = json['points'] as List<dynamic>? ?? [];

    if (durationSeconds is! num || distanceMeters is! num) return null;

    final points = <LatLng>[];
    for (final item in rawPoints) {
      if (item is! Map) continue;
      final lat = item['lat'];
      final lng = item['lng'];
      if (lat is! num || lng is! num) continue;
      points.add(LatLng(lat.toDouble(), lng.toDouble()));
    }

    if (points.length < 2) return null;

    return DirectionsRoute(
      points: points,
      durationSeconds: durationSeconds.round(),
      distanceMeters: distanceMeters.round(),
    );
  }
}
