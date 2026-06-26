import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';

class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onPickImage,
    required this.onToggleEmojiPicker,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final Future<void> Function(String filePath) onPickImage;
  final VoidCallback onToggleEmojiPicker;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(24.38.w, 17.5.h, 24.38.w, 16.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              final image =
                  await ImagePicker().pickImage(source: ImageSource.gallery);
              if (image != null) {
                await onPickImage(image.path);
              }
            },
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              padding: EdgeInsets.all(10.w),
              child: SvgPicture.asset(
                'assets/icons/image_outlined.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4A5565),
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(100.r),
                border: Border.all(color: const Color(0xFFD1D5DC)),
              ),
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: context.l10n.typeMessageHint,
                  hintStyle: AppTextStyles.medium.copyWith(
                    color: const Color(0x800A0A0A),
                    height: 1,
                  ),
                  filled: false,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 16.w, vertical: 2.h),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          GestureDetector(
            onTap: onToggleEmojiPicker,
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              padding: EdgeInsets.all(10.w),
              child: SvgPicture.asset(
                'assets/icons/emoji.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter: const ColorFilter.mode(
                  Color(0xFF4A5565),
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          GestureDetector(
            onTap: onSend,
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: Color(0xFF155DFC),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              padding: EdgeInsets.all(10.w),
              child: SvgPicture.asset(
                'assets/icons/send.svg',
                width: 20.sp,
                height: 20.sp,
                colorFilter:
                    const ColorFilter.mode(Colors.white, BlendMode.srcIn),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
