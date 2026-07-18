import 'package:flutter/foundation.dart';

import 'google_map_service.dart';

class PlaceSuggestion {
  final String placeId;
  final String description;

  PlaceSuggestion({required this.placeId, required this.description});
}

class SelectedPlace {
  final String address;
  final double latitude;
  final double longitude;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? country;
  final String? zipCode;

  SelectedPlace({
    required this.address,
    required this.latitude,
    required this.longitude,
    this.addressLine2,
    this.city,
    this.state,
    this.country,
    this.zipCode,
  });
}

class PlacesService {
  static Future<List<PlaceSuggestion>> search(
    String query, {
    String? types,
    String? components,
    String language = 'tr',
  }) async {
    if (query.trim().length < 2) return [];

    final primary = await _searchOnce(
      query,
      types: types,
      components: components,
      language: language,
    );
    if (primary.isNotEmpty) return primary;

    if (components != null || (types != null && types.trim().isNotEmpty)) {
      return _searchOnce(
        query,
        types: null,
        components: null,
        language: language,
      );
    }

    return primary;
  }

  static Future<List<PlaceSuggestion>> _searchOnce(
    String query, {
    String? types,
    String? components,
    required String language,
  }) async {
    try {
      final call = await GoogleMapService.placeAutocomplete(
        input: query.trim(),
        types: types,
        components: components,
        language: language,
      );

      return call.dataList
          .map(
            (item) => PlaceSuggestion(
              placeId: item.placeId?.trim() ?? '',
              description: item.address?.trim() ?? '',
            ),
          )
          .where((p) => p.placeId.isNotEmpty && p.description.isNotEmpty)
          .toList();
    } catch (error) {
      _logFailure('Places Autocomplete', error.toString());
      return [];
    }
  }

  static Future<SelectedPlace?> geocodeAddress(
    String query, {
    String? countryCode,
  }) async {
    final results = await geocodeAddressList(
      query,
      countryCode: countryCode,
      maxResults: 1,
    );
    return results.isEmpty ? null : results.first;
  }

  static Future<List<SelectedPlace>> geocodeAddressList(
    String query, {
    String? countryCode,
    int maxResults = 6,
  }) async {
    if (query.trim().length < 2) return [];

    try {
      final data = await GoogleMapService.geocode(
        address: query.trim(),
        components: countryCode != null && countryCode.trim().isNotEmpty
            ? 'country:${countryCode.trim().toUpperCase()}'
            : null,
        language: 'tr',
      );

      final place = _selectedPlaceFromData(data);
      if (place == null || maxResults <= 0) return [];
      return [place];
    } catch (error) {
      _logFailure('Geocode', error.toString());
      return [];
    }
  }

  static Future<SelectedPlace?> getPlaceDetails(String placeId) async {
    if (placeId.trim().isEmpty) return null;

    try {
      final data = await GoogleMapService.placeDetails(
        placeId: placeId.trim(),
        fields: 'geometry,formatted_address,address_components',
        language: 'tr',
      );
      return _selectedPlaceFromData(data);
    } catch (error) {
      _logFailure('Place Details', error.toString());
      return null;
    }
  }

  static Future<SelectedPlace?> reverseGeocode({
    required double latitude,
    required double longitude,
    String language = 'tr',
  }) async {
    try {
      final data = await GoogleMapService.geocode(
        latLng: '$latitude,$longitude',
        language: language,
      );
      return _selectedPlaceFromData(data);
    } catch (error) {
      _logFailure('Reverse Geocode', error.toString());
      return null;
    }
  }

  static SelectedPlace? _selectedPlaceFromData(GoogleMapPlaceData? data) {
    if (data == null) return null;
    final lat = data.latitude;
    final lng = data.longitude;
    if (lat == null || lng == null) return null;

    final address = data.address?.trim();
    if (address == null || address.isEmpty) return null;

    return SelectedPlace(
      address: address,
      latitude: lat,
      longitude: lng,
    );
  }

  static void _logFailure(String api, String message) {
    if (!kDebugMode) return;
    debugPrint('[PlacesService] $api failed: $message');
  }
}
