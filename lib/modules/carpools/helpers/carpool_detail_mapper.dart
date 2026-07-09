import 'package:carpooling/l10n/app_localizations.dart';

import 'carpool_display_helper.dart';
import 'carpool_invite_helper.dart';

abstract final class CarpoolDetailMapper {
  static bool resolveIsCurrentUserOwner({
    required Map<String, dynamic> data,
    required String? myUserId,
  }) {
    if (myUserId == null) return false;

    final ownerId = data['ownerId']?.toString() ??
        data['owner']?['id']?.toString() ??
        data['user']?['id']?.toString() ??
        data['createdBy']?.toString();

    if (ownerId != null && ownerId == myUserId) return true;

    final members = data['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      final map = member as Map<String, dynamic>;
      final role = map['role']?.toString().toUpperCase() ?? '';
      final userId =
          map['userId']?.toString() ?? map['user']?['id']?.toString();
      if ((role == 'ORGANIZER' || role == 'OWNER') && userId == myUserId) {
        return true;
      }
    }
    return false;
  }

  static bool resolveIsCurrentUserMember({
    required Map<String, dynamic> data,
    required String? myUserId,
  }) {
    if (myUserId == null) return false;
    if (resolveIsCurrentUserOwner(data: data, myUserId: myUserId)) {
      return true;
    }

    for (final map in CarpoolInviteHelper.activeMemberMaps(data)) {
      final user = map['user'] as Map<String, dynamic>? ?? {};
      final userId =
          user['id']?.toString() ?? map['userId']?.toString();
      if (userId == myUserId) return true;
    }
    return false;
  }

  static bool resolveIsCurrentUserDriver({
    required Map<String, dynamic> data,
    required String? myUserId,
  }) {
    final driverId = data['driverId']?.toString();
    if (myUserId != null && driverId != null && driverId == myUserId) {
      return true;
    }

    final members = data['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      final map = member as Map<String, dynamic>;
      final role = map['role']?.toString().toUpperCase();
      final userId =
          map['userId']?.toString() ?? map['user']?['id']?.toString();
      if (role == 'DRIVER' && myUserId != null && userId == myUserId) {
        return true;
      }
    }
    return false;
  }

  static String extractRoundId(Map<String, dynamic> raw) {
    final activeRound = raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;

    if (activeRound != null) {
      final id = activeRound['id']?.toString();
      if (id != null && id.isNotEmpty) return id;
    }

    final rounds = raw['rounds'] as List<dynamic>?;
    if (rounds != null && rounds.isNotEmpty) {
      for (final item in rounds.reversed) {
        if (item is Map<String, dynamic>) {
          final id = item['id']?.toString();
          if (id != null && id.isNotEmpty) return id;
        }
      }
    }

    return raw['roundId']?.toString() ?? '';
  }

  static Map<String, dynamic>? activeRound(Map<String, dynamic> raw) {
    return raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;
  }

  static bool isRoundInProgress(Map<String, dynamic> raw) {
    Map<String, dynamic>? round = activeRound(raw);
    round ??= CarpoolDisplayHelper.resolvePrimaryRound(raw);
    final roundStatus = round?['status']?.toString().toUpperCase();
    final carpoolStatus = raw['status']?.toString().toUpperCase();
    bool looksInProgress(String? status) {
      if (status == null || status.isEmpty) return false;
      if (status == 'IN_PROGRESS') return true;
      if (status == 'TRIP_IN_PROGRESS') return true;
      if (status == 'STARTED') return true;
      if (status == 'ONGOING') return true;
      // Some backends use variations like "INPROGRESS" or include extra tokens.
      if (status.contains('PROGRESS')) return true;
      return false;
    }

    if (looksInProgress(roundStatus) || looksInProgress(carpoolStatus)) {
      return true;
    }

    // Fallback: some APIs only expose progress via rounds list.
    final rounds = raw['rounds'] as List<dynamic>? ?? const [];
    for (final item in rounds) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final status = map['status']?.toString().toUpperCase();
      if (looksInProgress(status)) return true;
    }

