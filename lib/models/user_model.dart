class LocationModel {
  final String? id;
  final String? remarks;
  final double? latitude;
  final double? longitude;
  final String? addressLine1;
  final String? addressLine2;
  final String? country;
  final String? state;
  final String? city;
  final String? zipCode;
  final String? note;

  LocationModel({
    this.id, this.remarks, this.latitude, this.longitude,
    this.addressLine1, this.addressLine2, this.country,
    this.state, this.city, this.zipCode, this.note,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) => LocationModel(
    id: json['id']?.toString(),
    remarks: json['remarks'],
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    addressLine1: json['addressLine1'],
    addressLine2: json['addressLine2'],
    country: json['country'],
    state: json['state'],
    city: json['city'],
    zipCode: json['zipCode'],
    note: json['note'],
  );
}

class TokenModel {
  final String accessToken;
  final String refreshToken;
  final String accessTokenExpiresIn;
  final String refreshTokenExpiresIn;

  TokenModel({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresIn,
    required this.refreshTokenExpiresIn,
  });

  factory TokenModel.fromJson(Map<String, dynamic> json) => TokenModel(
    accessToken: json['accessToken'] ?? '',
    refreshToken: json['refreshToken'] ?? '',
    accessTokenExpiresIn: json['accessTokenExpiresIn'] ?? '',
    refreshTokenExpiresIn: json['refreshTokenExpiresIn'] ?? '',
  );
}

class UserModel {
  final int? id;
  final String? slug;
  final String? name;
  final String? email;
  final String? phone;
  final String? gender;
  final String? dob;
  final String? status;
  final bool? isEmailVerified;
  final bool? isPhoneVerified;
  final bool? isFaceVerified;
  final bool? isOnline;
  final String? rating;
  final int? ratingCount;
  final List<String>? roles;
  final LocationModel? location;
  final TokenModel? tokens;
  final bool? hasChildren;
  final String? publicEmail;
  final String? bio;
  final int? schoolId;

  UserModel({
    this.id, this.slug, this.name, this.email, this.phone,
    this.gender, this.dob, this.status, this.isEmailVerified,
    this.isPhoneVerified, this.isFaceVerified, this.isOnline,
    this.rating, this.ratingCount, this.roles,
    this.location, this.tokens, this.hasChildren,
    this.publicEmail, this.bio, this.schoolId,
  });

  factory UserModel.fromLoginJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final user = data['user'] as Map<String, dynamic>? ?? {};
    final location = user['location'];
    final tokens = data['tokens'];

    return UserModel(
      id: user['id'],
      slug: user['slug'],
      name: user['name'],
      email: user['email'],
      phone: user['phone'],
      gender: user['gender'],
      dob: user['dob'],
      status: user['status'],
      isEmailVerified: user['isEmailVerified'],
      isPhoneVerified: user['isPhoneVerified'],
      isFaceVerified: user['isFaceVerified'],
      isOnline: user['isOnline'],
      rating: user['rating'],
      ratingCount: user['ratingCount'],
      roles: (user['roles'] as List<dynamic>?)
          ?.map((e) => e.toString())
          .toList(),
      location: location != null ? LocationModel.fromJson(location) : null,
      tokens: tokens != null ? TokenModel.fromJson(tokens) : null,
      hasChildren: data['hasChildren'] ?? false,
      publicEmail: user['publicEmail'],
      bio: user['bio'],
      schoolId: user['schoolId'],
    );
  }
}