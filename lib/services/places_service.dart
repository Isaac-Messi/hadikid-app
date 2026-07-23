import 'dart:math';
import '../core/app_settings.dart';
import 'google_map_service.dart';

class PlaceSuggestion {
  final String placeId;
  final String description;
  final String? subtitle;

  PlaceSuggestion({
    required this.placeId,
    required this.description,
    this.subtitle,
  });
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
  /// Language for Google Map proxy (`en` / `tr` / `bn` per docs).
  static String get mapsLanguage {
    final code = AppSettings.instance.languageCode.trim().toLowerCase();
    if (code.isEmpty) return 'en';
    return code;
  }

  /// Country bias when app language is Turkish (HadiKid TR market).
  static String? get defaultComponents {
    return mapsLanguage == 'tr' ? 'country:tr' : null;
  }

  static Future<List<PlaceSuggestion>> search(
    String query, {
    String? types,
    String? components,
    String? language,
    String? sessionToken,
    String? location,
    String? radius,
    bool preferSchools = false,
  }) async {
    if (query.trim().length < 2) return [];

    final lang = language ?? mapsLanguage;
    final comps = components ?? defaultComponents;

    final primary = await _searchOnce(
      query,
      types: types,
      components: comps,
      language: lang,
      sessionToken: sessionToken,
      location: location,
      radius: radius,
    );
    if (primary.isNotEmpty) {
      return preferSchools ? _rankSchoolSuggestions(primary) : primary;
    }

    if (comps != null || (types != null && types.trim().isNotEmpty)) {
      final fallback = await _searchOnce(
        query,
        types: null,
        components: null,
        language: lang,
        sessionToken: sessionToken,
        location: location,
        radius: radius,
      );
      return preferSchools ? _rankSchoolSuggestions(fallback) : fallback;
    }

    return primary;
  }

  /// School search via dedicated backend endpoint.
  /// `GET /google-map/school/autocomplete`
  static Future<List<PlaceSuggestion>> searchSchools(
    String query, {
    String? language,
    String? sessionToken,
    String? location,
    String? radius,
  }) async {
    if (query.trim().length < 2) return [];

    try {
      final call = await GoogleMapService.schoolAutocomplete(
        input: query.trim(),
        language: language ?? mapsLanguage,
        sessionToken: sessionToken,
        location: location,
        radius: radius,
      );

      if (!call.success) return const [];

      final data = call.raw['data'];
      if (data is! List) return const [];

      final results = <PlaceSuggestion>[];
      final seen = <String>{};

      for (final item in data) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final name = map['name']?.toString().trim() ?? '';
        final address = map['address']?.toString().trim();
        final placeId =
            (map['placeId'] ?? map['place_id'])?.toString().trim() ?? '';

        final description = name.isNotEmpty
            ? name
            : (address != null && address.isNotEmpty ? address : '');
        if (description.isEmpty) continue;

        final key = description.toLowerCase();
        if (seen.contains(key)) continue;
        seen.add(key);

        results.add(
          PlaceSuggestion(
            placeId: placeId.isNotEmpty ? placeId : 'school:$key',
            description: description,
            subtitle: (address != null &&
                    address.isNotEmpty &&
                    address.toLowerCase() != description.toLowerCase())
                ? address
                : null,
          ),
        );
      }

      return results;
    } catch (_) {
      return [];
    }
  }

  static Future<List<PlaceSuggestion>> _searchOnce(
    String query, {
    String? types,
    String? components,
    required String language,
    String? sessionToken,
    String? location,
    String? radius,
  }) async {
    try {
      final call = await GoogleMapService.placeAutocomplete(
        input: query.trim(),
        types: types,
        components: components,
        language: language,
        sessionToken: sessionToken,
        location: location,
        radius: radius,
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
    } catch (_) {
      return [];
    }
  }

  static List<PlaceSuggestion> _rankSchoolSuggestions(
    List<PlaceSuggestion> items,
  ) {
    if (items.isEmpty) return items;

    const keywords = [
      'school',
      'college',
      'university',
      'okul',
      'lise',
      'üniversite',
      'universite',
      'anaokul',
      'kreş',
      'kres',
      'ilkokul',
      'ortaokul',
      'academy',
      'institut',
      'lycee',
      'lycée',
    ];

    int score(PlaceSuggestion item) {
      final text = item.description.toLowerCase();
      var s = 0;
      for (final k in keywords) {
        if (text.contains(k)) s += 10;
      }
      if (text.contains('airport') ||
          text.contains('mall') ||
          text.contains('hospital') ||
          text.contains('hastane') ||
          text.contains('havaalan')) {
        s -= 20;
      }
      return s;
    }

    final ranked = [...items]..sort((a, b) => score(b).compareTo(score(a)));
    final preferred = ranked.where((i) => score(i) > 0).toList();
    return preferred.isNotEmpty ? preferred : ranked;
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
      final resolvedCountry = countryCode?.trim().isNotEmpty == true
          ? countryCode!.trim().toUpperCase()
          : (mapsLanguage == 'tr' ? 'TR' : null);

      final data = await GoogleMapService.geocode(
        address: query.trim(),
        components: resolvedCountry != null
            ? 'country:$resolvedCountry'
            : null,
        language: mapsLanguage,
      );

      final place = _selectedPlaceFromData(data);
      if (place == null || maxResults <= 0) return [];
      return [place];
    } catch (_) {
      return [];
    }
  }

  static Future<SelectedPlace?> getPlaceDetails(
    String placeId, {
    String? sessionToken,
  }) async {
    if (placeId.trim().isEmpty || placeId.startsWith('school:')) return null;

    try {
      final data = await GoogleMapService.placeDetails(
        placeId: placeId.trim(),
        fields: 'geometry,formatted_address,address_components,name',
        language: mapsLanguage,
        sessionToken: sessionToken,
      );
      return _selectedPlaceFromData(data);
    } catch (_) {
      return null;
    }
  }

  static Future<SelectedPlace?> reverseGeocode({
    required double latitude,
    required double longitude,
    String? language,
  }) async {
    try {
      final data = await GoogleMapService.geocode(
        latLng: '$latitude,$longitude',
        language: language ?? mapsLanguage,
      );
      return _selectedPlaceFromData(data);
    } catch (_) {
      return null;
    }
  }

  static String newSessionToken() {
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  static SelectedPlace? _selectedPlaceFromData(GoogleMapPlaceData? data) {
    if (data == null) return null;
    final lat = data.latitude;
    final lng = data.longitude;
    if (lat == null || lng == null) return null;

    final address = data.address?.trim();
    if (address == null || address.isEmpty) return null;

    final parsed = _parseStructuredAddress(address);

    return SelectedPlace(
      address: address,
      latitude: lat,
      longitude: lng,
      addressLine2: data.addressLine2,
      city: data.city ?? parsed['city'],
      state: data.state ?? parsed['state'],
      country: data.country ?? parsed['country'],
      zipCode: data.zipCode ?? parsed['zipCode'],
    );
  }

  /// Fallback when API omits city/state/country (e.g. "Dhaka, Bangladesh").
  static Map<String, String?> _parseStructuredAddress(String address) {
    final parts = address
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (parts.isEmpty) return const {};
    if (parts.length == 1) {
      return {'city': parts.first};
    }
    if (parts.length == 2) {
      return {'city': parts[0], 'country': parts[1]};
    }
    return {
      'city': parts[parts.length - 3],
      'state': parts[parts.length - 2],
      'country': parts.last,
    };
  }
}
