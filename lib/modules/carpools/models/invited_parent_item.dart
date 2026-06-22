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
    return InvitedParentItem(
      userId: map['userId'],
      name: map['name']?.toString() ?? 'Parent',
      children: map['children']?.toString() ?? '0 children',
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

  bool get isPending => status.toUpperCase() == 'PENDING';

  bool get shouldExcludeFromContactList {
    final s = status.toUpperCase();
    return s == 'PENDING' || s == 'ACCEPTED' || s == 'CONFIRMED';
  }
}