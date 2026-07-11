import 'package:geocoding/geocoding.dart';

import '../services/places_service.dart';

abstract final class AddressGeocodingHelper {
  static bool isInTurkey(double lat, double lng) {
    return lat >= 35.5 && lat <= 42.5 && lng >= 25.5 && lng <= 45.0;
  }

  static bool isBroadAreaSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return false;
    return !RegExp(r'\d').hasMatch(trimmed);
  }

  static List<String> buildAttempts(String query) {
    final normalized = query.trim();
    final attempts = <String>[normalized];
    final lower = normalized.toLowerCase();

    if (lower.contains('istanbul') || lower.contains('i̇stanbul')) {
      final district = normalized
          .replaceAll(RegExp(r'istanbul', caseSensitive: false), '')
          .replaceAll(RegExp(r'i̇stanbul', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim()
          .replaceAll(RegExp(r'[,\s]+$'), '')
          .trim();

      if (district.isNotEmpty) {
        attempts.add('$district, İstanbul, Türkiye');
      }
    }

    attempts.addAll([
      '$normalized, İstanbul, Türkiye',
      '$normalized, Türkiye',
    ]);

    return attempts.where((value) => value.trim().isNotEmpty).toSet().toList();
  }

  static String formatAddress({
    required String fallback,
    Placemark? placemark,
  }) {
    if (isBroadAreaSearch(fallback)) return fallback;

    final parts = <String>[];
    void add(String? value) {
      if (value == null || value.trim().isEmpty) return;
      final trimmed = value.trim();
      if (parts.any((part) => part.toLowerCase() == trimmed.toLowerCase())) {
        return;
      }
      parts.add(trimmed);
    }

    add(placemark?.street);
    add(placemark?.subLocality);
    add(placemark?.locality);
    add(placemark?.administrativeArea);
    add(placemark?.country);

    return parts.isEmpty ? fallback : parts.join(', ');
  }

  static SelectedPlace _fromLocation({
    required String address,
    required Location location,
    Placemark? placemark,
  }) {
    return SelectedPlace(
      address: address,
      latitude: location.latitude,
      longitude: location.longitude,
      addressLine2: placemark?.subThoroughfare,
      city: placemark?.locality ?? placemark?.subAdministrativeArea,
      state: placemark?.administrativeArea,
      country: placemark?.country,
      zipCode: placemark?.postalCode,
    );
  }

  static String listLabel({
    required String query,
    Placemark? placemark,
  }) {
    final parts = <String>[];
    void add(String? value) {
      if (value == null || value.trim().isEmpty) return;
      final trimmed = value.trim();
      if (parts.any((part) => part.toLowerCase() == trimmed.toLowerCase())) {
        return;
      }
      parts.add(trimmed);
    }

    add(placemark?.name);
    add(placemark?.street);
    add(placemark?.subLocality);
    add(placemark?.locality);
    add(placemark?.administrativeArea);
    add(placemark?.country);

    if (parts.isNotEmpty) return parts.join(', ');
    return query.trim();
  }

  static Future<List<SelectedPlace>> searchList(
    String query, {
    bool preferTurkey = true,
    int maxResults = 6,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];

    final merged = <SelectedPlace>[];
    final seen = <String>{};

    void addPlaces(List<SelectedPlace> items) {
      for (final place in items) {
        if (merged.length >= maxResults) return;
        final key =
            '${place.latitude.toStringAsFixed(4)}_${place.longitude.toStringAsFixed(4)}';
        if (seen.contains(key)) continue;
        seen.add(key);
        merged.add(place);
      }
    }

    Future<void> addDeviceGeocoding() async {
      for (final attempt in buildAttempts(trimmed)) {
        if (merged.length >= maxResults) return;

        try {
          final locations = await locationFromAddress(attempt);
          if (locations.isEmpty) continue;

          final location = locations.first;
          final key =
              '${location.latitude.toStringAsFixed(4)}_${location.longitude.toStringAsFixed(4)}';
          if (seen.contains(key)) continue;
          seen.add(key);

          Placemark? placemark;
          try {
            final placemarks = await placemarkFromCoordinates(
              location.latitude,
              location.longitude,
            );
            placemark = placemarks.isNotEmpty ? placemarks.first : null;
          } catch (_) {}

          merged.add(
            _fromLocation(
              address: listLabel(query: trimmed, placemark: placemark),
              location: location,
              placemark: placemark,
            ),
          );
        } catch (_) {}
      }
    }

    await addDeviceGeocoding();
    if (merged.isNotEmpty) return merged;

    if (preferTurkey) {
      addPlaces(
        await PlacesService.geocodeAddressList(
          trimmed,
          countryCode: 'TR',
          maxResults: maxResults,
        ),
      );
    }

    addPlaces(
      await PlacesService.geocodeAddressList(
        trimmed,
        maxResults: maxResults,
      ),
    );

    if (merged.isEmpty) {
      await addDeviceGeocoding();
    }

    return merged;
  }

  static Future<SelectedPlace?> resolve(
    String query, {
    bool preferTurkey = true,
  }) async {
    final results = await searchList(
      query,
      preferTurkey: preferTurkey,
      maxResults: 1,
    );
    if (results.isEmpty) return null;

    final place = results.first;
    if (!isBroadAreaSearch(query)) return place;

    return SelectedPlace(
      address: place.address,
      latitude: place.latitude,
      longitude: place.longitude,
      addressLine2: place.addressLine2,
      city: place.city,
      state: place.state,
      country: place.country,
      zipCode: place.zipCode,
    );
  }
}
