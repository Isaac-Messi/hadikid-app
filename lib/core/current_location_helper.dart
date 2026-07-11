import 'package:carpooling/core/app_settings.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

/// Resolves the device's current location into a backend [address] payload.
/// Returns null when location is unavailable (login still proceeds).
class CurrentLocationHelper {
  static const _positionTimeout = Duration(seconds: 8);
  static const _geocodingTimeout = Duration(seconds: 4);

  static Future<Map<String, dynamic>?> getCurrentAddress({
    Duration positionTimeout = _positionTimeout,
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: AppSettings.instance.locationAccuracy,
          timeLimit: positionTimeout,
        ),
      );

      final address = <String, dynamic>{
        'latitude': position.latitude,
        'longitude': position.longitude,
      };

      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        ).timeout(_geocodingTimeout);
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          final line1 = place.street?.trim();
          final line2 = place.subLocality?.trim();
          final city = place.locality?.trim();
          final state = place.administrativeArea?.trim();
          final country = place.country?.trim();
          final zip = place.postalCode?.trim();

          if (line1 != null && line1.isNotEmpty) address['addressLine1'] = line1;
          if (line2 != null && line2.isNotEmpty) address['addressLine2'] = line2;
          if (city != null && city.isNotEmpty) address['city'] = city;
          if (state != null && state.isNotEmpty) address['state'] = state;
          if (country != null && country.isNotEmpty) address['country'] = country;
          if (zip != null && zip.isNotEmpty) address['zipCode'] = zip;
        }
      } catch (_) {
        // Coordinates alone are still useful for the backend.
      }

      return address;
    } catch (_) {
      return null;
    }
  }
}
