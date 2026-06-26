import '../core/custom_http.dart';
import '../models/nearby_family_model.dart';

class NearbyFamiliesService {
  static Future<Map<String, dynamic>> getNearbyFamilies({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    String endpoint = '/contacts/nearby?page=$page&limit=$limit';
    if (search != null && search.isNotEmpty) {
      endpoint += '&search=${Uri.encodeComponent(search)}';
    }
    final result = await CustomHttp.get(endpoint, withAuth: true);
    return result;
  }

  static List<NearbyFamilyModel> parseList(List data) {
    return data.map((e) => NearbyFamilyModel.fromJson(e)).toList();
  }
}