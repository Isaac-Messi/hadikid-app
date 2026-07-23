import '../core/app_credentials.dart';
import '../core/custom_http.dart';

/// Backend Google Maps proxy (`/google-map/*`) — credentials stay on the server.
class GoogleMapPlaceData {
  const GoogleMapPlaceData({
    this.latitude,
    this.longitude,
    this.address,
    this.addressLine2,
    this.city,
    this.state,
    this.country,
    this.zipCode,
    this.polyline,
    this.distanceMeters,
    this.durationSeconds,
    this.placeId,
  });

  final double? latitude;
  final double? longitude;
  final String? address;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? country;
  final String? zipCode;
  final String? polyline;
  final int? distanceMeters;
  final int? durationSeconds;
  final String? placeId;

  factory GoogleMapPlaceData.fromJson(Map<String, dynamic> json) {
    final components = _parseAddressComponents(json);
    final address = (json['address'] ??
            json['description'] ??
            json['formattedAddress'] ??
            json['formatted_address'] ??
            json['name'])
        ?.toString();

    return GoogleMapPlaceData(
      latitude: _asDouble(json['latitude'] ?? json['lat']),
      longitude: _asDouble(json['longitude'] ?? json['lng']),
      address: address,
      addressLine2: _nonEmpty(
            json['addressLine2'] ?? json['address_line_2']) ??
          components['addressLine2'],
      city: _nonEmpty(json['city'] ?? json['locality']) ?? components['city'],
      state: _nonEmpty(
            json['state'] ??
                json['administrativeArea'] ??
                json['administrative_area']) ??
          components['state'],
      country: _nonEmpty(json['country']) ?? components['country'],
      zipCode: _nonEmpty(
            json['zipCode'] ?? json['postal_code'] ?? json['postalCode']) ??
          components['zipCode'],
      polyline: json['polyline']?.toString(),
      distanceMeters: _asInt(json['distanceMeters']),
      durationSeconds: _asInt(json['durationSeconds']),
      placeId: (json['placeId'] ?? json['place_id'])?.toString(),
    );
  }

  static String? _nonEmpty(dynamic value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  /// Parses Google Places `address_components` / `addressComponents`.
  static Map<String, String?> _parseAddressComponents(
    Map<String, dynamic> json,
  ) {
    final raw = json['address_components'] ?? json['addressComponents'];
    if (raw is! List) return const {};

    String? find(List<String> types) {
      for (final item in raw) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final itemTypes = (map['types'] is List)
            ? (map['types'] as List).map((e) => e.toString()).toList()
            : const <String>[];
        if (!types.any(itemTypes.contains)) continue;
        final name =
            (map['long_name'] ?? map['longName'] ?? map['short_name'] ?? map['shortName'])
                ?.toString()
                .trim();
        if (name != null && name.isNotEmpty) return name;
      }
      return null;
    }

    return {
      'city': find(['locality']) ??
          find(['postal_town']) ??
          find(['sublocality', 'sublocality_level_1']) ??
          find(['administrative_area_level_2']),
      'state': find(['administrative_area_level_1']),
      'country': find(['country']),
      'zipCode': find(['postal_code']),
      'addressLine2': find(['subpremise']),
    };
  }

  static double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.round();
    return int.tryParse(value.toString());
  }
}

class GoogleMapApiCallResult {
  const GoogleMapApiCallResult({
    required this.endpoint,
    required this.requestUrl,
    required this.raw,
    this.data,
    this.dataList = const [],
  });

  final String endpoint;
  final String requestUrl;
  final Map<String, dynamic> raw;
  final GoogleMapPlaceData? data;
  final List<GoogleMapPlaceData> dataList;

  bool get success => raw['success'] == true;
  int? get statusCode =>
      raw['statusCode'] is num ? (raw['statusCode'] as num).toInt() : null;
  String? get message => raw['message']?.toString();
}

class GoogleMapService {
  static String _buildUrl(
    String endpoint,
    Map<String, String> queryParameters,
  ) {
    return Uri.parse('${AppCredentials.domain}$endpoint')
        .replace(queryParameters: queryParameters)
        .toString();
  }

