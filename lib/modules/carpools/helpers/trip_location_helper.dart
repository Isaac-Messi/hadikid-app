import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

abstract final class TripLocationHelper {
  static const avgSpeedKmh = 30.0;

  static double? _parseCoordinate(dynamic value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static Map<String, double>? readCoords(dynamic location) {
    if (location is! Map) return null;
    final lat = _parseCoordinate(location['latitude'] ?? location['lat']);
    final lng = _parseCoordinate(location['longitude'] ?? location['lng']);
    if (lat == null || lng == null) return null;
    return {'lat': lat, 'lng': lng};
  }

  static LatLng? readLatLng(dynamic location) {
    final coords = readCoords(location);
    if (coords == null) return null;
    return LatLng(coords['lat']!, coords['lng']!);
  }

  static double? distanceKmBetweenCoords(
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

  static String formatDistance(double? km) {
    if (km == null) return '--';
    if (km < 1) return '${(km * 1000).round()} m';
    return '${km.toStringAsFixed(km >= 10 ? 0 : 1)} km';
  }

  static String formatTravelTime(int? minutes) {
    if (minutes == null) return '--';
    if (minutes <= 0) return '0 min';
    if (minutes < 60) return '$minutes min';

    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return mins == 0 ? '${hours}h' : '${hours}h ${mins}m';
  }

  static double? driverToDestinationKm({
    required Map<String, double>? pickupCoords,
    required Map<String, double>? dropoffCoords,
    required Map<String, double>? driverCoords,
  }) {
    if (dropoffCoords == null) return null;

    if (driverCoords != null) {
      return distanceKmBetweenCoords(driverCoords, dropoffCoords);
    }

    if (pickupCoords == null) return null;
    return distanceKmBetweenCoords(pickupCoords, dropoffCoords);
  }

  static int? etaMinutes(double? km) {
    if (km == null) return null;
    if (km <= 0) return 0;
    return (km / avgSpeedKmh * 60).ceil();
  }
}
