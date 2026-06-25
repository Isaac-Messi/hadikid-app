import '../models/invited_parent_item.dart';
import 'profile_carpool_invite_helper.dart';

class CarpoolInviteHelper {
  CarpoolInviteHelper._();

  static bool isPending(InvitedParentItem parent) => parent.isPending;

  static List<InvitedParentItem> pendingInvitesForCarpool({
    required List<InvitedParentItem> allInvites,
    required List<int> activeMemberIds,
  }) {
    final activeIds = activeMemberIds.map((id) => id.toString()).toSet();
    final acceptedUserIds = allInvites
        .where((invite) => invite.isLinkedToCarpool)
        .map((invite) => invite.userId?.toString())
        .whereType<String>()
        .toSet();

    return allInvites.where((invite) {
      if (!invite.isPending) return false;

      final userId = invite.userId?.toString();
      if (userId == null || userId.isEmpty) return false;
      if (activeIds.contains(userId)) return true;
      if (acceptedUserIds.contains(userId)) return false;
      return true;
    }).toList();
  }

  static List<InvitedParentItem> pendingOnly(
      List<InvitedParentItem> invites,
      ) =>
      invites.where((e) => e.isPending).toList();

  static List<int> excludedUserIds(List<InvitedParentItem> invites) {
    return invites
        .where((e) => e.shouldExcludeFromContactList)
        .map((e) => int.tryParse(e.userId?.toString() ?? ''))
        .whereType<int>()
        .toList();
  }

  static const _inactiveMemberStatuses = {
    'LEFT',
    'INACTIVE',
    'REMOVED',
    'DECLINED',
    'CANCELLED',
    'WITHDRAWN',
    'REJECTED',
    'REVOKED',
    'DELETED',
    'EXITED',
  };

  static const _pendingMemberStatuses = {
    'PENDING',
    'INVITED',
    'REQUESTED',
  };

  static bool isActiveCarpoolMember(Map<String, dynamic> member) {
    final status = (member['status'] ??
            member['memberStatus'] ??
            member['membershipStatus'] ??
            'ACTIVE')
        .toString()
        .toUpperCase()
        .replaceAll(' ', '_');

    if (_inactiveMemberStatuses.contains(status)) return false;
    if (member['isActive'] == false) return false;
    if (member['isMember'] == false) return false;

    for (final field in ['leftAt', 'removedAt', 'deletedAt']) {
      final value = member[field];
      if (value != null && value.toString().trim().isNotEmpty) return false;
    }

    final user = member['user'];
    if (user is Map) {
      final userStatus = user['status'] ?? user['memberStatus'];
      if (userStatus != null) {
        final normalized =
            userStatus.toString().toUpperCase().replaceAll(' ', '_');
        if (_inactiveMemberStatuses.contains(normalized)) return false;
      }
    }

    return true;
  }

  static bool isJoinedCarpoolMember(Map<String, dynamic> member) {
    if (!isActiveCarpoolMember(member)) return false;

    final status = (member['status'] ??
            member['memberStatus'] ??
            member['membershipStatus'] ??
            'ACTIVE')
        .toString()
        .toUpperCase()
        .replaceAll(' ', '_');

    return !_pendingMemberStatuses.contains(status);
  }

  static List<Map<String, dynamic>> joinedMemberMaps(
    Map<String, dynamic> data,
  ) {
    final members = data['members'] as List<dynamic>? ?? [];
    return members
        .whereType<Map>()
        .map((member) => Map<String, dynamic>.from(member))
        .where(isJoinedCarpoolMember)
        .toList();
  }

  static ({int parents, int children}) joinedMemberStats(
    Map<String, dynamic> data,
  ) {
    final members = joinedMemberMaps(data);
    var children = 0;

    for (final member in members) {
      final memberChildren = member['children'] as List<dynamic>? ?? [];
      children += memberChildren.length;
    }

    return (parents: members.length, children: children);
  }

  static bool userHasJoinedCarpool(
    Map<String, dynamic> carpool,
    String myUserId,
  ) {
    final members = carpool['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      if (member is! Map) continue;
      final memberMap = Map<String, dynamic>.from(member);
      if (!_memberMatchesCurrentUser(memberMap, myUserId)) continue;
      return isJoinedCarpoolMember(memberMap);
    }

    final ownerId = carpool['ownerId']?.toString() ??
        (carpool['owner'] is Map
            ? carpool['owner']['id']?.toString()
            : null);
    return ownerId == myUserId;
  }

