import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ChatQuickReplies extends StatelessWidget {
  const ChatQuickReplies({
    super.key,
    required this.replies,
    required this.onReplySelected,
  });

  final List<String> replies;
  final ValueChanged<String> onReplySelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36.h,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 24.38.w),
        itemCount: replies.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => onReplySelected(replies[i]),
          child: Container(
            margin: EdgeInsets.only(right: 8.w),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(
              replies[i],
              style: AppTextStyles.mark.copyWith(color: const Color(0xFF155DFC)),
            ),
          ),
        ),
      ),
    );
  }
}
