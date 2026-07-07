import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HadikidLogo extends StatelessWidget {
  const HadikidLogo({super.key});

  static const double logoWidth = 220;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/hadikid_logo.svg',
      width: logoWidth.w,
    );
  }
}