  static int countUserJoinedCarpools(
    List<dynamic> carpools,
    String? myUserId,
  ) {
    if (myUserId == null || myUserId.isEmpty) return 0;

    var count = 0;
    for (final item in carpools) {
      if (item is! Map) continue;
      if (userHasJoinedCarpool(Map<String, dynamic>.from(item), myUserId)) {
        count++;
      }
    }
    return count;
  }

  static List<dynamic> extractContactsList(dynamic raw) {
    if (raw is List) return raw;
    if (raw is Map) {
      for (final key in ['data', 'items', 'contacts', 'records']) {
        final nested = raw[key];
        if (nested is List) return nested;
      }
    }
    return const [];
  }

  static int? readFamilyJoinedCarpoolCount(Map<String, dynamic>? familyData) {
    if (familyData == null) return null;

    for (final key in ['joinedCarpoolCount', 'carpoolMembersCount']) {
      final explicit = familyData[key];
      if (explicit != null) {
        if (explicit is int) return explicit;
        final parsed = int.tryParse(explicit.toString());
        if (parsed != null) return parsed;
      }
    }

    return parseJoinedCarpoolCount(familyData);
  }

  static int joinedCarpoolCountFromProfile(Map<String, dynamic> data) {
    final parsed = parseJoinedCarpoolCount(data);
    if (parsed != null) return parsed;

    final childrenCount = resolveChildrenCount(data);
    final fallback = data['carpoolCount'];
    final apiCarpool =
        fallback is int ? fallback : int.tryParse(fallback?.toString() ?? '');
    if (apiCarpool != null &&
        apiCarpool > 0 &&
        apiCarpool != childrenCount) {
      return apiCarpool;
    }

    return 0;
  }

  static int? parseJoinedCarpoolCount(Map<String, dynamic> source) {
    final countMeta = source['_count'];
    if (countMeta is! Map) return null;

    final countMap = Map<String, dynamic>.from(countMeta);
    for (final key in ['carpoolMembers', 'driverCarpools']) {
      final value = countMap[key];
      if (value != null) {
        return value is int ? value : int.tryParse(value.toString()) ?? 0;
      }
    }

    return null;
  }

  static Map<String, dynamic>? contactUserById(
    List<dynamic> contacts,
    int userId,
  ) {
    for (final item in contacts) {
      if (item is! Map) continue;
      final user = item['contactUser'];
      if (user is! Map) continue;
      if (user['id']?.toString() != userId.toString()) continue;
      return Map<String, dynamic>.from(user);
    }
    return null;
  }

  static int? joinedCarpoolCountFromContactsList(
    List<dynamic> contacts,
    int userId,
  ) {
    final user = contactUserById(contacts, userId);
    if (user == null) return null;
    return parseJoinedCarpoolCount(user);
  }

  static int resolveViewedUserJoinedCarpoolCount({
    required String? myUserId,
    required int? targetUserId,
    required Map<String, dynamic> profileData,
    List<dynamic> contacts = const [],
    List<dynamic> myCarpools = const [],
    Map<String, dynamic>? familyData,
  }) {
    final targetId = targetUserId?.toString();

    if (myUserId != null && targetId != null && myUserId == targetId) {
      final profileCount = parseJoinedCarpoolCount(profileData);
      if (profileCount != null) return profileCount;
      return countUserJoinedCarpools(myCarpools, myUserId);
    }

    final profileCount = parseJoinedCarpoolCount(profileData);
    if (profileCount != null) return profileCount;

    for (final source in <Map<String, dynamic>?>[
      familyData,
      if (targetUserId != null) contactUserById(contacts, targetUserId),
    ]) {
      if (source == null) continue;
      final count = parseJoinedCarpoolCount(source);
      if (count != null) return count;
    }

    if (targetId != null) {
      return countUserJoinedCarpools(myCarpools, targetId);
    }

    return 0;
  }

  static List<Map<String, dynamic>> activeMemberMaps(
    Map<String, dynamic> data,
  ) {
    final members = data['members'] as List<dynamic>? ?? [];
    return members
        .whereType<Map>()
        .map((member) => Map<String, dynamic>.from(member))
        .where(isActiveCarpoolMember)
        .toList();
  }

  static List<int> buildExcludedUserIds({
    required List<InvitedParentItem> invitedParents,
    List<int> memberUserIds = const [],
  }) {
    final ids = <int>{...memberUserIds, ...excludedUserIds(invitedParents)};
    return ids.toList();
  }

