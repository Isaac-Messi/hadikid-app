import '../l10n/app_localizations.dart';

enum SystemEmergencyContactId {
  universal,
  police,
  fire,
  ambulance,
  admin,
}

class SystemEmergencyContact {
  final SystemEmergencyContactId id;
  final String phone;

  const SystemEmergencyContact({
    required this.id,
    required this.phone,
  });
}

/// Hardcoded system emergency numbers.
/// Update phone values here when the client provides final numbers.
abstract final class SystemEmergencyContacts {
  static const List<SystemEmergencyContact> numbers = [
    SystemEmergencyContact(
      id: SystemEmergencyContactId.universal,
      phone: '112',
    ),
    SystemEmergencyContact(
      id: SystemEmergencyContactId.police,
      phone: '997',
    ),
    SystemEmergencyContact(
      id: SystemEmergencyContactId.fire,
      phone: '998',
    ),
    SystemEmergencyContact(
      id: SystemEmergencyContactId.ambulance,
      phone: '999',
    ),
    SystemEmergencyContact(
      id: SystemEmergencyContactId.admin,
      phone: '+48111222333',
    ),
  ];
}

extension SystemEmergencyContactLabel on SystemEmergencyContactId {
  String label(AppLocalizations l10n) {
    switch (this) {
      case SystemEmergencyContactId.universal:
        return l10n.emergencyUniversal;
      case SystemEmergencyContactId.police:
        return l10n.emergencyPolice;
      case SystemEmergencyContactId.fire:
        return l10n.emergencyFire;
      case SystemEmergencyContactId.ambulance:
        return l10n.emergencyAmbulance;
      case SystemEmergencyContactId.admin:
        return l10n.emergencyAdmin;
    }
  }
}
