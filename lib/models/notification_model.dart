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
      type: json['type']?.toString() ?? 'INFO',
      isRead: json['is_read'] == true ||
          json['isRead'] == true ||
          json['is_read'] == 1 ||
          json['isRead'] == 1,
      createdAt: (json['createdAt'] ?? json['created_at'])?.toString() ?? '',
      metadata: metadata,
    );
  }
}