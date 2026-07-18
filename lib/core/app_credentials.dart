class AppCredentials {
  /// Local DevTunnel backend (Google Map proxy + app APIs).
  /// Switch back to production when deploying:
  /// `https://api.hadikid.com/api/v1` / `https://api.hadikid.com`
  static const String domain =
      'https://plbck79v-1543.inc1.devtunnels.ms/api/v1';
  static const String socketUrl = 'https://plbck79v-1543.inc1.devtunnels.ms';
  static const String onesignalAppId = '85ed2975-9b38-4f18-a4b5-ee80918c80c0';

  /// Native Android Maps SDK only (map tiles in AndroidManifest).
  static const String googleMapsAndroidKey = 'AIzaSyDkALL28JElXpKksCStEbTIV2cxAIgLyYg';

  /// Kept for compatibility; HTTP Maps calls now go through backend proxy.
  static const String googleMapsHttpKey = googleMapsAndroidKey;

  @Deprecated('Use googleMapsAndroidKey')
  static const String googleMapsApiKey = googleMapsAndroidKey;
}
