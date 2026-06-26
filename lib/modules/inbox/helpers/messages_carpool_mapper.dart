import 'package:carpooling/l10n/app_localizations.dart';

import '../../carpools/helpers/carpool_invite_helper.dart';

abstract final class MessagesCarpoolMapper {
  static String formatAddress(Map<String, dynamic> location) {
    final parts = [
      location['addressLine1'],
      location['addressLine2'],
      location['city'],
      location['state'],
      location['zipCode'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).toList();
    return parts.join(', ');
  }

  static String formatDistance(AppLocalizations l10n, dynamic distanceKm) {
    if (distanceKm == null) return l10n.zeroKm;
    if (distanceKm is num) {
      final value = distanceKm % 1 == 0
          ? distanceKm.toInt().toString()
          : distanceKm.toString();
      return l10n.distanceKmFormat(value);
    }
    return l10n.distanceKmFormat(distanceKm.toString());
  }

  static Map<String, dynamic> mapIncomingCarpoolInvite(
    Map<String, dynamic> invite, {
    required String defaultCarpoolName,
    required AppLocalizations l10n,
  }) {
    final carpool = invite['carpool'] is Map
        ? Map<String, dynamic>.from(invite['carpool'] as Map)
        : <String, dynamic>{};
    final pickup = carpool['pickup'] is Map
        ? Map<String, dynamic>.from(carpool['pickup'] as Map)
        : invite['pickup'] is Map
            ? Map<String, dynamic>.from(invite['pickup'] as Map)
            : <String, dynamic>{};
    final owner = carpool['owner'] is Map
        ? Map<String, dynamic>.from(carpool['owner'] as Map)
        : invite['inviter'] is Map
            ? Map<String, dynamic>.from(invite['inviter'] as Map)
            : invite['sender'] is Map
                ? Map<String, dynamic>.from(invite['sender'] as Map)
                : invite['user'] is Map
                    ? Map<String, dynamic>.from(invite['user'] as Map)
                    : <String, dynamic>{};
    final imageUrl = owner['profilePicture'] is Map
        ? owner['profilePicture']['url']?.toString() ?? ''
        : owner['profilePictureUrl']?.toString() ?? '';

    final inviteId = CarpoolInviteHelper.resolveInviteRecordId(invite) ?? '';
    final carpoolId = CarpoolInviteHelper.resolveIncomingCarpoolId(invite) ?? '';

    return {
      'id': inviteId.isNotEmpty ? inviteId : carpoolId,
      'inviteId': inviteId,
      'carpoolId': carpoolId,
      'userId': owner['id'] ?? owner['userId'],
      'name': carpool['title']?.toString() ??
          owner['name']?.toString() ??
          invite['title']?.toString() ??
          defaultCarpoolName,
      'address': formatAddress(pickup),
      'distance': formatDistance(
        l10n,
        invite['distanceKm'] ?? carpool['distanceKm'],
      ),
      'image': imageUrl,
      'isPending': false,
    };
  }

  static Map<String, dynamic>? mapOutgoingCarpoolInvite(
    Map<String, dynamic> carpool, {
    required String unknownName,
    required AppLocalizations l10n,
  }) {
    final carpoolId = carpool['id']?.toString() ?? '';
    if (carpoolId.isEmpty) return null;

    final person = carpool['user'] as Map<String, dynamic>? ??
        carpool['invitee'] as Map<String, dynamic>? ??
        {};

    final invitedUserId = person['id']?.toString() ?? '';
    if (invitedUserId.isEmpty) return null;

    final pickup = carpool['pickup'] as Map<String, dynamic>? ?? {};
    final imageUrl = person['profilePicture'] is Map
        ? person['profilePicture']['url']?.toString() ?? ''
        : '';

    return {
      'carpoolId': carpoolId,
      'invitedUserId': invitedUserId,
      'userId': person['id'],
      'name': person['name']?.toString() ?? unknownName,
      'address': formatAddress(pickup),
      'distance': formatDistance(l10n, carpool['distanceKm']),
      'image': imageUrl,
      'isPending': true,
    };
  }
}
