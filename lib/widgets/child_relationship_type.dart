enum ChildRelationshipType {
  mother,
  father,
  grandmother,
  grandfather,
  aunt,
  uncle,
  legalGuardian,
  fosterParent,
  stepmother,
  stepfather,
  godmother,
  godfather,
  sibling,
  cousin,
  greatGrandmother,
  greatGrandfather,
  greatAunt,
  greatUncle,
  halfSibling,
  stepSibling,
  nanny,
  babysitter,
  familyFriend,
  mentor,
  neighbor,
  teacher,
  coach,
  caseworker,
  other;

  /// API / storage value (English, stable).
  String get displayName {
    return name
        .replaceAllMapped(RegExp(r'(?=[A-Z])'), (match) => ' ')
        .replaceFirstMapped(RegExp(r'^\w'), (match) => match[0]!.toUpperCase());
  }

  String localizedLabel(dynamic l10n) {
    switch (this) {
      case ChildRelationshipType.mother:
        return l10n.relationshipMother;
      case ChildRelationshipType.father:
        return l10n.relationshipFather;
      case ChildRelationshipType.grandmother:
        return l10n.relationshipGrandmother;
      case ChildRelationshipType.grandfather:
        return l10n.relationshipGrandfather;
      case ChildRelationshipType.aunt:
        return l10n.relationshipAunt;
      case ChildRelationshipType.uncle:
        return l10n.relationshipUncle;
      case ChildRelationshipType.legalGuardian:
        return l10n.relationshipLegalGuardian;
      case ChildRelationshipType.fosterParent:
        return l10n.relationshipFosterParent;
      case ChildRelationshipType.stepmother:
        return l10n.relationshipStepmother;
      case ChildRelationshipType.stepfather:
        return l10n.relationshipStepfather;
      case ChildRelationshipType.godmother:
        return l10n.relationshipGodmother;
      case ChildRelationshipType.godfather:
        return l10n.relationshipGodfather;
      case ChildRelationshipType.sibling:
        return l10n.relationshipSibling;
      case ChildRelationshipType.cousin:
        return l10n.relationshipCousin;
      case ChildRelationshipType.greatGrandmother:
        return l10n.relationshipGreatGrandmother;
      case ChildRelationshipType.greatGrandfather:
        return l10n.relationshipGreatGrandfather;
      case ChildRelationshipType.greatAunt:
        return l10n.relationshipGreatAunt;
      case ChildRelationshipType.greatUncle:
        return l10n.relationshipGreatUncle;
      case ChildRelationshipType.halfSibling:
        return l10n.relationshipHalfSibling;
      case ChildRelationshipType.stepSibling:
        return l10n.relationshipStepSibling;
      case ChildRelationshipType.nanny:
        return l10n.relationshipNanny;
      case ChildRelationshipType.babysitter:
        return l10n.relationshipBabysitter;
      case ChildRelationshipType.familyFriend:
        return l10n.relationshipFamilyFriend;
      case ChildRelationshipType.mentor:
        return l10n.relationshipMentor;
      case ChildRelationshipType.neighbor:
        return l10n.relationshipNeighbor;
      case ChildRelationshipType.teacher:
        return l10n.relationshipTeacher;
      case ChildRelationshipType.coach:
        return l10n.relationshipCoach;
      case ChildRelationshipType.caseworker:
        return l10n.relationshipCaseworker;
      case ChildRelationshipType.other:
        return l10n.relationshipOther;
    }
  }

  String get value => name.toUpperCase();
}