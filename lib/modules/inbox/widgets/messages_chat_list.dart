import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'messages_scrollable_placeholder.dart';

class MessagesChatList extends StatelessWidget {
  const MessagesChatList({
    super.key,
    required this.isLoading,
    required this.chats,
    required this.onRefresh,
    required this.onChatTap,
  });

  final bool isLoading;
  final List<Map<String, dynamic>> chats;
  final Future<void> Function() onRefresh;
  final Future<void> Function(Map<String, dynamic> chat) onChatTap;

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

    if (chats.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.primary,
        child: MessagesScrollablePlaceholder(
          child: Text(
            context.l10n.noConversationsYet,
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
        itemCount: chats.length,
        itemBuilder: (_, i) {
          final c = chats[i];
          final hasUnread = (c['unreadCount'] as int) > 0;
          final imageUrl = c['image']?.toString() ?? '';
          final lastImageUrl = c['lastImageUrl']?.toString() ?? '';
          final hasLastImage = lastImageUrl.startsWith('http');

          return GestureDetector(
            onTap: () => onChatTap(c),
            child: Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFCFCFC),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                children: [
                  _ChatListAvatar(
                    imageUrl: imageUrl,
                    name: c['name']?.toString() ?? '',
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          c['name'],
                          style: AppTextStyles.title
                              .copyWith(color: const Color(0xFF101828)),
                        ),
                        SizedBox(height: 4.h),
                        if (hasLastImage)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6.r),
                            child: Image.network(
                              lastImageUrl,
                              width: 40.w,
                              height: 40.h,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Text(
                                context.l10n.chatPhoto,
                                style: AppTextStyles.hintText.copyWith(
                                  color: const Color(0xFF757575),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                        else
                          Text(
                            c['msg'],
                            style: AppTextStyles.hintText.copyWith(
                              color: const Color(0xFF757575),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        c['time'],
                        style: AppTextStyles.hintText.copyWith(
                          color: const Color(0xFF707070),
                        ),
                      ),
                      SizedBox(height: 4.h),
                      if (hasUnread)
                        Container(
                          width: 16.w,
                          height: 16.w,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${c['unreadCount']}',
                            style: AppTextStyles.notice.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        )
                      else
                        SizedBox(height: 20.w),
                    ],
                  ),
                ],
              ),
            ),
          )
              .animate()
              .fadeIn(delay: (i * 60).ms, duration: 300.ms)
              .slideY(begin: 0.1);
        },
      ),
    );
  }
}

class _ChatListAvatar extends StatelessWidget {
  const _ChatListAvatar({
    required this.imageUrl,
    required this.name,
  });

  final String imageUrl;
  final String name;

  @override
  Widget build(BuildContext context) {
    final trimmedName = name.trim();
    final initial =
        trimmedName.isNotEmpty ? trimmedName[0].toUpperCase() : '?';

    if (imageUrl.startsWith('http')) {
      return CircleAvatar(
        radius: 24.r,
        backgroundColor: const Color(0xFFE5E7EB),
        backgroundImage: NetworkImage(imageUrl),
      );
    }

    return Container(
      width: 48.w,
      height: 48.w,
      decoration: const BoxDecoration(
        gradient: AppColors.purplePinkGradient,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: AppTextStyles.displaySmall.copyWith(height: 1.33),
      ),
    );
  }
}
