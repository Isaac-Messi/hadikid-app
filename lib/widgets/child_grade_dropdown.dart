import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'child_grade_type.dart';

class ChildGradeDropdown extends StatelessWidget {
  final ChildGradeType value;
  final ValueChanged<ChildGradeType> onChanged;

  const ChildGradeDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFD1D5DC)),
        borderRadius: BorderRadius.circular(14.r),
      ),
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: [
          SvgPicture.asset(
            'assets/icons/school_outlined.svg',
            width: 20.sp,
            height: 20.sp,
            colorFilter: const ColorFilter.mode(AppColors.muted, BlendMode.srcIn),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ChildGradeType>(
                isExpanded: true,
                value: value,
                icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF99A1AF)),
                style: AppTextStyles.dropHitText,
                borderRadius: BorderRadius.circular(14.r),
                items: ChildGradeType.values.map((grade) {
                  return DropdownMenuItem<ChildGradeType>(
                    value: grade,
                    child: Text(
                      grade.localizedLabel(context.l10n),
                      style: AppTextStyles.dropHitText.copyWith(color: AppColors.heading),
                    ),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v != null) onChanged(v);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
