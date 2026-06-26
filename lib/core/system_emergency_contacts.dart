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

/// Update phone values here when the client provides final numbers.
abstract final class SystemEmergencyContacts {
  static const List<SystemEmergencyContact> numbers = [
    SystemEmergencyContact(
      id: SystemEmergencyContactId.universal,
      phone: '112',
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
