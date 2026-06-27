enum ChildRelationshipType {
  mother,
  father;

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
    }
  }

  String get value => name.toUpperCase();
}