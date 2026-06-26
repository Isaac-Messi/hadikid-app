import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class ChatEmojiPicker extends StatelessWidget {
  const ChatEmojiPicker({
    super.key,
    required this.onEmojiSelected,
  });

  final ValueChanged<String> onEmojiSelected;

  static const _emojis = [
    '😊', '😂', '❤️', '👍', '🎉', '😍', '🙏', '😭', '😅', '🔥', '💪', '✅',
    '👋', '🤔', '😎', '💯', '🚗', '🏫', '👨‍👩‍👧', '📍', '⭐', '🌟', '💬', '📞',
    '😴', '🤗', '😇', '🥰', '😤', '😢', '😡', '🤝',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200.h,
      color: Colors.white,
      padding: EdgeInsets.all(12.w),
      child: GridView.count(
        crossAxisCount: 8,
        children: _emojis
            .map(
              (emoji) => GestureDetector(
                onTap: () => onEmojiSelected(emoji),
                child: Center(
                  child: Text(emoji, style: TextStyle(fontSize: 24.sp)),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
