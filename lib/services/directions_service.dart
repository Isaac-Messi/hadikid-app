import 'dart:convert';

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
    try {
      final response = await http.post(
        Uri.parse(_routesUrl),
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppCredentials.googleMapsApiKey,
          'X-Goog-FieldMask':
          'routes.polyline.encodedPolyline,routes.legs.steps.polyline.encodedPolyline',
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
          'routingPreference': 'TRAFFIC_AWARE',
          'computeAlternativeRoutes': false,
        }),
      );

      print('Routes API status: ${response.statusCode}');

      if (response.statusCode != 200) {
        print('Routes API error: ${response.body}');
        return [];
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final routes = data['routes'] as List<dynamic>? ?? [];
      if (routes.isEmpty) return [];

      final route = routes.first as Map<String, dynamic>;

      final detailedPoints = _extractDetailedRoute(route);
      if (detailedPoints.isNotEmpty) {
        print('Routes API detailed points: ${detailedPoints.length}');
        return detailedPoints;
      }

      final encoded =
          route['polyline']?['encodedPolyline']?.toString() ?? '';
      if (encoded.isEmpty) return [];

      final points = _decodePolyline(encoded);
      print('Routes API overview points: ${points.length}');
      return points;
    } catch (e) {
      print('Routes API exception: $e');
      return [];
    }
  }

  static List<LatLng> _extractDetailedRoute(Map<String, dynamic> route) {
    final points = <LatLng>[];
    final legs = route['legs'] as List<dynamic>? ?? [];

    for (final leg in legs) {
      final steps =
          (leg as Map<String, dynamic>)['steps'] as List<dynamic>? ?? [];

      for (final step in steps) {
        final encoded = (step as Map<String, dynamic>)['polyline']
        ?['encodedPolyline']
            ?.toString() ??
            '';
        if (encoded.isEmpty) continue;

        final stepPoints = _decodePolyline(encoded);
        if (points.isNotEmpty && stepPoints.isNotEmpty) {
          stepPoints.removeAt(0);
        }
        points.addAll(stepPoints);
      }
    }

    return points;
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