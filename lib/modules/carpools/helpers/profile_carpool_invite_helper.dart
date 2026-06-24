import 'carpool_invite_helper.dart';

class ProfileCarpoolInviteHelper {
  ProfileCarpoolInviteHelper._();

  static int? userIdFrom(dynamic source) {
    if (source == null) return null;
    if (source is int) return source;
    if (source is Map) {
      return int.tryParse(
        source['id']?.toString() ??
            source['userId']?.toString() ??
            '',
      );
    }
    return int.tryParse(source.toString());
  }

  static bool isUserJoinedMember(Map<String, dynamic> carpool, int targetUserId) {
    final members = carpool['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      if (member is! Map) continue;
      final map = Map<String, dynamic>.from(member);
      final memberId = userIdFrom(map['user']) ?? userIdFrom(map['userId']);
      if (memberId != targetUserId) continue;
      return CarpoolInviteHelper.isJoinedCarpoolMember(map);
    }
    return false;
  }

  static Set<String> pendingInviteCarpoolIds(
    List<dynamic> outgoingInvites,
    int targetUserId,
  ) {
    final ids = <String>{};

    for (final item in outgoingInvites) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);

      final person = map['user'] as Map<String, dynamic>? ??
          map['invitee'] as Map<String, dynamic>? ??
          map['invitedUser'] as Map<String, dynamic>? ??
          {};

      final invitedUserId = userIdFrom(person) ??
          userIdFrom(map['invitedUserId']) ??
          userIdFrom(map['inviteeUserId']);

      if (invitedUserId != targetUserId) continue;

      final carpoolId = map['id']?.toString() ??
          map['carpoolId']?.toString() ??
          map['carpool']?['id']?.toString();

      if (carpoolId != null && carpoolId.isNotEmpty) {
        ids.add(carpoolId);
      }
    }

    return ids;
  }

  static bool isUserLinkedToCarpool(
    Map<String, dynamic> carpool,
    int targetUserId,
    Set<String> pendingInviteCarpoolIds,
  ) {
    final carpoolId = carpool['id']?.toString() ?? '';
    if (carpoolId.isNotEmpty && pendingInviteCarpoolIds.contains(carpoolId)) {
      return true;
    }
    return isUserJoinedMember(carpool, targetUserId);
  }

  static List<Map<String, dynamic>> filterInvitableCarpools({
    required List<dynamic> carpools,
    required int targetUserId,
    required List<dynamic> outgoingInvites,
  }) {
    final pendingIds = pendingInviteCarpoolIds(outgoingInvites, targetUserId);

    return carpools
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((carpool) => !isUserLinkedToCarpool(carpool, targetUserId, pendingIds))
        .map(mapCarpoolForPicker)
        .toList();
  }

  static Map<String, dynamic> mapCarpoolForPicker(Map<String, dynamic> item) {
    final pickup = item['pickup'] as Map<String, dynamic>? ?? {};
    final dropoff = item['dropoff'] as Map<String, dynamic>? ??
        item['destination'] as Map<String, dynamic>? ??
        {};
    final repeatRule = item['repeatRule'] as Map<String, dynamic>? ?? {};

    var date = item['date']?.toString() ?? '';
    final startDate = repeatRule['startDate']?.toString() ?? '';
    final timeOfDay = repeatRule['timeOfDay']?.toString() ?? '';
    if (date.isEmpty && (startDate.isNotEmpty || timeOfDay.isNotEmpty)) {
      date = [startDate, timeOfDay].where((v) => v.isNotEmpty).join(' • ');
    }
    if (date.isEmpty) date = 'Date TBD';

    return {
      'id': item['id']?.toString() ?? '',
      'title': item['title']?.toString() ?? 'Carpool',
      'date': date,
      'from': pickup['addressLine1']?.toString() ?? '',
      'to': dropoff['addressLine1']?.toString() ?? '',
    };
  }
}
