import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../core/app_credentials.dart';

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
  static const _base = 'https://maps.googleapis.com/maps/api/place';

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
    final qp = <String, String>{
      'input': query,
      'key': AppCredentials.googleMapsHttpKey,
      'language': language,
      if (types != null && types.trim().isNotEmpty) 'types': types,
      if (components != null && components.trim().isNotEmpty) 'components': components,
    };
    final uri = Uri.parse('$_base/autocomplete/json').replace(queryParameters: qp);

    try {
      final res = await http.get(uri);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = data['status']?.toString() ?? '';

      if (status != 'OK' && status != 'ZERO_RESULTS') {
        _logFailure('Places Autocomplete', status, data['error_message']);
        return [];
      }

      return (data['predictions'] as List<dynamic>? ?? [])
          .map(
            (p) => PlaceSuggestion(
              placeId: p['place_id']?.toString() ?? '',
              description: p['description']?.toString() ?? '',
            ),
          )
          .where((p) => p.placeId.isNotEmpty && p.description.isNotEmpty)
          .toList();
    } catch (_) {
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

    final params = <String, String>{
      'address': query.trim(),
      'language': 'tr',
      'key': AppCredentials.googleMapsHttpKey,
    };
    if (countryCode != null && countryCode.trim().isNotEmpty) {
      params['components'] = 'country:${countryCode.trim().toUpperCase()}';
    }

    final uri = Uri.parse('https://maps.googleapis.com/maps/api/geocode/json')
        .replace(queryParameters: params);

    try {
      final res = await http.get(uri);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status']?.toString() != 'OK') return [];

      final results = data['results'] as List<dynamic>? ?? [];
      final places = <SelectedPlace>[];
      final seen = <String>{};

      for (final raw in results) {
        if (places.length >= maxResults) break;
        if (raw is! Map<String, dynamic>) continue;

        final place = _selectedPlaceFromGeocodeResult(raw);
        if (place == null) continue;

        final key =
            '${place.latitude.toStringAsFixed(4)}_${place.longitude.toStringAsFixed(4)}';
        if (seen.contains(key)) continue;
        seen.add(key);
        places.add(place);
      }

      return places;
    } catch (_) {
      return [];
    }
  }

  static SelectedPlace? _selectedPlaceFromGeocodeResult(
    Map<String, dynamic> result,
  ) {
    final geometry = result['geometry']?['location'] as Map<String, dynamic>?;
    if (geometry == null) return null;

    final lat = geometry['lat'];
    final lng = geometry['lng'];
    if (lat == null || lng == null) return null;

    String? streetNumber;
    String? route;
    String? subpremise;
    String? city;
    String? state;
    String? country;
    String? zipCode;

    for (final component
        in (result['address_components'] as List<dynamic>? ?? [])) {
      final map = component as Map<String, dynamic>;
      final types = (map['types'] as List<dynamic>? ?? []).cast<String>();
      final longName = map['long_name']?.toString();
      if (longName == null || longName.isEmpty) continue;

      if (types.contains('street_number')) {
        streetNumber = longName;
      } else if (types.contains('route')) {
        route = longName;
      } else if (types.contains('subpremise')) {
        subpremise = longName;
      } else if (types.contains('locality')) {
        city = longName;
      } else if (types.contains('administrative_area_level_1')) {
        state = longName;
      } else if (types.contains('country')) {
        country = longName;
      } else if (types.contains('postal_code')) {
        zipCode = longName;
      }
    }

    final addressLine1Parts = <String>[
      if (streetNumber != null && streetNumber.isNotEmpty) streetNumber,
      if (route != null && route.isNotEmpty) route,
    ];

    final addressLine1 = addressLine1Parts.isNotEmpty
        ? addressLine1Parts.join(' ')
        : result['formatted_address']?.toString() ?? '';

    return SelectedPlace(
      address: result['formatted_address']?.toString() ?? addressLine1,
      latitude: (lat as num).toDouble(),
      longitude: (lng as num).toDouble(),
      addressLine2: subpremise,
      city: city,
      state: state,
      country: country,
      zipCode: zipCode,
    );
  }

  static Future<SelectedPlace?> getPlaceDetails(String placeId) async {
    if (placeId.trim().isEmpty) return null;

    final uri = Uri.parse(
      '$_base/details/json'
          '?place_id=${Uri.encodeComponent(placeId)}'
          '&fields=formatted_address,geometry,address_components'
          '&key=${AppCredentials.googleMapsHttpKey}',
    );

    try {
      final res = await http.get(uri);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = data['status']?.toString() ?? '';

      if (status != 'OK') {
        return null;
      }

      final result = data['result'] as Map<String, dynamic>?;
      if (result == null) return null;

      final geometry = result['geometry']?['location'] as Map<String, dynamic>?;
      if (geometry == null) return null;

      final lat = geometry['lat'];
      final lng = geometry['lng'];
      if (lat == null || lng == null) return null;

      String? streetNumber;
      String? route;
      String? subpremise;
      String? city;
      String? state;
      String? country;
      String? zipCode;

      for (final component in (result['address_components'] as List<dynamic>? ?? [])) {
        final map = component as Map<String, dynamic>;
        final types = (map['types'] as List<dynamic>? ?? []).cast<String>();
        final longName = map['long_name']?.toString();

        if (longName == null || longName.isEmpty) continue;

        if (types.contains('street_number')) {
          streetNumber = longName;
        } else if (types.contains('route')) {
          route = longName;
        } else if (types.contains('subpremise')) {
          subpremise = longName;
        } else if (types.contains('locality')) {
          city = longName;
        } else if (types.contains('administrative_area_level_1')) {
          state = longName;
        } else if (types.contains('country')) {
          country = longName;
        } else if (types.contains('postal_code')) {
          zipCode = longName;
        }
      }

      final addressLine1Parts = <String>[
        if (streetNumber != null && streetNumber.isNotEmpty) streetNumber,
        if (route != null && route.isNotEmpty) route,
      ];

      final addressLine1 = addressLine1Parts.isNotEmpty
          ? addressLine1Parts.join(' ')
          : result['formatted_address']?.toString() ?? '';

      return SelectedPlace(
        address: result['formatted_address']?.toString() ?? addressLine1,
        latitude: (lat as num).toDouble(),
        longitude: (lng as num).toDouble(),
        addressLine2: subpremise,
        city: city,
        state: state,
        country: country,
        zipCode: zipCode,
      );
    } catch (_) {
      return null;
    }
  }

  static void _logFailure(String api, String status, dynamic message) {
    if (!kDebugMode) return;
    debugPrint(
      '[PlacesService] $api failed ($status)'
      '${message == null ? '' : ': $message'}',
    );
  }
}
