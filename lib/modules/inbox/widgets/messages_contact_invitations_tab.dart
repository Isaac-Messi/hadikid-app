import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'messages_scrollable_placeholder.dart';

class MessagesContactInvitationsTab extends StatelessWidget {
  const MessagesContactInvitationsTab({
    super.key,
    required this.isLoading,
    required this.items,
    required this.onRefresh,
    required this.onOpenProfile,
    required this.onCancelOutgoing,
    required this.onRespond,
  });

  final bool isLoading;
  final List<Map<String, dynamic>> items;
  final Future<void> Function() onRefresh;
  final void Function(Map<String, dynamic> item) onOpenProfile;
  final void Function(String requestId) onCancelOutgoing;
  final void Function(String requestId, String status) onRespond;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.primary,
        child: const MessagesScrollablePlaceholder(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.primary,
        child: MessagesScrollablePlaceholder(
          child: Text(
            context.l10n.noContactInvitations,
            style: AppTextStyles.school,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        itemCount: items.length,
        itemBuilder: (_, i) {
          final item = items[i];
          final isPending = item['isPending'] == true;
          final imageUrl = item['image']?.toString() ?? '';

          return GestureDetector(
            onTap: () => onOpenProfile(item),
            behavior: HitTestBehavior.opaque,
            child: Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFFCFCFC),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 32.r,
                        backgroundImage: imageUrl.startsWith('http')
                            ? NetworkImage(imageUrl)
                            : const AssetImage('assets/images/avatar.jpg')
                                as ImageProvider,
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item['name'],
                              style: AppTextStyles.social
                                  .copyWith(color: const Color(0xFF0C0C0C)),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              item['phone'],
                              style: AppTextStyles.hintText
                                  .copyWith(color: const Color(0xFF707070)),
                            ),
                          ],
                        ),
                      ),
                      if (isPending)
                        GestureDetector(
                          onTap: () => onCancelOutgoing(item['id']),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD8D8),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              context.l10n.pending,
                              style: AppTextStyles.pending,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!isPending) ...[
                    SizedBox(height: 12.h),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40.h,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(
                                  color: Color(0xFFF53838),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              onPressed: () =>
                                  onRespond(item['id'], 'DECLINED'),
                              child: Text(
                                context.l10n.delete,
                                style: AppTextStyles.display.copyWith(
                                  color: const Color(0xFFF53838),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: SizedBox(
                            height: 40.h,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              onPressed: () =>
                                  onRespond(item['id'], 'ACCEPTED'),
                              child: Text(
                                context.l10n.confirm,
                                style: AppTextStyles.display
                                    .copyWith(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ).animate().fadeIn(delay: (i * 80).ms, duration: 300.ms);
        },
      ),
    );
  }
}
