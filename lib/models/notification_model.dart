class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final String createdAt;
  final Map<String, dynamic> metadata;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.metadata = const {},
  });

  NotificationModel copyWith({bool? isRead}) {
    return NotificationModel(
      id: id,
      title: title,
      message: message,
      type: type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      metadata: metadata,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['metadata'] ?? json['data'] ?? json['payload'];
    Map<String, dynamic> metadata = {};
    if (rawMeta is Map<String, dynamic>) {
      metadata = rawMeta;
    }

    return NotificationModel(
      id: (json['id'] ?? json['_id'])?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      type: (json['type'] ?? json['notificationType'] ?? 'INFO').toString(),
      isRead: _parseIsRead(json),
      createdAt: (json['createdAt'] ?? json['created_at'])?.toString() ?? '',
      metadata: metadata,
    );
  }

  static bool _parseIsRead(Map<String, dynamic> json) {
    final readAt = json['readAt'] ?? json['read_at'];
    if (readAt != null) {
      if (readAt is String) return readAt.trim().isNotEmpty;
      return true;
    }

    final value = json['is_read'] ?? json['isRead'] ?? json['read'];
    if (value == true || value == 1) return true;
    if (value == false || value == 0) return false;
    if (value is String) {
      final normalized = value.toLowerCase().trim();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }
}