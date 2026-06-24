class InvitedParentItem {
  final dynamic userId;
  final String name;
  final String children;
  final String imageUrl;
  final String status;
  final String? inviteId;

  const InvitedParentItem({
    required this.userId,
    required this.name,
    required this.children,
    this.imageUrl = '',
    this.status = 'Pending',
    this.inviteId,
  });

  factory InvitedParentItem.fromMap(Map<String, dynamic> map) {
    final childrenLabel = map.containsKey('childrenCount')
        ? _formatChildrenCount(map['childrenCount'])
        : (map['children']?.toString() ?? '0 children');

    return InvitedParentItem(
      userId: map['userId'],
      name: map['name']?.toString() ?? 'Parent',
      children: childrenLabel,
      imageUrl: map['imageUrl']?.toString() ?? '',
      status: map['status']?.toString() ?? 'Pending',
      inviteId: map['inviteId']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'name': name,
    'children': children,
    'imageUrl': imageUrl,
    'status': status,
    if (inviteId != null) 'inviteId': inviteId,
  };

  bool get isInactiveInvite {
    final status = normalizedStatus;
    return status == 'DECLINED' ||
        status == 'CANCELLED' ||
        status == 'REJECTED' ||
        status == 'WITHDRAWN' ||
        status == 'REVOKED' ||
        status == 'EXPIRED' ||
        status == 'LEFT';
  }

  bool get isPending {
    final status = normalizedStatus;
    if (isInactiveInvite || isLinkedToCarpool) return false;
    return status == 'PENDING' ||
        status == 'SENT' ||
        status == 'INVITED' ||
        status.isEmpty;
  }

  String get normalizedStatus =>
      status.toUpperCase().trim().replaceAll(' ', '_');

  bool get isLinkedToCarpool {
    final status = normalizedStatus;
    return status == 'ACCEPTED' ||
        status == 'CONFIRMED' ||
        status == 'APPROVED' ||
        status == 'JOINED' ||
        status == 'ACTIVE' ||
        status == 'MEMBER';
  }

  static String _formatChildrenCount(dynamic count) {
    final parsed =
        count is int ? count : int.tryParse(count?.toString() ?? '') ?? 0;
    return parsed == 1 ? '1 child' : '$parsed children';
  }

  bool get shouldExcludeFromContactList => isPending;
}