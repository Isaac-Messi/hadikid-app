class LegalDocumentHelper {
  LegalDocumentHelper._();

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]+>');

  static bool isHtml(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    return _htmlTagRegex.hasMatch(value);
  }

  static String readWelcomeTitle(Map<String, dynamic> result) {
    if (result['success'] != true) {
      return '';
    }

    final data = result['data'];

    if (data is Map<String, dynamic>) {
      return data['welcomeTitle']?.toString() ??
          data['title']?.toString() ??
          '';
    }

    return '';
  }

  static String readWelcomeBody(Map<String, dynamic> result) {
    if (result['success'] != true) {
      return '';
    }

    final data = result['data'];

    if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }

    if (data is Map<String, dynamic>) {
      return data['welcomeDescription']?.toString() ??
          data['description']?.toString() ??
          data['content']?.toString() ??
          '';
    }

    return '';
  }
}
