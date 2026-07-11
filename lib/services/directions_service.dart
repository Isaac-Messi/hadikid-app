import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../core/app_credentials.dart';
import '../modules/carpools/helpers/trip_location_helper.dart';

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
  static const _routesUrl =
      'https://routes.googleapis.com/directions/v2:computeRoutes';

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
    final routesApiRoute = await _getRoutesApiRoute(origin, destination);
    final validRoutesApi = _validRoute(routesApiRoute);
    if (validRoutesApi != null) return validRoutesApi;

    final legacyRoute = await _getLegacyDirectionsRoute(origin, destination);
    final validLegacy = _validRoute(legacyRoute);
    if (validLegacy != null) return validLegacy;

    return null;
  }

  /// Returns a real driving route when available, otherwise a straight-line estimate.
  static Future<DirectionsRoute> getRouteOrFallback(
    LatLng origin,
    LatLng destination,
  ) async {
    final route = await getRoute(origin, destination);
    return route ?? buildStraightLineFallback(origin, destination);
  }

  /// Used when Directions/Routes APIs are unavailable (e.g. invalid API key).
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

  static Future<DirectionsRoute?> _getRoutesApiRoute(
    LatLng origin,
    LatLng destination,
  ) async {
    final aware = await _computeRoutesApiRoute(
      origin,
      destination,
      routingPreference: 'TRAFFIC_AWARE',
    );
    if (_validRoute(aware) != null) return aware;

    return _computeRoutesApiRoute(
      origin,
      destination,
      routingPreference: 'TRAFFIC_UNAWARE',
    );
  }

  static Future<DirectionsRoute?> _computeRoutesApiRoute(
    LatLng origin,
    LatLng destination, {
    required String routingPreference,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(_routesUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppCredentials.googleMapsHttpKey,
          'X-Goog-FieldMask':
              'routes.duration,routes.distanceMeters,routes.polyline.encodedPolyline',
        },
        body: jsonEncode({
          'origin': {
            'location': {
              'latLng': {
                'latitude': origin.latitude,
                'longitude': origin.longitude,
              },
            },
          },
          'destination': {
            'location': {
              'latLng': {
                'latitude': destination.latitude,
                'longitude': destination.longitude,
              },
            },
          },
          'travelMode': 'DRIVE',
          'routingPreference': routingPreference,
          'computeAlternativeRoutes': false,
        }),
      );

      if (response.statusCode != 200) {
        _logRouteFailure('Routes API', response.statusCode, response.body);
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>? ?? [];
      if (routes.isEmpty) {
        _logRouteFailure('Routes API', response.statusCode, response.body);
        return null;
      }

      final route = routes.first as Map<String, dynamic>;
      final encoded =
          route['polyline']?['encodedPolyline']?.toString() ?? '';
      final durationSeconds = _parseDurationSeconds(route['duration']);
      final distanceMeters = _parseDistanceMeters(route['distanceMeters']);

      if (durationSeconds == null || distanceMeters == null) return null;

      final points = encoded.isEmpty ? <LatLng>[] : _decodePolyline(encoded);

      return DirectionsRoute(
        points: points,
        durationSeconds: durationSeconds,
        distanceMeters: distanceMeters,
      );
    } catch (error) {
      _logRouteFailure('Routes API', null, error.toString());
      return null;
    }
  }

  static Future<DirectionsRoute?> _getLegacyDirectionsRoute(
    LatLng origin,
    LatLng destination,
  ) async {
    final basic = await _legacyDirectionsRequest(
      origin,
      destination,
      includeTraffic: false,
    );
    if (_validRoute(basic) != null) return basic;

    return _legacyDirectionsRequest(
      origin,
      destination,
      includeTraffic: true,
    );
  }

  static Future<DirectionsRoute?> _legacyDirectionsRequest(
    LatLng origin,
    LatLng destination, {
    required bool includeTraffic,
  }) async {
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '&mode=driving'
        '${includeTraffic ? '&departure_time=now' : ''}'
        '&key=${AppCredentials.googleMapsHttpKey}',
      );

      final response = await http.get(uri);
      if (response.statusCode != 200) {
        _logRouteFailure('Directions API', response.statusCode, response.body);
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final status = data['status']?.toString() ?? '';
      if (status != 'OK') {
        _logRouteFailure('Directions API', response.statusCode, response.body);
        return null;
      }

      final routes = data['routes'] as List<dynamic>? ?? [];
      if (routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final legs = route['legs'] as List<dynamic>? ?? [];

      var durationSeconds = 0;
      var distanceMeters = 0;
      for (final leg in legs) {
        if (leg is! Map<String, dynamic>) continue;
        final duration = leg['duration_in_traffic'] ?? leg['duration'];
        durationSeconds += _parseDurationSeconds(duration) ?? 0;
        distanceMeters += _parseDistanceMeters(leg['distance']?['value']) ?? 0;
      }

      if (durationSeconds <= 0 || distanceMeters <= 0) return null;

      final encoded = route['overview_polyline']?['points']?.toString() ?? '';
      final points = encoded.isEmpty ? <LatLng>[] : _decodePolyline(encoded);

      return DirectionsRoute(
        points: points,
        durationSeconds: durationSeconds,
        distanceMeters: distanceMeters,
      );
    } catch (error) {
      _logRouteFailure('Directions API', null, error.toString());
      return null;
    }
  }

  static int? _parseDurationSeconds(dynamic value) {
    if (value == null) return null;

    if (value is Map) {
      final seconds = value['value'];
      if (seconds is num) return seconds.round();
    }

    final text = value.toString().trim();
    if (text.endsWith('s')) {
      return int.tryParse(text.substring(0, text.length - 1));
    }

    return int.tryParse(text);
  }

  static int? _parseDistanceMeters(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.round();
    if (value is Map) {
      final nested = value['value'];
      if (nested is num) return nested.round();
    }
    return int.tryParse(value.toString());
  }

  static void _logRouteFailure(String api, int? statusCode, String body) {
    if (!kDebugMode) return;
    debugPrint(
      '[DirectionsService] $api failed'
      '${statusCode == null ? '' : ' (HTTP $statusCode)'}: $body',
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
