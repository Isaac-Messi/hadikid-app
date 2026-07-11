class AppCredentials {
  static const String domain = 'https://api.hadikid.com/api/v1';
  static const String socketUrl = 'https://api.hadikid.com';
  static const String onesignalAppId = '85ed2975-9b38-4f18-a4b5-ee80918c80c0';

  /// Native map tiles only (AndroidManifest + iOS AppDelegate).
  /// Restrict in Google Cloud: Android apps → com.hadikid.app + SHA-1.
  static const String googleMapsAndroidKey =
      'AIzaSyDkALL28JElXpKksCStEbTIV2cxAIgLyYg';

  /// HTTP APIs from Dart: Directions, Routes, Places, Geocoding.
  /// Must use Application restrictions = None (API restrictions only).
  /// Android app restrictions block these calls (see API_KEY_ANDROID_APP_BLOCKED).
  static const String googleMapsHttpKey =
      'AIzaSyDkALL28JElXpKksCStEbTIV2cxAIgLyYg';

  @Deprecated('Use googleMapsAndroidKey or googleMapsHttpKey')
  static const String googleMapsApiKey = googleMapsHttpKey;
}
