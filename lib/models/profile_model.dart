class ProfileModel {
  final int? id;
  final String? name;
  final String? email;
  final String? phone;
  final String? bio;
  final String? schoolName;
  final String? emergencyPhone;
  final String? profilePictureId;
  final String? profilePictureUrl;
  final String? rating;
  final int? ratingCount;
  final bool? isEmailVerified;
  final bool? isPhoneVerified;
  final bool? isFaceVerified;
  final LocationInfo? location;
  final int? carpoolCount;

  ProfileModel({
    this.id, this.name, this.email, this.phone, this.bio, this.schoolName,
    this.emergencyPhone, this.profilePictureId, this.profilePictureUrl,
    this.rating, this.ratingCount, this.isEmailVerified,
    this.isPhoneVerified, this.isFaceVerified, this.location,this.carpoolCount,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? json;
    return ProfileModel(
      id: data['id'],
      name: data['name'],
      email: data['publicEmail'] ?? data['email'],
      phone: data['phone'],
      bio: data['bio'],
      schoolName: data['school']?['name'],
      emergencyPhone: data['emergencyPhone'],
      profilePictureId: data['profilePictureId'],
      profilePictureUrl: data['profilePicture']?['url'],
      rating: data['rating']?.toString(),
      ratingCount: data['ratingCount'],
      isEmailVerified: data['isEmailVerified'],
      isPhoneVerified: data['isPhoneVerified'],
      isFaceVerified: data['isFaceVerified'],
      location: data['location'] != null ? LocationInfo.fromJson(data['location'])  : null,
      carpoolCount: _readJoinedCarpoolCount(data),
    );
  }

  static int? _readJoinedCarpoolCount(Map<String, dynamic> data) {
    final count = data['_count'] as Map<String, dynamic>?;
    for (final key in ['carpoolMembers', 'driverCarpools']) {
      final fromCount = count?[key];
      if (fromCount != null) {
        return fromCount is int
            ? fromCount
            : int.tryParse(fromCount.toString());
      }
    }

    final fallback = data['carpoolCount'];
    if (fallback is int) return fallback;
    return int.tryParse(fallback?.toString() ?? '');
  }
}

class LocationInfo {
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? country;
  final String? zipCode;
  final double? latitude;
  final double? longitude;
  final String? note;

  LocationInfo({
    this.addressLine1, this.addressLine2, this.city, this.state,
    this.country, this.zipCode, this.latitude, this.longitude, this.note,
  });

  factory LocationInfo.fromJson(Map<String, dynamic> json) => LocationInfo(
    addressLine1: json['addressLine1'],
    addressLine2: json['addressLine2'],
    city: json['city'],
    state: json['state'],
    country: json['country'],
    zipCode: json['zipCode'],
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    note: json['note'],
  );

  String get displayAddress {
    final parts = <String>[];
    void add(String? value) {
      if (value == null || value.trim().isEmpty) return;
      final trimmed = value.trim();
      if (parts.any((part) => part.toLowerCase() == trimmed.toLowerCase())) {
        return;
      }
      parts.add(trimmed);
    }

    add(addressLine1);
    add(addressLine2);
    add(city);
    add(state);
    add(country);
    return parts.join(', ');
  }

  Map<String, dynamic> toJson() => {
    if (addressLine1 != null) 'addressLine1': addressLine1,
    if (addressLine2 != null) 'addressLine2': addressLine2,
    if (city != null) 'city': city,
    if (state != null) 'state': state,
    if (country != null) 'country': country,
    if (zipCode != null) 'zipCode': zipCode,
    if (latitude != null) 'latitude': latitude,
    if (longitude != null) 'longitude': longitude,
    if (note != null) 'note': note,
  };
}