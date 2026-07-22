import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/app_credentials.dart';
import '../core/custom_http.dart';

/// Backend Google Maps proxy (`/google-map/*`) — credentials stay on the server.
class GoogleMapPlaceData {
  const GoogleMapPlaceData({
    this.latitude,
    this.longitude,
    this.address,
    this.polyline,
    this.distanceMeters,
    this.durationSeconds,
    this.placeId,
  });

  final double? latitude;
  final double? longitude;
  final String? address;
  final String? polyline;
  final int? distanceMeters;
  final int? durationSeconds;
  final String? placeId;

  factory GoogleMapPlaceData.fromJson(Map<String, dynamic> json) {
    return GoogleMapPlaceData(
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      address: (json['address'] ??
              json['description'] ??
              json['formattedAddress'] ??
              json['name'])
          ?.toString(),
      polyline: json['polyline']?.toString(),
      distanceMeters: _asInt(json['distanceMeters']),
      durationSeconds: _asInt(json['durationSeconds']),
      placeId: (json['placeId'] ?? json['place_id'])?.toString(),
    );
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

/// Raw backend call result — useful for debug logs shared with backend team.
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

  static void logBackendDebug({
    required String title,
    required GoogleMapApiCallResult result,
    String? extra,
    bool onlyOnFailure = false,
  }) {
    if (!kDebugMode) return;
    if (onlyOnFailure && result.success) return;

    final rawJson = const JsonEncoder.withIndent('  ').convert(result.raw);
    final clipped = rawJson.length > 2500
        ? '${rawJson.substring(0, 2500)}\n... (truncated)'
        : rawJson;

    debugPrint(
      '━━━━━━━━━━━━━━━━ BACKEND DEBUG (copy to backend) ━━━━━━━━━━━━━━━━',
    );
    debugPrint(title);
    debugPrint('Endpoint: ${result.endpoint}');
    debugPrint('Request URL: ${result.requestUrl}');
    debugPrint('Auth: Bearer <access_token>');
    debugPrint('success: ${result.success}');
    debugPrint('statusCode: ${result.statusCode}');
    debugPrint('message: ${result.message}');
    if (extra != null && extra.isNotEmpty) {
      debugPrint(extra);
    }
    debugPrint('Response JSON:');
    debugPrint(clipped);
    debugPrint(
      '━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━',
    );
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

    final data = _parseObjectData(raw);
    final result = GoogleMapApiCallResult(
      endpoint: 'GET $endpoint',
      requestUrl: url,
      raw: raw,
      data: data,
    );

    logBackendDebug(
      title: '[GoogleMap] DIRECTIONS call',
      result: result,
      extra: data == null
          ? 'Parsed data: null (success!=true or data missing)'
          : 'Parsed fields → '
              'polyline=${_polylinePreview(data.polyline)} | '
              'distanceMeters=${data.distanceMeters} | '
              'durationSeconds=${data.durationSeconds}',
    );

    return result;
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

    final result = GoogleMapApiCallResult(
      endpoint: 'GET $endpoint',
      requestUrl: url,
      raw: raw,
      dataList: list,
    );

    logBackendDebug(
      title: '[GoogleMap] PLACE AUTOCOMPLETE call',
      result: result,
      extra: 'Parsed suggestions: ${list.length}'
          '${types == null || types.isEmpty ? '' : ' | types=$types'}',
      onlyOnFailure: true,
    );

    if (kDebugMode && result.success) {
      debugPrint(
        '[GoogleMap] autocomplete OK — ${list.length} results'
        '${types == null || types.isEmpty ? '' : ' ($types)'}'
        ' for "${input.length > 24 ? '${input.substring(0, 24)}…' : input}"',
      );
    }

    return result;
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

    final result = GoogleMapApiCallResult(
      endpoint: 'GET $endpoint',
      requestUrl: url,
      raw: raw,
      dataList: list,
    );

    logBackendDebug(
      title: '[GoogleMap] SCHOOL AUTOCOMPLETE call',
      result: result,
      extra: 'Parsed schools: ${list.length}',
      onlyOnFailure: true,
    );

    if (kDebugMode && result.success) {
      debugPrint(
        '[GoogleMap] school autocomplete OK — ${list.length} results'
        ' for "${input.length > 24 ? '${input.substring(0, 24)}…' : input}"',
      );
    }

    return result;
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
    final url = _buildUrl(endpoint, query);

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    final data = _parseObjectData(raw);
    logBackendDebug(
      title: '[GoogleMap] PLACE DETAILS call',
      result: GoogleMapApiCallResult(
        endpoint: 'GET $endpoint',
        requestUrl: url,
        raw: raw,
        data: data,
      ),
      extra: data == null
          ? 'Parsed data: null'
          : 'lat=${data.latitude}, lng=${data.longitude}, address=${data.address}',
    );

    return data;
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
    final url = _buildUrl(endpoint, query);

    final raw = await CustomHttp.get(
      endpoint,
      withAuth: true,
      queryParameters: query,
    );

    final data = _parseObjectData(raw);
    logBackendDebug(
      title: '[GoogleMap] GEOCODE call',
      result: GoogleMapApiCallResult(
        endpoint: 'GET $endpoint',
        requestUrl: url,
        raw: raw,
        data: data,
      ),
    );

    return data;
  }

  static GoogleMapPlaceData? _parseObjectData(Map<String, dynamic> result) {
    if (result['success'] != true) return null;
    final data = result['data'];
    if (data is! Map) return null;
    return GoogleMapPlaceData.fromJson(Map<String, dynamic>.from(data));
  }

  static String _polylinePreview(String? polyline) {
    if (polyline == null || polyline.isEmpty) return 'null/empty';
    if (polyline.length <= 40) return polyline;
    return '${polyline.substring(0, 40)}... (len=${polyline.length})';
  }
}
