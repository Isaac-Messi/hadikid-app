import 'package:carpooling/core/l10n_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../../widgets/app_buttons.dart';

class TripMarkArrivedButton extends StatelessWidget {
  const TripMarkArrivedButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return PrimaryButton(
      text: context.l10n.markAsArrived,
      isLoading: isLoading,
      icon: SvgPicture.asset(
        'assets/icons/flag.svg',
        width: 20.sp,
        height: 20.sp,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
      onPressed: onPressed,
    );
  }
}

class TripCompleteButton extends StatelessWidget {
  const TripCompleteButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isLoading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return PrimaryButton(
      text: context.l10n.completeTrip,
      isLoading: isLoading,
      icon: SvgPicture.asset(
        'assets/icons/complete.svg',
        width: 24.sp,
        height: 24.sp,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      ),
      onPressed: onPressed,
    );
  }
}
