class LegalDocumentHelper {
  LegalDocumentHelper._();

  static final RegExp _htmlTagRegex = RegExp(r'<[^>]+>');

  /// Returns true if content contains HTML tags
  static bool isHtml(String? value) {
    if (value == null || value.trim().isEmpty) return false;
    return _htmlTagRegex.hasMatch(value);
  }

  /// API returns:
  /// { "success": true, "data": "plain text string" }
  /// OR
  /// { "success": true, "data": { "sections": [...] } }
  static List<Map<String, String>> parseSections(
      Map<String, dynamic> result,
      ) {
    if (result['success'] != true) return [];

    final data = result['data'];

    // Case 1: data is plain string (your current API)
    if (data is String && data.trim().isNotEmpty) {
      return [
        {
          'heading': '',
          'body': data.trim(),
        },
      ];
    }

    // Case 2: data is object with sections
    if (data is Map<String, dynamic>) {
      final sections = data['sections'];
      if (sections is List) {
        return sections.map<Map<String, String>>((item) {
          final map = item as Map<String, dynamic>;
          return {
            'heading': map['heading']?.toString() ??
                map['title']?.toString() ??
                '',
            'body': map['body']?.toString() ??
                map['content']?.toString() ??
                map['description']?.toString() ??
                '',
          };
        }).where((s) => s['heading']!.isNotEmpty || s['body']!.isNotEmpty).toList();
      }

      // Case 3: data is object with content field
      final content = data['content']?.toString() ?? '';
      if (content.isNotEmpty) {
        return [
          {
            'heading': data['title']?.toString() ?? '',
            'body': content,
          },
        ];
      }
    }

    return [];
  }

  static String readWelcomeTitle(Map<String, dynamic> result) {
    if (result['success'] != true) {
      return 'Welcome to Our\nCommunity!';
    }

    final data = result['data'];

    if (data is Map<String, dynamic>) {
      return data['welcomeTitle']?.toString() ??
          data['title']?.toString() ??
          'Welcome to Our\nCommunity!';
    }

    return 'Welcome to Our\nCommunity!';
  }

  static String readWelcomeBody(Map<String, dynamic> result) {
    if (result['success'] != true) {
      return 'Our carpool community is built on trust, respect, and safety. '
          'These guidelines help create a positive experience for all parents and children.';
    }

    final data = result['data'];

    // API string হলে সেটাই welcome body
    if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }

    if (data is Map<String, dynamic>) {
      return data['welcomeDescription']?.toString() ??
          data['description']?.toString() ??
          data['content']?.toString() ??
          'Our carpool community is built on trust, respect, and safety. '
              'These guidelines help create a positive experience for all parents and children.';
    }

    return 'Our carpool community is built on trust, respect, and safety. '
        'These guidelines help create a positive experience for all parents and children.';
  }

  /// Optional: plain string data read করার জন্য
  static String readPlainContent(Map<String, dynamic> result) {
    if (result['success'] != true) return '';

    final data = result['data'];
    if (data is String) return data.trim();

    if (data is Map<String, dynamic>) {
      return data['content']?.toString().trim() ?? '';
    }

    return '';
  }

  /// Read raw HTML/string content from API
  static String readHtmlContent(Map<String, dynamic> result) {
    if (result['success'] != true) return '';

    final data = result['data'];

    if (data is String) return data.trim();

    if (data is Map<String, dynamic>) {
      return data['content']?.toString().trim() ??
          data['html']?.toString().trim() ??
          data['body']?.toString().trim() ??
          '';
    }

    return '';
  }
}