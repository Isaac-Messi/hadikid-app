import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';

Future<void> configureGoogleMaps() async {
  if (kIsWeb || !Platform.isAndroid) return;

  final implementation = GoogleMapsFlutterPlatform.instance;
  if (implementation is! GoogleMapsFlutterAndroid) return;

  // Realme/Oppo and some other devices show a blank map without this.
  implementation.useAndroidViewSurface = true;
}
