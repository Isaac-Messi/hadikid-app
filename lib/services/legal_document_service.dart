import '../core/custom_http.dart';

class LegalDocumentService {
  /// GET getPrivacyPolicy
  static Future<Map<String, dynamic>> getPrivacyPolicy() async {
    return await CustomHttp.get(
      '/legal/privacy-policy',
      withAuth: false,
    );
  }

  /// GET term-and-condition
  static Future<Map<String, dynamic>> getTermsAndConditions() async {
    return await CustomHttp.get(
      '/legal/term-and-condition',
      withAuth: false,
    );
  }

  /// GET getCommunityGuidelines
  static Future<Map<String, dynamic>> getCommunityGuidelines() async {
    return await CustomHttp.get(
      '/legal/community-guidelines',
      withAuth: false,
    );
  }
}