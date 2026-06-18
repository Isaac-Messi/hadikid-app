import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/app_credentials.dart';
import '../core/app_storage.dart';
import '../core/custom_http.dart';

class ChildService {
  // photo upload
  static Future<Map<String, dynamic>> uploadPhoto(String filePath) async {
    try {
      final token = await AppStorage.getAccessToken();
      final url = Uri.parse('${AppCredentials.domain}/media/upload/images');
      final request = http.MultipartRequest('POST', url);
      request.headers['Authorization'] = 'Bearer $token';

      request.files.add(await http.MultipartFile.fromPath('images', filePath));

      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (body['success'] == true && body['data'] is List && (body['data'] as List).isNotEmpty) {
        return {
          'success': true,
          'data': (body['data'] as List).first
        };
      }
      return body;
    } catch (e) {
      print('Error uploading photo: $e');
      return {'success': false, 'message': 'Failed to upload photo.'};
    }
  }

  // child create
  static Future<Map<String, dynamic>> createChild({
    required String name,
    required String schoolName,
    required String grade,
    required String relationship,
    String? photoId,
  }) async {
    return await CustomHttp.post(
      '/children',
      withAuth: true,
      body: {
        'name': name,
        if (schoolName.isNotEmpty) 'schoolName': schoolName,
        if (grade.isNotEmpty) 'grade': grade,
        'relationship': relationship.toUpperCase().replaceAll(' ', '_'),
        if (photoId != null) 'photoId': photoId,
      },
    );
  }

  // child update
  static Future<Map<String, dynamic>> updateChild({
    required String childId,
    String? name,
    String? schoolName,
    String? grade,
    String? relationship,
    String? photoId,
  }) async {
    return await CustomHttp.patch(
      '/children/$childId',
      withAuth: true,
      body: {
        if (name != null) 'name': name,
        if (schoolName != null && schoolName.isNotEmpty) 'schoolName': schoolName,
        if (grade != null && grade.isNotEmpty) 'grade': grade,
        if (relationship != null)
          'relationship': relationship.toUpperCase().replaceAll(' ', '_'),
        if (photoId != null) 'photoId': photoId,
      },
    );
  }

  // child delete
  static Future<Map<String, dynamic>> deleteChild(String childId) async {
    return await CustomHttp.delete(
      '/children/$childId',
      withAuth: true,
    );
  }

  //Get children
  static Future<Map<String, dynamic>> getChildren() async {
    return await CustomHttp.get(
      '/children',
      withAuth: true,
    );
  }
//Get child by Id
  static Future<Map<String, dynamic>> getChildById(String childId) async {
    return await CustomHttp.get(
      '/children/$childId',
      withAuth: true,
    );
  }

}