    return false;
  }

  static bool shouldOpenTripInProgress(Map<String, dynamic> raw) {
    final round = activeRound(raw);
    if (round == null) return false;

    for (final key in [
      'pickupChecklist',
      'pickup_checklist',
      'dropoffChecklist',
      'dropoff_checklist',
    ]) {
      final list = round[key] as List? ?? [];
      for (final item in list) {
        if (item is! Map) continue;
        final status = item['status']?.toString().toUpperCase();
        if (status == 'PRESENT' || status == 'ABSENT') return true;
      }
    }
    return false;
  }

  static Map<String, dynamic> buildTripNavigationPayload({
    required Map<String, dynamic> view,
    required String? carpoolId,
    required Map<String, dynamic> rawCarpool,
  }) {
    return {
      ...view,
      'carpoolId': carpoolId,
      'roundId': view['roundId']?.toString() ?? extractRoundId(rawCarpool),
      'pickup': view['pickup'] ?? rawCarpool['pickup'],
      'dropoff': view['dropoff'] ?? rawCarpool['dropoff'],
    };
  }

  static String displayName({
    required String? name,
    required dynamic userId,
    required String? myUserId,
  }) {
    if (myUserId != null && userId?.toString() == myUserId) {
      return 'You';
    }
    return name?.toString().isNotEmpty == true ? name.toString() : 'Member';
  }

  static String? extractAvatarUrl(Map<String, dynamic> source) {
    final profilePicture = source['profilePicture'];

    if (profilePicture is Map<String, dynamic>) {
      final url = profilePicture['url']?.toString();
      if (url != null && url.isNotEmpty) return url;
    }

    if (profilePicture is String && profilePicture.isNotEmpty) {
      return profilePicture;
    }

    final direct = source['profilePictureUrl'] ??
        source['avatarUrl'] ??
        source['image'] ??
        source['imageUrl'];
    if (direct != null && direct.toString().isNotEmpty) {
      return direct.toString();
    }
    return null;
  }

  static String resolveDriverName(
    Map<String, dynamic> source, {
    String fallback = 'Driver',
  }) {
    final rawName = source['driver_raw_name']?.toString();
    if (rawName != null && rawName.isNotEmpty) return rawName;

    final driver = source['driver'];
    if (driver is Map) {
      final name = driver['name']?.toString();
      if (name != null && name.isNotEmpty) return name;
    } else if (driver is String && driver.isNotEmpty) {
      if (!driver.startsWith('{')) return driver;
    }

    return fallback;
  }

  static List<Map<String, dynamic>> parseMembers({
    required List<dynamic> members,
    required String? myUserId,
  }) {
    return members
        .whereType<Map>()
        .map((member) => Map<String, dynamic>.from(member))
        .where(CarpoolInviteHelper.isActiveCarpoolMember)
        .map((map) {
      final user = map['user'] as Map<String, dynamic>? ?? {};
      final avatarUrl = extractAvatarUrl(user) ?? extractAvatarUrl(map);

      final children = (map['children'] as List<dynamic>? ?? [])
          .map((child) {
        if (child is Map<String, dynamic>) {
          final name = child['name']?.toString() ?? '';
          final age = child['age'];
          if (age != null) return '$name, $age years';
          return name;
        }
        return child.toString();
      })
          .where((name) => name.isNotEmpty)
          .toList();

      final userId = user['id'] ?? map['userId'];
      final rawName = user['name']?.toString() ?? 'Member';

      return {
        'userId': userId,
        'name': displayName(name: rawName, userId: userId, myUserId: myUserId),
        'rawName': rawName,
        'avatar': avatarUrl,
        'children': children,
        'role': map['role']?.toString() ?? '',
        'info': user['bio']?.toString() ?? 'Community Member',
        'rating': user['rating'] ?? 0,
        'reviews': user['ratingCount'] ?? 0,
      };
    }).toList();
  }

  static Map<String, dynamic>? findDriverMember({
    required Map<String, dynamic> rawCarpool,
    required List<Map<String, dynamic>> members,
    required String? myUserId,
  }) {
    final driverId = rawCarpool['driverId']?.toString();

    if (driverId != null) {
      for (final m in members) {
        if (m['userId']?.toString() == driverId) return m;
      }

      final driverObj = rawCarpool['driver'] as Map<String, dynamic>?;
      if (driverObj != null) {
        return {
          'userId': driverObj['id'],
          'name': displayName(
            name: driverObj['name']?.toString(),
            userId: driverObj['id'],
            myUserId: myUserId,
          ),
          'rawName': driverObj['name']?.toString() ?? 'Driver',
          'avatar': extractAvatarUrl(driverObj),
          'children': <String>[],
          'info': 'Community Member',
          'rating': driverObj['rating'] ?? 0,
          'reviews': driverObj['ratingCount'] ?? 0,
        };
      }
    }

    for (final m in members) {
      if (m['role']?.toString().toUpperCase() == 'DRIVER') return m;
    }
    return null;
  }

  static Map<String, dynamic> buildCarpoolView({
    required Map<String, dynamic> raw,
    required List<Map<String, dynamic>> members,
    required AppLocalizations l10n,
    required String? myUserId,
  }) {
    final pickup = raw['pickup'] as Map<String, dynamic>? ??
        raw['pickupAddress'] as Map<String, dynamic>? ??
        {};
    final dropoff = raw['dropoff'] as Map<String, dynamic>? ??
        raw['dropoffAddress'] as Map<String, dynamic>? ??
        {};
    final driverMember = findDriverMember(
      rawCarpool: raw,
      members: members,
      myUserId: myUserId,
    );
    final statusInfo = CarpoolDisplayHelper.resolveDisplayStatus(raw);
    final roundId = extractRoundId(raw);

    String driver = 'No Driver';
    String? driverAvatar;

    if (driverMember != null) {
      driver = driverMember['name']?.toString() ?? 'Driver';
      driverAvatar = driverMember['avatar']?.toString();
    }

    return {
      'id': raw['id']?.toString() ?? '',
      'carpoolId': raw['id']?.toString() ?? '',
      'roundId': roundId,
      'title': raw['title']?.toString() ?? '',
      'status': statusInfo.label,
      'statusIsActive': statusInfo.isActive,
      'date': CarpoolDisplayHelper.formatScheduleHeader(raw, l10n),
      'from': pickup['addressLine1']?.toString() ?? '',
      'to': dropoff['addressLine1']?.toString() ?? '',
      'notes': raw['notes']?.toString() ?? '',
      'driver': driver,
      'driver_avatar': driverAvatar,
      'driver_user_id': driverMember?['userId'],
      'conversationId': raw['conversationId']?.toString(),
      'pickup': pickup,
      'dropoff': dropoff,
    };
  }

  static bool hasDriver({
    required Map<String, dynamic> rawCarpool,
    required Map<String, dynamic> view,
  }) {
    if (rawCarpool['driverId'] != null) return true;
    return (view['driver'] ?? '').toString().toLowerCase() != 'no driver';
  }

  static int? memberUserId(Map<String, dynamic> member) {
    return int.tryParse(member['userId']?.toString() ?? '');
  }
}
