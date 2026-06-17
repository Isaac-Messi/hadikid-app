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

  // ইউজার ইন্টারফেসে দেখানোর জন্য সুন্দর ফরম্যাট
  String get displayName {
    return name
        .replaceAllMapped(RegExp(r'(?=[A-Z])'), (match) => ' ')
        .replaceFirstMapped(RegExp(r'^\w'), (match) => match[0]!.toUpperCase());
  }

  // API বা ডাটাবেসে পাঠানোর জন্য ভ্যালু
  String get value => name.toUpperCase();
}