  static Future<GoogleMapApiCallResult> getDirections({
    required String origin,
    required String destination,
    String mode = 'driving',
    String? language,
    String? units,
  }) async {
    final query = <String, String>{
      'origin': origin,
      'destination': destination,
      'mode': mode,
      if (language != null && language.isNotEmpty) 'language': language,
      if (units != null && units.isNotEmpty) 'units': units,
    };
    const endpoint = '/google-map/directions';
    final url = _buildUrl(endpoint, query);

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    return GoogleMapApiCallResult(
      endpoint: 'GET $endpoint',
      requestUrl: url,
      raw: raw,
      data: _parseObjectData(raw),
    );
  }

  static Future<GoogleMapApiCallResult> placeAutocomplete({
    required String input,
    String? types,
    String? components,
    String? location,
    String? radius,
    String? language,
    String? sessionToken,
  }) async {
    final query = <String, String>{
      'input': input,
      if (types != null && types.isNotEmpty) 'types': types,
      if (components != null && components.isNotEmpty) 'components': components,
      if (location != null && location.isNotEmpty) 'location': location,
      if (radius != null && radius.isNotEmpty) 'radius': radius,
      if (language != null && language.isNotEmpty) 'language': language,
      if (sessionToken != null && sessionToken.isNotEmpty)
        'sessiontoken': sessionToken,
    };
    const endpoint = '/google-map/place/autocomplete';
    final url = _buildUrl(endpoint, query);

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    final list = <GoogleMapPlaceData>[];
    final data = raw['data'];
    if (raw['success'] == true && data is List) {
      for (final item in data) {
        if (item is Map) {
          list.add(
            GoogleMapPlaceData.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return GoogleMapApiCallResult(
      endpoint: 'GET $endpoint',
      requestUrl: url,
      raw: raw,
      dataList: list,
    );
  }

  /// Dedicated school autocomplete: `/google-map/school/autocomplete`
  /// Response items: `{ name, address? }` (placeId optional).
  static Future<GoogleMapApiCallResult> schoolAutocomplete({
    required String input,
    String? location,
    String? radius,
    String? language,
    String? sessionToken,
  }) async {
    final query = <String, String>{
      'input': input,
      if (location != null && location.isNotEmpty) 'location': location,
      if (radius != null && radius.isNotEmpty) 'radius': radius,
      if (language != null && language.isNotEmpty) 'language': language,
      if (sessionToken != null && sessionToken.isNotEmpty)
        'sessiontoken': sessionToken,
    };
    const endpoint = '/google-map/school/autocomplete';
    final url = _buildUrl(endpoint, query);

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    final list = <GoogleMapPlaceData>[];
    final data = raw['data'];
    if (raw['success'] == true && data is List) {
      for (final item in data) {
        if (item is Map) {
          list.add(
            GoogleMapPlaceData.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return GoogleMapApiCallResult(
      endpoint: 'GET $endpoint',
      requestUrl: url,
      raw: raw,
      dataList: list,
    );
  }

  static Future<GoogleMapPlaceData?> placeDetails({
    required String placeId,
    String? fields,
    String? language,
    String? sessionToken,
  }) async {
    final query = <String, String>{
      'place_id': placeId,
      if (fields != null && fields.isNotEmpty) 'fields': fields,
      if (language != null && language.isNotEmpty) 'language': language,
      if (sessionToken != null && sessionToken.isNotEmpty)
        'sessiontoken': sessionToken,
    };
    const endpoint = '/google-map/place/details';

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    return _parseObjectData(raw);
  }

  static Future<GoogleMapPlaceData?> geocode({
    String? address,
    String? latLng,
    String? components,
    String? language,
  }) async {
    final trimmedAddress = address?.trim();
    final trimmedLatLng = latLng?.trim();
    if ((trimmedAddress == null || trimmedAddress.isEmpty) &&
        (trimmedLatLng == null || trimmedLatLng.isEmpty)) {
      return null;
    }

    final query = <String, String>{
      if (trimmedAddress != null && trimmedAddress.isNotEmpty)
        'address': trimmedAddress,
      if (trimmedLatLng != null && trimmedLatLng.isNotEmpty)
        'latlng': trimmedLatLng,
      if (components != null && components.isNotEmpty) 'components': components,
      if (language != null && language.isNotEmpty) 'language': language,
    };
    const endpoint = '/google-map/geocode';

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    return _parseObjectData(raw);
  }

  static GoogleMapPlaceData? _parseObjectData(Map<String, dynamic> result) {
    if (result['success'] != true) return null;
    final data = result['data'];
    if (data is! Map) return null;
    return GoogleMapPlaceData.fromJson(Map<String, dynamic>.from(data));
  }
}
