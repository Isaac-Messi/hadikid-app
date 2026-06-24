import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import '../helpers/carpool_l10n_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../models/invited_parent_item.dart';

class InvitedParentCard extends StatelessWidget {
  final InvitedParentItem parent;
  final bool isWithdrawing;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const InvitedParentCard({
    super.key,
    required this.parent,
    this.isWithdrawing = false,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    ImageProvider avatarImage;
    if (parent.imageUrl.startsWith('http')) {
      avatarImage = NetworkImage(parent.imageUrl);
    } else {
      avatarImage = const AssetImage('assets/images/avatar.jpg');
    }

    return Container(
      margin: EdgeInsets.only(bottom: 20.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24.r,
                    backgroundColor: const Color(0xFFF3F4F6),
                    backgroundImage: avatarImage,
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          parent.name,
                          style: AppTextStyles.display
                              .copyWith(color: const Color(0xFF101828)),
                        ),
                        Text(
                          parent.childrenLabel(context.l10n),
                          style: AppTextStyles.school
                              .copyWith(color: const Color(0xFF4A5565)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          'assets/icons/pending.svg',
                          width: 20.sp,
                          height: 20.sp,
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          context.l10n.pending,
                          style: AppTextStyles.mark
                              .copyWith(color: const Color(0xFFD08700)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: isWithdrawing ? null : onRemove,
            child: Container(
              width: 32.w,
              height: 32.w,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF3F4F6),
              ),
              child: isWithdrawing
                  ? Padding(
                padding: EdgeInsets.all(6.w),
                child: const CircularProgressIndicator(strokeWidth: 2),
              )
                  : Icon(
                Icons.close,
                size: 16.sp,
                color: const Color(0xFF4A5565),
              ),
            ),
          ),
        ],
      ),
    );
  }
}