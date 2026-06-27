abstract final class DeepLinkHelper {
  static const scheme = 'hadikid';
  static const carpoolHost = 'carpool';
  static const httpsHost = 'hadikid.com';
  static const apiHost = 'api.hadikid.com';
  static const apiCarpoolsPath = '/api/v1/carpools';

  static String carpoolDeepLink(String carpoolId) =>
      '$scheme://$carpoolHost/$carpoolId';

  /// Share link uses the public API URL so it works in email, SMS, WhatsApp.
  static String carpoolShareLink(String carpoolId) =>
      'https://$apiHost$apiCarpoolsPath/$carpoolId';

  static String? parseCarpoolId(Uri uri) {
    final apiId = _parseApiCarpoolId(uri);
    if (apiId != null) return apiId;

    final httpsId = _parseHttpsCarpoolId(uri);
    if (httpsId != null) return httpsId;

    if (uri.scheme != scheme) return null;

    if (uri.host == carpoolHost) {
      if (uri.pathSegments.isNotEmpty) {
        return uri.pathSegments.first;
      }
      final path = uri.path.replaceFirst('/', '');
      return path.isEmpty ? null : path;
    }

    final segments = uri.pathSegments;
    if (segments.isNotEmpty && segments.first == carpoolHost) {
      return segments.length > 1 ? segments[1] : null;
    }

    return null;
  }

  static String? _parseApiCarpoolId(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;

    final host = uri.host.toLowerCase();
    if (host != apiHost) return null;

    final segments = uri.pathSegments;
    if (segments.length >= 4 &&
        segments[0] == 'api' &&
        segments[1] == 'v1' &&
        segments[2] == 'carpools') {
      final id = segments[3];
      return id.isEmpty ? null : id;
    }

    return null;
  }

  static String? _parseHttpsCarpoolId(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;

    final host = uri.host.toLowerCase();
    if (host != httpsHost && host != 'www.$httpsHost') return null;

    final segments = uri.pathSegments;
    if (segments.length >= 2 && segments[0] == carpoolHost) {
      return segments[1];
    }

    return null;
  }
}
