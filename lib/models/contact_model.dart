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
    );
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