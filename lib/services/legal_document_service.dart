import '../core/custom_http.dart';

class LegalDocumentService {
  static Future<Map<String, dynamic>> getCommunityGuidelines() async {
    return await CustomHttp.get(
      '/legal/community-guidelines',
      withAuth: false,
    );
  }
}
