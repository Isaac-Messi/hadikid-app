import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapMarkerHelper {
  /// Driver marker from [assets/icons/car.png].
  ///
  /// Decodes at a sharp pixel size, then sets a moderate on-map logical size so
  /// Android does not show it tiny (no size) or giant (oversized Size).
  static Future<BitmapDescriptor> vehicleMarkerFromCarPng({
    String carPngAsset = 'assets/icons/car.png',
    double logicalSize = 56,
  }) async {
    try {
      final data = await rootBundle.load(carPngAsset);
      final pixelSize = (logicalSize * 2.5).round().clamp(96, 140);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: pixelSize,
        targetHeight: pixelSize,
      );
      final frame = await codec.getNextFrame();
      final bytes =
          await frame.image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) {
        throw StateError('Failed to encode car marker');
      }
      return BitmapDescriptor.fromBytes(
        bytes.buffer.asUint8List(),
        size: Size(logicalSize, logicalSize),
      );
    } catch (_) {
      try {
        return await BitmapDescriptor.asset(
          ImageConfiguration(
            size: Size(logicalSize, logicalSize),
            devicePixelRatio: 2.5,
          ),
          carPngAsset,
        );
      } catch (_) {
        return BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueAzure,
        );
      }
    }
  }
}
