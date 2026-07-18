import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'app_credentials.dart';
import 'app_storage.dart';

class CustomHttp {
  static const Duration _timeout = Duration(seconds: 30);

  static Future<String?> _refreshAndGetToken() async {
    final userId = await AppStorage.getUserId();
    final refreshToken = await AppStorage.getRefreshToken();
    if (userId == null || refreshToken == null) return null;

    try {
      final url = Uri.parse('${AppCredentials.domain}/auth/refresh-token');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'userId': int.parse(userId),
          'refreshToken': refreshToken,
        }),
      ).timeout(_timeout);

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (data['success'] == true) {
        final tokens = data['data']?['tokens'];
        if (tokens != null) {
          final newAccessToken = tokens['accessToken'] ?? '';
          final newRefreshToken = tokens['refreshToken'] ?? '';
          final userName = await AppStorage.getUserName() ?? '';
          final hasChildren = await AppStorage.getHasChildren();
          await AppStorage.saveLoginData(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
            userId: userId,
            userName: userName,
            hasChildren: hasChildren,
          );
          return newAccessToken;
        }
      }
    } catch (_) {}
    return null;
  }

  static Map<String, dynamic> _parse(http.Response response) {
    if (response.body.isEmpty) {
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'message': response.statusCode >= 200 && response.statusCode < 300
            ? 'Success'
            : 'Error',
        'data': null,
      };
    }
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        if (!decoded.containsKey('success')) {
          decoded['success'] =
              response.statusCode >= 200 && response.statusCode < 300;
        }
        return decoded;
      }
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'data': decoded,
      };
    } catch (e) {
      return {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'message': 'Invalid JSON response',
        'data': response.body,
      };
    }
  }

  static String _encodeBody(Object? body) {
    if (body == null) return jsonEncode({});
    return jsonEncode(body);
  }

  static Future<Map<String, dynamic>> post(
      String endpoint, {
        Object? body,
        String? token,
        bool withAuth = false,
      }) async {
    try {
      String? authToken = token;
      if (withAuth) authToken = await AppStorage.getAccessToken();

      final url = Uri.parse('${AppCredentials.domain}$endpoint');
      final headers = {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

      var response = await http
          .post(url, headers: headers, body: _encodeBody(body))
          .timeout(_timeout);

      if (response.statusCode == 401 && withAuth) {
        final newToken = await _refreshAndGetToken();
        if (newToken != null) {
          headers['Authorization'] = 'Bearer $newToken';
          response = await http
              .post(url, headers: headers, body: _encodeBody(body))
              .timeout(_timeout);
        }
      }

      return _parse(response);
    } on SocketException {
      return {'success': false, 'message': 'No internet connection.'};
    } on TimeoutException {
      return {'success': false, 'message': 'Request timed out.'};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }

  static Future<Map<String, dynamic>> get(
      String endpoint, {
        String? token,
        bool withAuth = false,
        Map<String, String>? queryParameters,
      }) async {
    try {
      String? authToken = token;
      if (withAuth) authToken = await AppStorage.getAccessToken();

      var url = Uri.parse('${AppCredentials.domain}$endpoint');
      if (queryParameters != null && queryParameters.isNotEmpty) {
        url = url.replace(
          queryParameters: <String, String>{
            ...url.queryParameters,
            ...queryParameters,
          },
        );
      }
      final headers = {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

      var response = await http.get(url, headers: headers).timeout(_timeout);

      if (response.statusCode == 401 && withAuth) {
        final newToken = await _refreshAndGetToken();
        if (newToken != null) {
          headers['Authorization'] = 'Bearer $newToken';
          response = await http.get(url, headers: headers).timeout(_timeout);
        }
      }

      return _parse(response);
    } on SocketException {
      return {'success': false, 'message': 'No internet connection.'};
    } on TimeoutException {
      return {'success': false, 'message': 'Request timed out.'};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }

  static Future<Map<String, dynamic>> put(
      String endpoint, {
        Object? body,
        String? token,
        bool withAuth = false,
      }) async {
    try {
      String? authToken = token;
      if (withAuth) authToken = await AppStorage.getAccessToken();

      final url = Uri.parse('${AppCredentials.domain}$endpoint');
      final headers = {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

      var response = await http
          .put(url, headers: headers, body: _encodeBody(body))
          .timeout(_timeout);

      if (response.statusCode == 401 && withAuth) {
        final newToken = await _refreshAndGetToken();
        if (newToken != null) {
          headers['Authorization'] = 'Bearer $newToken';
          response = await http
              .put(url, headers: headers, body: _encodeBody(body))
              .timeout(_timeout);
        }
      }

      return _parse(response);
    } on SocketException {
      return {'success': false, 'message': 'No internet connection.'};
    } on TimeoutException {
      return {'success': false, 'message': 'Request timed out.'};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }

  static Future<Map<String, dynamic>> delete(
      String endpoint, {
        String? token,
        bool withAuth = false,
      }) async {
    try {
      String? authToken = token;
      if (withAuth) authToken = await AppStorage.getAccessToken();

      final url = Uri.parse('${AppCredentials.domain}$endpoint');
      final headers = {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

      var response =
      await http.delete(url, headers: headers).timeout(_timeout);

      if (response.statusCode == 401 && withAuth) {
        final newToken = await _refreshAndGetToken();
        if (newToken != null) {
          headers['Authorization'] = 'Bearer $newToken';
          response =
          await http.delete(url, headers: headers).timeout(_timeout);
        }
      }

      return _parse(response);
    } on SocketException {
      return {'success': false, 'message': 'No internet connection.'};
    } on TimeoutException {
      return {'success': false, 'message': 'Request timed out.'};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }

  static Future<Map<String, dynamic>> patch(
      String endpoint, {
        Object? body,
        String? token,
        bool withAuth = false,
      }) async {
    try {
      String? authToken = token;
      if (withAuth) authToken = await AppStorage.getAccessToken();

      final url = Uri.parse('${AppCredentials.domain}$endpoint');
      final headers = {
        'Content-Type': 'application/json',
        if (authToken != null) 'Authorization': 'Bearer $authToken',
      };

      var response = await http
          .patch(url, headers: headers, body: _encodeBody(body))
          .timeout(_timeout);

      if (response.statusCode == 401 && withAuth) {
        final newToken = await _refreshAndGetToken();
        if (newToken != null) {
          headers['Authorization'] = 'Bearer $newToken';
          response = await http
              .patch(url, headers: headers, body: _encodeBody(body))
              .timeout(_timeout);
        }
      }

      return _parse(response);
    } on SocketException {
      return {'success': false, 'message': 'No internet connection.'};
    } on TimeoutException {
      return {'success': false, 'message': 'Request timed out.'};
    } catch (e) {
      return {'success': false, 'message': 'Something went wrong.'};
    }
  }
}