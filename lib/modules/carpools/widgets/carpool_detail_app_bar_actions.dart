import 'package:carpooling/core/l10n_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import '../../../widgets/custom_delete_dialog.dart';

class CarpoolDetailAppBarActions extends StatelessWidget {
  final bool isOwner;
  final bool isSubmitting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onLeave;

  const CarpoolDetailAppBarActions({
    super.key,
    required this.isOwner,
    required this.isSubmitting,
    required this.onEdit,
    required this.onDelete,
    required this.onLeave,
  });

  @override
  Widget build(BuildContext context) {
    if (isOwner) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: GestureDetector(
              onTap: isSubmitting ? null : onEdit,
              child: Container(
                width: 40.w,
                height: 40.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/edit_outlined.svg',
                    width: 20.sp,
                    height: 20.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFF364153),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(right: 24.38.w),
            child: GestureDetector(
              onTap: isSubmitting
                  ? null
                  : () => CustomDeleteDialog.show(
                        context: context,
                        title: context.l10n.deleteCarpool,
                        message: context.l10n.deleteCarpoolConfirm,
                        onConfirm: onDelete,
                      ),
              child: Container(
                width: 40.w,
                height: 40.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE2E2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/icons/delete_outline.svg',
                    width: 20.sp,
                    height: 20.sp,
                    colorFilter: const ColorFilter.mode(
                      Color(0xFFE7000B),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(right: 24.38.w),
      child: GestureDetector(
        onTap: isSubmitting
            ? null
            : () => CustomDeleteDialog.show(
                  context: context,
                  title: context.l10n.leaveCarpool,
                  message: context.l10n.leaveCarpoolConfirm,
                  onConfirm: onLeave,
                ),
        child: Container(
          width: 40.w,
          height: 40.w,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE2E2),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Icon(
              Icons.logout,
              size: 20.sp,
              color: const Color(0xFFE7000B),
            ),
          ),
        ),
      ),
    );
  }
}
