import '../models/invited_parent_item.dart';

class CarpoolInviteHelper {
  CarpoolInviteHelper._();

  static bool isPending(InvitedParentItem parent) => parent.isPending;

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

  static List<InvitedParentItem> fromApiInvites(List<dynamic> invites) {
    return invites.map((invite) {
      final inviteMap = invite as Map<String, dynamic>;

      final person = inviteMap['invitee'] as Map<String, dynamic>? ??
          inviteMap['user'] as Map<String, dynamic>? ??
          {};

      final childrenCount =
          inviteMap['childrenCount'] ?? person['childrenCount'] ?? 0;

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
        children: childrenCount == 1 ? '1 child' : '$childrenCount children',
        imageUrl: imageUrl,
        status: inviteMap['status']?.toString() ?? 'PENDING',
        inviteId: inviteMap['id']?.toString(),
      );
    }).toList();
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
}