import 'dart:io';

import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

import '../helpers/chat_message_mapper.dart';

class ChatMessageBubble extends StatelessWidget {
  const ChatMessageBubble({
    super.key,
    required this.message,
    required this.onImageTap,
  });

  final Map<String, dynamic> message;
  final void Function({String? networkUrl, String? localPath}) onImageTap;

  @override
  Widget build(BuildContext context) {
    final isMe = message['isMe'] as bool;
    final isRead = message['isRead'] as bool? ?? false;
    final isDelivered = message['isDelivered'] as bool? ?? false;
    final showDoubleTick = isDelivered || isRead;
    final msgText = message['msg'].toString();
    final hasText = msgText.trim().isNotEmpty;
    final isEmoji = hasText && ChatMessageMapper.isOnlyEmoji(msgText);

    final imageUrl = message['imageUrl']?.toString();
    final hasLocalImage = message['imagePath'] != null;
    final hasNetworkImage =
        imageUrl != null && imageUrl.startsWith('http');
    final hasImage = hasLocalImage || hasNetworkImage;

    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            _SenderAvatar(message: message),
            SizedBox(width: 8.w),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMe)
                  Padding(
                    padding: EdgeInsets.only(bottom: 4.h),
                    child: Text(
                      message['sender'].toString(),
                      style: AppTextStyles.time
                          .copyWith(color: const Color(0xFF4A5565)),
                    ),
                  ),
                if (hasImage)
                  GestureDetector(
                    onTap: () => onImageTap(
                      networkUrl: hasNetworkImage ? imageUrl : null,
                      localPath:
                          hasLocalImage ? message['imagePath']?.toString() : null,
                    ),
                    child: Container(
                      margin: EdgeInsets.only(bottom: hasText ? 4.h : 0),
                      width: 200.w,
                      height: 200.h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16.r),
                        image: DecorationImage(
                          image: hasLocalImage
                              ? FileImage(File(message['imagePath']))
                              : NetworkImage(imageUrl!) as ImageProvider,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                if (hasText) ...[
                  if (isEmoji && !hasImage)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 4.h),
                      child: Text(msgText, style: TextStyle(fontSize: 40.sp)),
                    )
                  else
                    Container(
                      constraints: BoxConstraints(maxWidth: 0.65.sw),
                      padding: EdgeInsets.fromLTRB(
                        16.25.w,
                        12.19.h,
                        12.w,
                        12.19.h,
                      ),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(16.26.r),
                        boxShadow: AppColors.cardShadow,
                      ),
                      child: Text(
                        msgText,
                        style: AppTextStyles.school.copyWith(
                          color: isMe ? Colors.white : const Color(0xFF101828),
                        ),
                      ),
                    ),
                ],
                Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        message['time'].toString(),
                        style: AppTextStyles.time
                            .copyWith(color: const Color(0xFF6A7282)),
                      ),
                      if (isMe) ...[
                        SizedBox(width: 4.w),
                        SvgPicture.asset(
                          showDoubleTick
                              ? 'assets/icons/double_tick.svg'
                              : 'assets/icons/signle_tick.svg',
                          width: 12.sp,
                          height: 12.sp,
                          colorFilter: ColorFilter.mode(
                            isRead
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF99A1AF),
                            BlendMode.srcIn,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SenderAvatar extends StatelessWidget {
  const _SenderAvatar({required this.message});

  final Map<String, dynamic> message;

  @override
  Widget build(BuildContext context) {
    final imageUrl = message['senderImage']?.toString() ?? '';
    final name = message['sender']?.toString() ?? '?';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    if (imageUrl.startsWith('http')) {
      return CircleAvatar(
        radius: 16.r,
        backgroundColor: const Color(0xFFE5E7EB),
        backgroundImage: NetworkImage(imageUrl),
      );
    }

    return Container(
      width: 32.w,
      height: 32.w,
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
