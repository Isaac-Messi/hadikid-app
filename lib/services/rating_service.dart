import '../core/custom_http.dart';

class RatingService {

  /// POST /ratings/user — driver/owner-কে rating দেওয়া
  static Future<Map<String, dynamic>> rateUser({
    required int subjectId,
    required int rating,
    String? comment,
    String? carpoolId,
  }) async {
    return await CustomHttp.post(
      '/ratings/user',
      withAuth: true,
      body: {
        'subjectId': subjectId,
        'rating': rating,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
        if (carpoolId != null && carpoolId.isNotEmpty) 'carpoolId': carpoolId,
      },
    );
  }

  /// GET /ratings/received?page=1&limit=20
  static Future<Map<String, dynamic>> getReceivedRatings({
    int page = 1,
    int limit = 20,
  }) async {
    return await CustomHttp.get(
      '/ratings/received?page=$page&limit=$limit',
      withAuth: true,
    );
  }

  /// GET /ratings/given?page=1&limit=20
  static Future<Map<String, dynamic>> getGivenRatings({
    int page = 1,
    int limit = 20,
  }) async {
    return await CustomHttp.get(
      '/ratings/given?page=$page&limit=$limit',
      withAuth: true,
    );
  }


}