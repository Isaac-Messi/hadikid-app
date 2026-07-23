import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapMarkerHelper {
  /// Driver marker from [assets/icons/car.png].
  /// Keep modest — Android maps use decoded pixel size when logical size is ignored.
  static Future<BitmapDescriptor> vehicleMarkerFromCarPng({
    String carPngAsset = 'assets/icons/car.png',
    double size = 72,
  }) async {
    try {
      return await _fromAssetPng(carPngAsset, pixelSize: size.round());
    } catch (_) {
      try {
        return await BitmapDescriptor.asset(
          ImageConfiguration(size: Size(size, size)),
          carPngAsset,
        );
      } catch (_) {
        return BitmapDescriptor.defaultMarkerWithHue(
          BitmapDescriptor.hueAzure,
        );
      }
    }
  }

  /// Slightly larger than the default Google pin.
  static Future<BitmapDescriptor> placePinMarker({
    required Color color,
    double size = 56,
  }) async {
    try {
      return await _paintPin(color: color, size: size);
    } catch (_) {
      return BitmapDescriptor.defaultMarkerWithHue(
        color == const Color(0xFF22C55E)
            ? BitmapDescriptor.hueGreen
            : BitmapDescriptor.hueRed,
      );
    }
  }

  static Future<BitmapDescriptor> _fromAssetPng(
    String assetPath, {
    required int pixelSize,
  }) async {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: pixelSize,
      targetHeight: pixelSize,
    );
    final frame = await codec.getNextFrame();
    final bytes = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) {
      throw StateError('Failed to encode marker');
    }
    // Do not pass a larger logical Size — on Android that can overscale the pin.
    return BitmapDescriptor.fromBytes(bytes.buffer.asUint8List());
  }

  static Future<BitmapDescriptor> _paintPin({
    required Color color,
    required double size,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final w = size;
    final h = size * 1.35;
    final cx = w / 2;
    final cy = w * 0.42;
    final radius = w * 0.34;

    final shadow = Paint()
      ..color = const Color(0x55000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(Offset(cx, cy + 1.5), radius, shadow);

    final pinPath = Path()
      ..moveTo(cx, h - 2)
      ..quadraticBezierTo(cx + radius * 0.15, cy + radius * 0.85, cx + radius, cy)
      ..arcToPoint(
        Offset(cx - radius, cy),
        radius: Radius.circular(radius),
        clockwise: false,
      )
      ..quadraticBezierTo(cx - radius * 0.15, cy + radius * 0.85, cx, h - 2)
      ..close();

    canvas.drawPath(pinPath, Paint()..color = color);
    canvas.drawCircle(Offset(cx, cy), radius * 0.38, Paint()..color = Colors.white);

    final picture = recorder.endRecording();
    final image = await picture.toImage(w.ceil(), h.ceil());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) {
      throw StateError('Failed to encode pin marker');
    }
    return BitmapDescriptor.fromBytes(bytes.buffer.asUint8List());
  }
}
