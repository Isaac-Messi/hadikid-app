import '../core/custom_http.dart';

class ReceivedRatingStats {
  final double average;
  final int total;

  const ReceivedRatingStats({
    this.average = 0,
    this.total = 0,
  });

  String get displayAverage =>
      total == 0 ? '0' : average.toStringAsFixed(1);
}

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

  static ReceivedRatingStats parseReceivedStats(
    Map<String, dynamic> response,
  ) {
    final data = response['data'] as List<dynamic>? ?? [];
    final pagination =
        response['pagination'] as Map<String, dynamic>? ?? {};
    final meta = response['meta'] as Map<String, dynamic>? ?? {};

    final totalRaw = pagination['total'];
    var total = totalRaw is int
        ? totalRaw
        : int.tryParse(totalRaw?.toString() ?? '') ?? data.length;

    final directAvg = meta['averageRating'] ?? meta['avgRating'];
    if (directAvg != null && total > 0) {
      return ReceivedRatingStats(
        average: double.tryParse(directAvg.toString()) ?? 0,
        total: total,
      );
    }

    final dist = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    final breakdown = meta['ratingBreakdown'] as Map<String, dynamic>? ?? {};
    breakdown.forEach((key, value) {
      final star = int.tryParse(key);
      if (star != null && dist.containsKey(star)) {
        dist[star] = (value as num?)?.toInt() ?? 0;
      }
    });

    var weighted = 0;
    var count = 0;
    dist.forEach((star, starCount) {
      weighted += star * starCount;
      count += starCount;
    });

    if (count == 0 && data.isNotEmpty) {
      for (final item in data) {
        if (item is! Map) continue;
        final rating = int.tryParse(item['rating']?.toString() ?? '') ?? 0;
        if (rating > 0) {
          weighted += rating;
          count++;
        }
      }
    }

    if (count == 0) {
      return const ReceivedRatingStats();
    }

    return ReceivedRatingStats(
      average: weighted / count,
      total: total > 0 ? total : count,
    );
  }

  static Future<ReceivedRatingStats> fetchReceivedStats() async {
    final response = await getReceivedRatings(page: 1, limit: 50);
    if (response['success'] != true) {
      return const ReceivedRatingStats();
    }
    return parseReceivedStats(response);
  }
}