  static List<int> buildExcludedUserIdsFromCarpool(
    Map<String, dynamic> data, {
    List<InvitedParentItem> additionalPendingInvites = const [],
  }) {
    final activeMemberIds = memberUserIdsFromCarpool(data);
    final allInvites = fromApiInvites(data['invites'] as List<dynamic>? ?? []);
    final ids = <int>{...activeMemberIds};

    final pendingInvites = pendingInvitesForCarpool(
      allInvites: allInvites,
      activeMemberIds: activeMemberIds,
    );

    for (final invite in pendingInvites) {
      final userId = int.tryParse(invite.userId?.toString() ?? '');
      if (userId != null) ids.add(userId);
    }

    for (final invite in additionalPendingInvites) {
      if (!invite.isPending) continue;
      final userId = int.tryParse(invite.userId?.toString() ?? '');
      if (userId != null) ids.add(userId);
    }

    return ids.toList();
  }

  static List<int> memberUserIdsFromCarpool(Map<String, dynamic> data) {
    final ids = <int>{};

    for (final map in activeMemberMaps(data)) {
      final userId = ProfileCarpoolInviteHelper.userIdFrom(map['user']) ??
          ProfileCarpoolInviteHelper.userIdFrom(map['userId']);
      if (userId != null) ids.add(userId);
    }

    return ids.toList();
  }

