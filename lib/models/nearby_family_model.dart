class NearbyFamilyModel {
  final int id;
  final String name;
  final String imageUrl;
  final String cityName;
  final num distanceKm;
  final double rating;
  final int ratingCount;
  final int childrenCount;
  final bool isVerified;
  bool sentRequest;
  final int? userId;
  final String schoolName;
  bool isAccepted;
  String? requestId;

  NearbyFamilyModel({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.cityName,
    required this.distanceKm,
    required this.rating,
    required this.ratingCount,
    required this.childrenCount,
    this.isVerified = false,
    this.sentRequest = false,
    this.userId,
    this.schoolName = '',
    this.isAccepted = false,
    this.requestId,
  });

  factory NearbyFamilyModel.fromJson(Map<String, dynamic> json) {
    final pic = json['profilePicture'];
    final loc = json['location'];
    return NearbyFamilyModel(
      id: json['id'],
      name: json['name'] ?? '',
      imageUrl: pic != null ? (pic['url'] ?? '') : '',
      cityName: loc != null ? (loc['city'] ?? '') : '',
      distanceKm: json['distanceKm'] ?? 0,
      rating: double.tryParse(json['rating'].toString()) ?? 0.0,
      ratingCount: json['ratingCount'] ?? 0,
      childrenCount: json['childrenCount'] ?? 0,
      isVerified: (json['isFaceVerified'] == true) || (json['isPhoneVerified'] == true) || (json['isEmailVerified'] == true),
      userId: json['id'],
      schoolName: json['school']?['name'] ?? '',
      sentRequest: json['contactRequestStatus'] == 'SENT_PENDING',
      isAccepted: json['contactRequestStatus'] == 'ACCEPTED',
    );
  }

  String get distanceText => '$distanceKm km away';

  Map<String, dynamic> toMap() => {
    'id': id,
    'userId': userId,
    'image': imageUrl,
    'name': name,
    'info': cityName,
    'school': schoolName,
    'distance': distanceText,
    'childrenCount': childrenCount,
    'rating': rating,
    'reviews': ratingCount,
    'status': 'Invite',
    'verified': isVerified,
    'sentRequest': sentRequest,
    'isAccepted': isAccepted,
    'isFriend': isAccepted,
    'contactRequestStatus': isAccepted
        ? 'ACCEPTED'
        : sentRequest
            ? 'SENT_PENDING'
            : null,
    'requestId': requestId,
  };
}