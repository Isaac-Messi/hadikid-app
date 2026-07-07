class ContactModel {
  final String id;
  final int? contactUserId;
  final String? name;
  final String? publicEmail;
  final String? publicPhone;
  final String? profilePictureUrl;
  final String? alias;
  final bool isBlocked;
  final bool blockedByMe;
  final bool canInvite;
  final int childrenCount;
  final int joinedCarpoolCount;
  final double? distanceKm;

  ContactModel({
    required this.id,
    this.contactUserId,
    this.name,
    this.publicEmail,
    this.publicPhone,
    this.profilePictureUrl,
    this.alias,
    this.isBlocked = false,
    this.blockedByMe = false,
    this.canInvite = false,
    this.childrenCount = 0,
    this.joinedCarpoolCount = 0,
    this.distanceKm,
  });

  factory ContactModel.fromJson(Map<String, dynamic> json) {
    final user = json['contactUser'] as Map<String, dynamic>? ?? {};
    return ContactModel(
      id: json['id'] ?? '',
      contactUserId: user['id'],
      name: user['name'],
      publicEmail: user['publicEmail'],
      publicPhone: user['publicPhone'] ?? user['phone'],
      profilePictureUrl: user['profilePicture']?['url'],
      alias: json['alias'],
      isBlocked: json['isBlocked'] ?? false,
      blockedByMe: json['blockedByMe'] ?? false,
      canInvite: json['canInvite'] ?? false,
      childrenCount: _parseChildrenCount(user, json),
      joinedCarpoolCount: _parseJoinedCarpoolCount(user),
      distanceKm: _parseDistanceKm(user, json),
    );
  }

  static double? _parseDistanceKm(
    Map<String, dynamic> user,
    Map<String, dynamic> json,
  ) {
    for (final source in [json, user]) {
      for (final key in ['distanceKm', 'distance_km', 'distance']) {
        final value = source[key];
        if (value == null) continue;
        final parsed = value is num ? value.toDouble() : double.tryParse(value.toString());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static int _parseChildrenCount(
    Map<String, dynamic> user,
    Map<String, dynamic> json,
  ) {
    for (final source in [user, json]) {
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
    }

    return 0;
  }

  static int _parseJoinedCarpoolCount(Map<String, dynamic> user) {
    final countMeta = user['_count'];
    if (countMeta is! Map) return 0;

    for (final key in ['carpoolMembers', 'driverCarpools']) {
      final value = countMeta[key];
      if (value != null) {
        return value is int ? value : int.tryParse(value.toString()) ?? 0;
      }
    }

    return 0;
  }

  String get displayName => alias ?? name ?? 'Unknown';

  String get initials {
    final n = displayName.trim();
    if (n.isEmpty) return '?';
    final parts = n.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return n[0].toUpperCase();
  }
}