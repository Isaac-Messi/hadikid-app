import '../core/custom_http.dart';

class AuthService {
  // Register
  static Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String phone,
    required String password,
    String? email,
  }) async {
    return await CustomHttp.post(
      '/users/register-user',
      body: {
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'password': password,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );
  }

  // Login
  static Future<Map<String, dynamic>> login({
    required String phone,
    required String password,
    String? pushToken,
    Map<String, dynamic>? address,
  }) async {
    return await CustomHttp.post(
      '/auth/login',
      body: {
        'phone': phone,
        'password': password,
        if (pushToken != null && pushToken.isNotEmpty) 'pushToken': pushToken,
        if (address != null && address.isNotEmpty) 'address': address,
      },
    );
  }

  // OTP Verify
  static Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    return await CustomHttp.post(
      '/users/account-verify',
      body: {
        'phone': phone,
        'otp': otp,
      },
    );
  }

// Resend OTP
  static Future<Map<String, dynamic>> resendOtp({
    required String phone,
  }) async {
    return await CustomHttp.post(
      '/users/resend-account-verify-otp',
      body: {'phone': phone},
    );
  }


//Forget Password

  static Future<Map<String, dynamic>> forgotPassword({
    required String phone,
  }) async {
    return await CustomHttp.post(
      '/auth/forgot-password',
      body: {'phone': phone},
    );
  }

  static Future<Map<String, dynamic>> resetPassword({
    required String phone,
    required String otp,
    String? newPassword,
  }) async {
    return await CustomHttp.post(
      '/auth/reset-password',
      body: {
        'phone': phone,
        'otp': otp,
        if (newPassword != null) 'newPassword': newPassword,
      },
    );
  }

  // Change Password
  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    return await CustomHttp.post(
      '/users/change-password',
      withAuth: true,
      body: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  // Refresh Token

  static Future<Map<String, dynamic>> refreshToken({
    required String userId,
    required String refreshToken,
  }) async {
    return await CustomHttp.post(
      '/auth/refresh-token',
      body: {
        'userId': int.parse(userId),
        'refreshToken': refreshToken,
      },
    );
  }

//Logout
  static Future<Map<String, dynamic>> logout() async {
    return await CustomHttp.get(
      '/auth/logout',
      withAuth: true,
    );
  }

  // Delete Account
  static Future<Map<String, dynamic>> deleteAccount() async {
    return await CustomHttp.delete(
      '/users/me',
      withAuth: true,
    );
  }

}