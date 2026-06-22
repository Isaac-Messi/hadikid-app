import 'dart:convert';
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

  static Future<List<PlaceSuggestion>> search(String query) async {
    if (query.trim().length < 2) return [];

    final uri = Uri.parse(
      '$_base/autocomplete/json'
          '?input=${Uri.encodeComponent(query)}'
          '&key=${AppCredentials.googleMapsApiKey}'
          '&types=geocode',
    );

    try {
      final res = await http.get(uri);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = data['status']?.toString() ?? '';

      if (status != 'OK' && status != 'ZERO_RESULTS') {
        print('Places autocomplete error: $status → ${data['error_message']}');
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
    } catch (e) {
      print('Places autocomplete exception: $e');
      return [];
    }
  }

  static Future<SelectedPlace?> getPlaceDetails(String placeId) async {
    if (placeId.trim().isEmpty) return null;

    final uri = Uri.parse(
      '$_base/details/json'
          '?place_id=${Uri.encodeComponent(placeId)}'
          '&fields=formatted_address,geometry,address_components'
          '&key=${AppCredentials.googleMapsApiKey}',
    );

    try {
      final res = await http.get(uri);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final status = data['status']?.toString() ?? '';

      if (status != 'OK') {
        print('Place details error: $status → ${data['error_message']}');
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
    } catch (e) {
      print('Place details exception: $e');
      return null;
    }
  }
}