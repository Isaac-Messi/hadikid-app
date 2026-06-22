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
  static Future<Map<String, dynamic>> getIncomingInvites() async {
    return await CustomHttp.get(
      '/carpools/invites',
      withAuth: true,
    );
  }

  /// POST acceptInvite
  static Future<Map<String, dynamic>> acceptInvite(String carpoolId) async {
    return await CustomHttp.post(
      '/carpools/invites/$carpoolId/accept',
      body: {},
      withAuth: true,
    );
  }

  /// DELETE declineInvite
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

  /// GET startRound
  static Future<Map<String, dynamic>> startRound(String carpoolId) async {
    return await CustomHttp.get(
      '/carpools/rounds/$carpoolId/start',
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
}