  static Set<String> linkedInviteUserIds(List<InvitedParentItem> invites) {
    return invites
        .map((invite) => invite.userId?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  static Set<String> currentlyLinkedUserIdStrings({
    required List<InvitedParentItem> pendingInvites,
    required List<int> memberUserIds,
  }) {
    return {
      ...pendingInvites
          .map((invite) => invite.userId?.toString())
          .whereType<String>()
          .where((id) => id.isNotEmpty),
      ...memberUserIds.map((id) => id.toString()),
    };
  }

  static List<InvitedParentItem> mergeInviteState({
    required List<InvitedParentItem> serverInvites,
    required List<InvitedParentItem> localInvites,
    required List<int> memberUserIds,
  }) {
    final serverPending = pendingInvitesForCarpool(
      allInvites: serverInvites,
      activeMemberIds: memberUserIds,
    );
    final linkedIds = currentlyLinkedUserIdStrings(
      pendingInvites: serverPending,
      memberUserIds: memberUserIds,
    );

    final localOnly = localInvites.where((invite) {
      final userId = invite.userId?.toString();
      return userId != null &&
          userId.isNotEmpty &&
          !linkedIds.contains(userId) &&
          invite.isPending;
    }).toList();

    return [...serverPending, ...localOnly];
  }

  static String formatChildrenLabel(int count) {
    return count == 1 ? '1 child' : '$count children';
  }

  static int resolveChildrenCount(Map<String, dynamic> source) {
    final count = source['childrenCount'];
    if (count != null) {
      final parsed =
          count is int ? count : int.tryParse(count.toString()) ?? 0;
      if (parsed > 0) return parsed;
    }

    final children = source['children'];
    if (children is List && children.isNotEmpty) {
      return children.length;
    }

    final countMeta = source['_count'];
    if (countMeta is Map) {
      final nested = countMeta['children'];
      if (nested != null) {
        final parsed =
            nested is int ? nested : int.tryParse(nested.toString()) ?? 0;
        if (parsed > 0) return parsed;
      }
    }

    return 0;
  }

  static List<InvitedParentItem> fromApiInvites(List<dynamic> invites) {
    return invites
        .whereType<Map>()
        .map((invite) => Map<String, dynamic>.from(invite))
        .map((inviteMap) {
      final person = inviteMap['invitee'] as Map<String, dynamic>? ??
          inviteMap['user'] as Map<String, dynamic>? ??
          {};

      var childrenCount = resolveChildrenCount(inviteMap);
      if (childrenCount == 0) {
        childrenCount = resolveChildrenCount(person);
      }

      final userId = inviteMap['inviteeUserId'] ??
          inviteMap['invitedUserId'] ??
          inviteMap['userId'] ??
          person['id'] ??
          person['userId'];

      final name = person['name']?.toString() ??
          inviteMap['inviteeName']?.toString() ??
          inviteMap['name']?.toString() ??
          'Parent';

      final imageUrl = person['profilePicture'] is Map
          ? person['profilePicture']['url']?.toString() ?? ''
          : '';

      return InvitedParentItem(
        userId: userId,
        name: name,
        children: formatChildrenLabel(childrenCount),
        childrenCount: childrenCount,
        imageUrl: imageUrl,
        status: inviteMap['status']?.toString() ?? 'PENDING',
        inviteId: inviteMap['id']?.toString(),
      );
    }).where((invite) => !invite.isInactiveInvite).toList();
  }
  static List<InvitedParentItem> mergeSelectedContacts(
      List<InvitedParentItem> current,
      List<Map<String, dynamic>> selected,
      ) {
    final updated = List<InvitedParentItem>.from(current);

    for (final contact in selected) {
      final item = InvitedParentItem.fromMap(contact);
      final exists = updated.any(
            (p) => p.userId?.toString() == item.userId?.toString(),
      );
      if (!exists) updated.add(item);
    }

    return updated;
  }

  static const _inactiveInviteStatuses = {
    'ACCEPTED',
    'DECLINED',
    'CANCELLED',
    'CANCELED',
    'REJECTED',
    'WITHDRAWN',
    'REVOKED',
    'LEFT',
    'REMOVED',
    'EXPIRED',
  };

  static List<Map<String, dynamic>> extractIncomingInviteRecords(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();
    }

    if (raw is Map) {
      for (final key in ['items', 'invites', 'records', 'results', 'data']) {
        final nested = raw[key];
        if (nested is List) {
          return nested
              .whereType<Map>()
              .map((entry) => Map<String, dynamic>.from(entry))
              .toList();
        }
      }
    }

    return [];
  }

  static String? resolveIncomingCarpoolId(Map<String, dynamic> invite) {
    final fromField = invite['carpoolId'] ?? invite['carpool_id'];
    if (fromField != null && fromField.toString().isNotEmpty) {
      return fromField.toString();
    }

    final carpool = invite['carpool'];
    if (carpool is Map) {
      final nestedId = carpool['id']?.toString();
      if (nestedId != null && nestedId.isNotEmpty) return nestedId;
    }

    if (_looksLikeInviteRecord(invite)) {
      return null;
    }

    final hasCarpoolShape = invite['pickup'] != null ||
        invite['dropoff'] != null ||
        invite['destination'] != null ||
        invite['pickupAddress'] != null;

    if (hasCarpoolShape) {
      final bareId = invite['id']?.toString();
      if (bareId != null && bareId.isNotEmpty) return bareId;
    }

    return null;
  }

  static String? resolveInviteRecordId(Map<String, dynamic> invite) {
    final explicit = invite['inviteId'] ?? invite['invite_id'];
    if (explicit != null && explicit.toString().isNotEmpty) {
      return explicit.toString();
    }

    final topLevelId = invite['id']?.toString();
    if (topLevelId == null || topLevelId.isEmpty) return null;

    final carpoolId = resolveIncomingCarpoolId(invite);
    if (carpoolId != null && carpoolId == topLevelId) {
      return null;
    }

    return topLevelId;
  }

  static bool _looksLikeInviteRecord(Map<String, dynamic> invite) {
    return invite['inviteeUserId'] != null ||
        invite['inviteeId'] != null ||
        invite['invitedUserId'] != null ||
        invite['recipientUserId'] != null ||
        invite['inviterUserId'] != null ||
        invite['inviterId'] != null ||
        invite['invitee'] != null ||
        invite['inviter'] != null ||
        invite['sender'] != null ||
        invite['status'] != null ||
        invite['inviteStatus'] != null;
  }

  static bool isActiveIncomingInvite(Map<String, dynamic> invite) {
    final status = (invite['status'] ??
            invite['inviteStatus'] ??
            invite['membershipStatus'] ??
            'PENDING')
        .toString()
        .toUpperCase()
        .replaceAll(' ', '_');

    return !_inactiveInviteStatuses.contains(status);
  }

  static bool isIncomingInviteForUser(
    Map<String, dynamic> invite,
    String? myUserId,
  ) {
    if (myUserId == null || myUserId.isEmpty) return false;

    final inviteeIds = <String>{};
    for (final value in [
      invite['inviteeUserId'],
      invite['inviteeId'],
      invite['invitedUserId'],
      invite['recipientUserId'],
      if (invite['invitee'] is Map) (invite['invitee'] as Map)['id'],
      if (invite['invitee'] is Map) (invite['invitee'] as Map)['userId'],
    ]) {
      final id = value?.toString();
      if (id != null && id.isNotEmpty) inviteeIds.add(id);
    }

    if (inviteeIds.isNotEmpty) {
      return inviteeIds.contains(myUserId);
    }

    final inviterIds = <String>{};
    for (final value in [
      invite['inviterUserId'],
      invite['inviterId'],
      invite['senderUserId'],
      invite['invitedByUserId'],
      if (invite['inviter'] is Map) (invite['inviter'] as Map)['id'],
      if (invite['sender'] is Map) (invite['sender'] as Map)['id'],
    ]) {
      final id = value?.toString();
      if (id != null && id.isNotEmpty) inviterIds.add(id);
    }

    if (inviterIds.contains(myUserId)) {
      return false;
    }

    final carpool = invite['carpool'];
    if (carpool is Map) {
      final owner = carpool['owner'];
      final ownerId = carpool['ownerId']?.toString() ??
          (owner is Map
              ? owner['id']?.toString() ?? owner['userId']?.toString()
              : null);
      if (ownerId == myUserId) {
        return false;
      }
    }

    return true;
  }

  static String? carpoolIdFromNotificationMetadata(
      Map<String, dynamic> metadata) {
    for (final key in ['carpoolId', 'carpool_id']) {
      final value = metadata[key]?.toString();
      if (value != null && value.isNotEmpty) return value;
    }

    final carpool = metadata['carpool'];
    if (carpool is Map) {
      final id = carpool['id']?.toString();
      if (id != null && id.isNotEmpty) return id;
    }

    return null;
  }

  static bool isCarpoolInviteNotificationType(String type) {
    final normalized =
        type.trim().toUpperCase().replaceAll(RegExp(r'[\s-]'), '_');

    return normalized == 'CARPOOL_REQUEST' ||
        normalized == 'CARPOOL_INVITE' ||
        normalized == 'CARPOOL_INVITATION' ||
        normalized == 'MEMBER_INVITED';
  }

  static bool looksLikeCarpoolInviteText(String title, String message) {
    final text = '$title $message'.toLowerCase();
    if (text.contains('cancel') ||
        text.contains('withdraw') ||
        text.contains('declined') ||
        text.contains('rejected') ||
        text.contains('revoked')) {
      return false;
    }
    return text.contains('carpool') &&
        (text.contains('invit') || text.contains('request'));
  }

  static bool isCarpoolInviteNotification({
    required String type,
    required String title,
    required String message,
    Map<String, dynamic> metadata = const {},
  }) {
    if (isCarpoolInviteNotificationType(type)) return true;
    if (looksLikeCarpoolInviteText(title, message)) return true;
    return carpoolIdFromNotificationMetadata(metadata) != null;
  }

  static List<Map<String, dynamic>> pendingIncomingCarpoolsForUser(
    List<dynamic> carpools,
    String? myUserId,
  ) {
    if (myUserId == null || myUserId.isEmpty) return [];

    final pending = <Map<String, dynamic>>[];
    for (final item in carpools) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if (_isPendingMembershipForUser(map, myUserId)) {
        pending.add(map);
      }
    }
    return pending;
  }

