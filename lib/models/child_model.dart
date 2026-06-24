class ChildModel {
  final String id;
  final String fullName;
  final String schoolName;
  final String grade;
  final String relationship;
  final String? photoPath;
  final String? photoId;
  final String? photoUrl;

  ChildModel({xx
    required this.id,
    required this.fullName,
    required this.schoolName,
    required this.grade,
    required this.relationship,
    this.photoPath,
    this.photoId,
    this.photoUrl,
  });

  factory ChildModel.fromJson(Map<String, dynamic> json) => ChildModel(
    id: json['id'] ?? '',
    fullName: json['name'] ?? '',
    schoolName: json['school']?['name'] ?? '',
    grade: json['grade'] ?? '',
    relationship: json['relationship'] ?? '',
    photoId: json['photoId'],
    photoUrl: json['photo'] != null ? json['photo']['url'] : null,
  );
}