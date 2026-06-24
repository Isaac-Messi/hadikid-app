import 'package:carpooling/core/l10n_extension.dart';

import '../helpers/carpool_l10n_helper.dart';
class InvitedParentItem {
  final dynamic userId;
  final String name;
  final String children;
  final int? childrenCount;
  final String imageUrl;
  final String status;
  final String? inviteId;

  const InvitedParentItem({
    required this.userId,
    required this.name,
    required this.children,
    this.childrenCount,
    this.imageUrl = '',
    this.status = 'Pending',
    this.inviteId,
  });

  String childrenLabel(AppLocalizations l10n) {
    if (childrenCount != null) {
      return CarpoolL10nHelper.formatChildrenLabel(l10n, childrenCount!);
    }
    return children;
  }

  factory InvitedParentItem.fromMap(Map<String, dynamic> map) {
    final parsedCount = map.containsKey('childrenCount')
        ? _parseChildrenCount(map['childrenCount'])
        : null;
    final childrenLabel = parsedCount != null
        ? _formatChildrenCount(parsedCount)
        : (map['children']?.toString() ?? '0 children');

    return InvitedParentItem(
      userId: map['userId'],
      name: map['name']?.toString() ?? 'Parent',
      children: childrenLabel,
      childrenCount: parsedCount,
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

  static int _parseChildrenCount(dynamic count) {
    return count is int ? count : int.tryParse(count?.toString() ?? '') ?? 0;
  }

  static String _formatChildrenCount(int count) {
    return count == 1 ? '1 child' : '$count children';
  }

  bool get shouldExcludeFromContactList => isPending;
}