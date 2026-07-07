import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class HadikidLogo extends StatelessWidget {
  const HadikidLogo({super.key});

  static const double logoWidth = 220;
  static const double aspectRatio = 99 / 323;
  static const String _assetPath = 'assets/images/hadikid_logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      _assetPath,
      width: logoWidth.w,
      fit: BoxFit.contain,
    );
  }
}
