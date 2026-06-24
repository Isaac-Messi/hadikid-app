import '../core/custom_http.dart';

class CarpoolService {
  /// GET getMyCarpools
  static Future<Map<String, dynamic>> getMyCarpools() async {
    return await CustomHttp.get(
      '/carpools',
      withAuth: true,
    );
  }

  /// POST createCarpool
  static Future<Map<String, dynamic>> createCarpool({
    required Map<String, dynamic> body,
  }) async {
    return await CustomHttp.post(
      '/carpools',
      body: body,
      withAuth: true,
    );
  }

  /// PATCH updateCarpool
  static Future<Map<String, dynamic>> updateCarpool({
    required String carpoolId,
    required Map<String, dynamic> body,
  }) async {
    return await CustomHttp.patch(
      '/carpools/$carpoolId',
      body: body,
      withAuth: true,
    );
  }

  /// GET getCarpoolDetailsById
  static Future<Map<String, dynamic>> getCarpoolDetails(String carpoolId) async {
    return await CustomHttp.get(
      '/carpools/$carpoolId',
      withAuth: true,
    );
  }

  /// GET getIncomingInvites
  static Future<Map<String, dynamic>> getIncomingInvites({
    int page = 1,
    int limit = 50,
  }) async {
    return await CustomHttp.get(
      '/carpools/invites?page=$page&limit=$limit',
      withAuth: true,
    );
  }

  /// POST acceptInvite — path uses carpoolId per API contract.
  static Future<Map<String, dynamic>> acceptInvite({
    required String carpoolId,
    required List<String> selectedChildrenIds,
    String? inviteId,
  }) async {
    final childIds = selectedChildrenIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList();

    final body = <String, dynamic>{
      'selectedChildrenIds': childIds,
    };
    if (inviteId != null && inviteId.isNotEmpty) {
      body['inviteId'] = inviteId;
    }

    print('>>> CarpoolService.acceptInvite');
    print('  POST /carpools/invites/$carpoolId/accept');
    print('  body: $body');

    final result = await CustomHttp.post(
      '/carpools/invites/$carpoolId/accept',
      body: body,
      withAuth: true,
    );

    print('>>> CarpoolService.acceptInvite response: $result');
    return result;
  }

  /// DELETE declineInvite — path uses carpoolId per API contract.
  static Future<Map<String, dynamic>> declineInvite(String carpoolId) async {
    return await CustomHttp.delete(
      '/carpools/invites/$carpoolId',
      withAuth: true,
    );
  }

  /// DELETE deleteCarpool
  static Future<Map<String, dynamic>> deleteCarpool(String carpoolId) async {
    return await CustomHttp.delete(
      '/carpools/$carpoolId',
      withAuth: true,
    );
  }

  /// PATCH assignMyselfAsDriver
  static Future<Map<String, dynamic>> assignMyselfAsDriver(
      String carpoolId) async {
    return await CustomHttp.patch(
      '/carpools/$carpoolId/driver',
      body: {},
      withAuth: true,
    );
  }



  /// DELETE resignFromDrivingSeat
  static Future<Map<String, dynamic>> resignFromDrivingSeat(
      String carpoolId) async {
    return await CustomHttp.delete(
      '/carpools/$carpoolId/driver',
      withAuth: true,
    );
  }

  /// GET getOutgoingInvites
  static Future<Map<String, dynamic>> getOutgoingInvites() async {
    return await CustomHttp.get(
      '/carpools/invites/outgoing',
      withAuth: true,
    );
  }

  /// DELETE withdrawInvite
  static Future<Map<String, dynamic>> withdrawInvite(
      String carpoolId,
      String invitedUserId,
      ) async {
    return await CustomHttp.delete(
      '/carpools/invites/$carpoolId/$invitedUserId',
      withAuth: true,
    );
  }

  /// PATCH updateCarpool — invite a user to an existing carpool
  static Future<Map<String, dynamic>> inviteUserToCarpool({
    required String carpoolId,
    required int userId,
  }) async {
    return await CustomHttp.patch(
      '/carpools/$carpoolId',
      body: {'memberIds': [userId]},
      withAuth: true,
    );
  }


  /// DELETE leaveCarpool
  static Future<Map<String, dynamic>> leaveCarpool(String carpoolId) async {
    return await CustomHttp.delete(
      '/carpools/$carpoolId/members/me',
      withAuth: true,
    );
  }


// ─── Round / Trip APIs ───────────────────────────────────────────

  /// POST startRound
  static Future<Map<String, dynamic>> startRound(String roundId) async {
    return await CustomHttp.post(
      '/carpools/rounds/$roundId/start',
      body: {},
      withAuth: true,
    );
  }


  /// PATCH updatePickupChecklist
  /// Body example:
  /// [
  ///   {
  ///     "childId": "46156f71-c033-4978-8107-dc4c8d396743",
  ///     "status": "PRESENT", // PENDING | PRESENT | ABSENT
  ///     "note": "optional"
  ///   }
  /// ]
  static Future<Map<String, dynamic>> updatePickupChecklist({
    required String roundId,
    required List<Map<String, dynamic>> checklist,
  }) async {
    return await CustomHttp.patch(
      '/carpools/rounds/$roundId/pickup-checklist',
      body: checklist,
      withAuth: true,
    );
  }


  /// PATCH updateDropoffChecklist
  static Future<Map<String, dynamic>> updateDropoffChecklist({
    required String roundId,
    required List<Map<String, dynamic>> checklist,
  }) async {
    return await CustomHttp.patch(
      '/carpools/rounds/$roundId/dropoff-checklist',
      body: checklist,
      withAuth: true,
    );
  }

  /// POST completeRound
  static Future<Map<String, dynamic>> completeRound(String roundId) async {
    return await CustomHttp.post(
      '/carpools/rounds/$roundId/complete',
      body: {},
      withAuth: true,
    );
  }

  /// POST updateVehicleLocation
  static Future<Map<String, dynamic>> updateVehicleLocation({
    required String carpoolId,
    required double latitude,
    required double longitude,
  }) async {
    return await CustomHttp.post(
      '/carpools/$carpoolId/vehicle-location',
      body: {
        'latitude': latitude,
        'longitude': longitude,
      },
      withAuth: true,
    );
  }
}
