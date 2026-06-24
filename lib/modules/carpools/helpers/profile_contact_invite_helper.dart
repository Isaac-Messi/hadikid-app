enum ProfileContactStatus {
  none,
  pending,
  accepted,
}

class ProfileContactInviteHelper {
  ProfileContactInviteHelper._();

  static const _pendingStatuses = {
    'SENT_PENDING',
    'PENDING',
    'RECEIVED_PENDING',
    'INCOMING_PENDING',
    'OUTGOING_PENDING',
    'REQUESTED',
  };

  static ProfileContactStatus statusFromRaw(String? raw) {
    if (raw == null || raw.isEmpty) return ProfileContactStatus.none;

    final normalized = raw.toUpperCase().replaceAll(' ', '_');
    if (normalized == 'ACCEPTED') return ProfileContactStatus.accepted;
    if (_pendingStatuses.contains(normalized)) {
      return ProfileContactStatus.pending;
    }

    return ProfileContactStatus.none;
  }

  static ProfileContactStatus resolve({
    Map<String, dynamic>? profileData,
    Map<String, dynamic>? familyData,
  }) {
    if (profileData != null) {
      if (profileData['isFriend'] == true) {
        return ProfileContactStatus.accepted;
      }

      final fromProfile = statusFromRaw(
        profileData['contactRequestStatus']?.toString(),
      );
      if (fromProfile != ProfileContactStatus.none) return fromProfile;
    }

    if (familyData != null) {
      if (familyData['isAccepted'] == true || familyData['isFriend'] == true) {
        return ProfileContactStatus.accepted;
      }
      if (familyData['sentRequest'] == true) {
        return ProfileContactStatus.pending;
      }

      final fromFamily = statusFromRaw(
        familyData['contactRequestStatus']?.toString(),
      );
      if (fromFamily != ProfileContactStatus.none) return fromFamily;
    }

    return ProfileContactStatus.none;
  }
}
