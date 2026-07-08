import '../core/custom_http.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getProfile() async {
    return await CustomHttp.get('/users/me', withAuth: true);
  }

  static Future<Map<String, dynamic>> updateProfile({
    String? name,
    String? email,
    String? bio,
    String? schoolName,
    String? emergencyPhone,
    String? profilePicture,
    Map<String, dynamic>? address,
  }) async {
    return await CustomHttp.patch(
      '/profile',
      withAuth: true,
      body: {
        if (name != null && name.isNotEmpty) 'name': name,
        if (email != null && email.isNotEmpty) 'email': email,
        if (bio != null && bio.isNotEmpty) 'bio': bio,
        if (schoolName != null && schoolName.isNotEmpty) 'schoolName': schoolName,
        if (emergencyPhone != null && emergencyPhone.isNotEmpty) 'emergencyPhone': emergencyPhone,
        if (profilePicture != null) 'profilePicture': profilePicture,
        if (address != null) 'address': address,
      },
    );
  }

  static Future<Map<String, dynamic>> getUserProfile(int userId) async {
    return await CustomHttp.get('/profile/$userId', withAuth: true);
  }

  static Future<Map<String, dynamic>> requestEmailConnection({
    required String email,
  }) async {
    return await CustomHttp.post(
      '/profile/email/request',
      withAuth: true,
      body: {'email': email},
    );
  }

}