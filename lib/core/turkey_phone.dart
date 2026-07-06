class TurkeyPhone {
  TurkeyPhone._();

  static const String code = '+90';
  static const String flag = '🇹🇷';

  static String formatDigits(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    final normalized =
        digits.startsWith('0') && digits.length > 1 ? digits.substring(1) : digits;
    return '$code $normalized';
  }

  static bool isValidDigits(String? value) {
    if (value == null || value.isEmpty) return false;
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final normalized =
        digits.startsWith('0') && digits.length > 1 ? digits.substring(1) : digits;
    return normalized.length == 10 && normalized.startsWith('5');
  }
}
