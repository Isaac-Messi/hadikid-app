import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/helpers/carpool_detail_mapper.dart';
import 'package:carpooling/modules/carpools/widgets/user_avatar.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

class CarpoolDetailMembersSection extends StatelessWidget {
  final List<Map<String, dynamic>> members;
  final Set<int> expandedMembers;
  final ValueChanged<int> onToggleMember;

  const CarpoolDetailMembersSection({
    super.key,
    required this.members,
    required this.expandedMembers,
    required this.onToggleMember,
  });

  Widget _verifiedIcon() {
    return SvgPicture.asset(
      'assets/icons/shield_outlined.svg',
      width: 16.sp,
      height: 16.sp,
      colorFilter: const ColorFilter.mode(
        AppColors.primary,
        BlendMode.srcIn,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.32.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icons/carpool_outlined.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF101828),
                  BlendMode.srcIn,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                context.l10n.membersCount(members.length),
                style: AppTextStyles.message,
              ),
            ],
          ),
          SizedBox(height: 16.h),
          if (members.isEmpty)
            Text(
              context.l10n.noMembersFound,
              style: AppTextStyles.school.copyWith(
                color: const Color(0xFF4A5565),
              ),
            )
          else
            ...members.asMap().entries.map((entry) {
              final i = entry.key;
              final m = entry.value;
              final children = (m['children'] as List).cast<String>();
              final isExpanded = expandedMembers.contains(i);
              final isOwner =
                  m['role']?.toString().toUpperCase() == 'OWNER';

              return Padding(
                padding: EdgeInsets.only(
                  bottom: i < members.length - 1 ? 12.h : 0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () => onToggleMember(i),
                      child: Row(
                        children: [
                          UserAvatar(
                            userId: CarpoolDetailMapper.memberUserId(m),
                            imageUrl: m['avatar']?.toString(),
                            fallbackName:
                                m['rawName']?.toString() ?? m['name']?.toString(),
                            radius: 22.r,
                          ),
                          SizedBox(width: 12.w),
                          Text(m['name'], style: AppTextStyles.social),
                          SizedBox(width: 6.w),
                          if (isOwner) _verifiedIcon(),
                          const Spacer(),
                        ],
                      ),
                    ),
                    AnimatedCrossFade(
                      firstChild: const SizedBox.shrink(),
                      secondChild: children.isNotEmpty
                          ? Padding(
                              padding:
                                  EdgeInsets.only(left: 31.68.w, top: 8.h),
                              child: Column(
                                children: children.map((child) {
                                  final childName =
                                      child.split(',').first.trim();
                                  return Padding(
                                    padding: EdgeInsets.only(bottom: 4.h),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 1.5,
                                          height: 24.w,
                                          margin:
                                              EdgeInsets.only(right: 16.w),
                                          color: const Color(0xFFE5E7EB),
                                        ),
                                        Container(
                                          width: 24.w,
                                          height: 24.w,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFE5E7EB),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Center(
                                            child: Text(
                                              childName.isNotEmpty
                                                  ? childName[0].toUpperCase()
                                                  : '?',
                                              style:
                                                  AppTextStyles.school.copyWith(
                                                fontSize: 12.sp,
                                                color: const Color(0xFF4A5565),
                                              ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Text(
                                          child,
                                          style: AppTextStyles.school.copyWith(
                                            color: const Color(0xFF364153),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                            )
                          : const SizedBox.shrink(),
                      crossFadeState: isExpanded
                          ? CrossFadeState.showSecond
                          : CrossFadeState.showFirst,
                      duration: const Duration(milliseconds: 250),
                    ),
                    if (i < members.length - 1)
                      Padding(
                        padding: EdgeInsets.only(top: 12.h),
                        child: Divider(
                          color: Colors.grey.shade300,
                          height: 1.24,
                          thickness: 1,
                        ),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
