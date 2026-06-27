import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../core/app_credentials.dart';

class DirectionsService {
  static const _routesUrl =
      'https://routes.googleapis.com/directions/v2:computeRoutes';

  static Future<List<LatLng>> getRoutePoints(
    LatLng origin,
    LatLng destination,
  ) async {
    final routesApiPoints = await _getRoutesApiPoints(origin, destination);
    if (routesApiPoints.length >= 2) {
      return _anchorEndpoints(routesApiPoints, origin, destination);
    }

    final legacyPoints = await _getLegacyDirectionsPoints(origin, destination);
    if (legacyPoints.length >= 2) {
      return _anchorEndpoints(legacyPoints, origin, destination);
    }

    return [];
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

  static Future<List<LatLng>> _getRoutesApiPoints(
    LatLng origin,
    LatLng destination,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(_routesUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppCredentials.googleMapsApiKey,
          'X-Goog-FieldMask': 'routes.polyline.encodedPolyline',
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
          'routingPreference': 'TRAFFIC_UNAWARE',
          'computeAlternativeRoutes': false,
        }),
      );

      if (response.statusCode != 200) {
        _logRouteFailure('Routes API', response.statusCode, response.body);
        return [];
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>? ?? [];
      if (routes.isEmpty) {
        _logRouteFailure('Routes API', response.statusCode, response.body);
        return [];
      }

      final route = routes.first as Map<String, dynamic>;
      final encoded =
          route['polyline']?['encodedPolyline']?.toString() ?? '';
      if (encoded.isEmpty) return [];

      return _decodePolyline(encoded);
    } catch (error) {
      _logRouteFailure('Routes API', null, error.toString());
      return [];
    }
  }

  static Future<List<LatLng>> _getLegacyDirectionsPoints(
    LatLng origin,
    LatLng destination,
  ) async {
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '&mode=driving'
        '&key=${AppCredentials.googleMapsApiKey}',
      );

      final response = await http.get(uri);
      if (response.statusCode != 200) {
        _logRouteFailure('Directions API', response.statusCode, response.body);
        return [];
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final status = data['status']?.toString() ?? '';
      if (status != 'OK') {
        _logRouteFailure('Directions API', response.statusCode, response.body);
        return [];
      }

      final routes = data['routes'] as List<dynamic>? ?? [];
      if (routes.isEmpty) return [];

      final encoded = (routes.first as Map<String, dynamic>)['overview_polyline']
              ?['points']
          ?.toString() ??
          '';
      if (encoded.isEmpty) return [];

      return _decodePolyline(encoded);
    } catch (error) {
      _logRouteFailure('Directions API', null, error.toString());
      return [];
    }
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
