enum ChildGradeType {
  kindergarten,
  grade1,
  grade2,
  grade3,
  grade4,
  grade5,
  grade6,
  grade7,
  grade8,
  grade9,
  grade10,
  grade11,
  grade12;

  String get storageValue {
    switch (this) {
      case ChildGradeType.kindergarten:
        return 'Kindergarten';
      case ChildGradeType.grade1:
        return '1st Grade';
      case ChildGradeType.grade2:
        return '2nd Grade';
      case ChildGradeType.grade3:
        return '3rd Grade';
      case ChildGradeType.grade4:
        return '4th Grade';
      case ChildGradeType.grade5:
        return '5th Grade';
      case ChildGradeType.grade6:
        return '6th Grade';
      case ChildGradeType.grade7:
        return '7th Grade';
      case ChildGradeType.grade8:
        return '8th Grade';
      case ChildGradeType.grade9:
        return '9th Grade';
      case ChildGradeType.grade10:
        return '10th Grade';
      case ChildGradeType.grade11:
        return '11th Grade';
      case ChildGradeType.grade12:
        return '12th Grade';
    }
  }

  String localizedLabel(dynamic l10n) {
    switch (this) {
      case ChildGradeType.kindergarten:
        return l10n.gradeOptionKindergarten;
      case ChildGradeType.grade1:
        return l10n.gradeOption1;
      case ChildGradeType.grade2:
        return l10n.gradeOption2;
      case ChildGradeType.grade3:
        return l10n.gradeOption3;
      case ChildGradeType.grade4:
        return l10n.gradeOption4;
      case ChildGradeType.grade5:
        return l10n.gradeOption5;
      case ChildGradeType.grade6:
        return l10n.gradeOption6;
      case ChildGradeType.grade7:
        return l10n.gradeOption7;
      case ChildGradeType.grade8:
        return l10n.gradeOption8;
      case ChildGradeType.grade9:
        return l10n.gradeOption9;
      case ChildGradeType.grade10:
        return l10n.gradeOption10;
      case ChildGradeType.grade11:
        return l10n.gradeOption11;
      case ChildGradeType.grade12:
        return l10n.gradeOption12;
    }
  }

  static ChildGradeType fromStoredValue(String? value) {
    final normalized = value?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) return ChildGradeType.kindergarten;

    for (final grade in ChildGradeType.values) {
      if (grade.storageValue.toLowerCase() == normalized) {
        return grade;
      }
    }

    final turkishMatch = RegExp(r'^(\d{1,2})\.\s*sınıf$').firstMatch(normalized);
    if (turkishMatch != null) {
      final n = int.tryParse(turkishMatch.group(1)!);
      if (n != null && n >= 1 && n <= 12) {
        return ChildGradeType.values[n];
      }
    }

    final numericMatch = RegExp(r'^(\d{1,2})').firstMatch(normalized);
    if (numericMatch != null) {
      final n = int.tryParse(numericMatch.group(1)!);
      if (n != null && n >= 1 && n <= 12) {
        return ChildGradeType.values[n];
      }
    }

    if (normalized.contains('kindergarten') || normalized.contains('anaokulu')) {
      return ChildGradeType.kindergarten;
    }

    return ChildGradeType.kindergarten;
  }
}
