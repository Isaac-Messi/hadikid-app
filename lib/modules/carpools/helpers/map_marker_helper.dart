import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapMarkerHelper {
  static Future<BitmapDescriptor> vehicleMarkerFromCarPng({
    String carPngAsset = 'assets/icons/car.png',
    double size = 48,
  }) async {
    return BitmapDescriptor.asset(
      ImageConfiguration(
        size: Size(size, size),
        devicePixelRatio: 2.5,
      ),
      carPngAsset,
    );
  }
}