  static bool _isPendingMembershipForUser(
    Map<String, dynamic> carpool,
    String myUserId,
  ) {
    final topStatus = (carpool['myMemberStatus'] ??
            carpool['memberStatus'] ??
            carpool['membershipStatus'] ??
            carpool['inviteStatus'] ??
            carpool['status'])
        ?.toString()
        .toUpperCase()
        .replaceAll(' ', '_');

    if (topStatus == 'PENDING' ||
        topStatus == 'INVITED' ||
        topStatus == 'REQUESTED') {
      return true;
    }

    final members = carpool['members'] as List<dynamic>? ?? [];
    for (final member in members) {
      if (member is! Map) continue;
      final memberMap = Map<String, dynamic>.from(member);
      if (!_memberMatchesCurrentUser(memberMap, myUserId)) continue;

      final memberStatus = (memberMap['status'] ??
              memberMap['memberStatus'] ??
              memberMap['membershipStatus'] ??
              'PENDING')
          .toString()
          .toUpperCase()
          .replaceAll(' ', '_');

      if (memberStatus == 'PENDING' ||
          memberStatus == 'INVITED' ||
          memberStatus == 'REQUESTED') {
        return true;
      }
    }

    return false;
  }

  static bool _memberMatchesCurrentUser(
    Map<String, dynamic> member,
    String myUserId,
  ) {
    if (member['isMe'] == true || member['isCurrentUser'] == true) {
      return true;
    }

    final user = member['user'];
    final memberUserId = member['userId']?.toString() ??
        (user is Map ? user['id']?.toString() : null);

    return memberUserId == myUserId;
  }
}