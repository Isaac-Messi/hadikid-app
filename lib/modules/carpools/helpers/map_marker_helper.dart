import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapMarkerHelper {
  /// Teal circle + white border + assets/icons/car.svg
  static Future<BitmapDescriptor> vehicleMarkerFromCarSvg({
    double size = 60,
    Color backgroundColor = const Color(0xFF66B2A3),
    double borderWidth = 3,
    String carSvgAsset = 'assets/icons/car.svg',
  }) async {
    final bytes = await _widgetToPngBytes(
      Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: borderWidth)),
        child: Center(
          child: SvgPicture.asset( carSvgAsset, width:44.w, height:44.w,
            colorFilter: const ColorFilter.mode( Colors.white, BlendMode.srcIn)),
        ),
      ),
      logicalSize: Size(size, size),
      pixelRatio: 2.5,
    );

    return BitmapDescriptor.bytes(
      bytes,
      width: size,
      height: size,
    );
  }

  static Future<Uint8List> _widgetToPngBytes(
      Widget widget, {
        required Size logicalSize,
        double pixelRatio = 2.0,
      }) async {
    final repaintBoundary = RenderRepaintBoundary();

    final view = ui.PlatformDispatcher.instance.views.first;
    final renderView = RenderView(
      view: view,
      child: RenderPositionedBox(
        alignment: Alignment.center,
        child: repaintBoundary,
      ),
      configuration: ViewConfiguration(
        physicalConstraints: BoxConstraints.tight(logicalSize),
        logicalConstraints: BoxConstraints.tight(logicalSize),
        devicePixelRatio: pixelRatio,
      ),
    );

    final pipelineOwner = PipelineOwner();
    pipelineOwner.rootNode = renderView;
    renderView.prepareInitialFrame();

    final buildOwner = BuildOwner(focusManager: FocusManager());
    final rootElement = RenderObjectToWidgetAdapter<RenderBox>(
      container: repaintBoundary,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: widget,
      ),
    ).attachToRenderTree(buildOwner);

    buildOwner.buildScope(rootElement);
    buildOwner.finalizeTree();

    pipelineOwner
      ..flushLayout()
      ..flushCompositingBits()
      ..flushPaint();

    // SVG load হতে একটু সময় লাগতে পারে
    await Future.delayed(const Duration(milliseconds: 80));

    pipelineOwner
      ..flushLayout()
      ..flushCompositingBits()
      ..flushPaint();

    final image = await repaintBoundary.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

    if (byteData == null) {
      throw Exception('Failed to convert vehicle marker widget to image');
    }

    return byteData.buffer.asUint8List();
  }
}