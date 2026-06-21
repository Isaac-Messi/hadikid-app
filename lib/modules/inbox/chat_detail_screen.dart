import 'dart:io';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/child_service.dart';
import '../../services/conversation_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String? chatName;
  final Map<String, dynamic>? chatData;
  final String? conversationId;
  final String? myUserId;

  const ChatDetailScreen({
    super.key,
    this.chatName,
    this.chatData,
    this.conversationId,
    this.myUserId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final ImagePicker _picker = ImagePicker();
  bool _isInitialLoading = true;
  bool _showEmojiPicker = false;
  List<Map<String, dynamic>> _messages = [];

  final List<String> _quickReplies = [
    'I\'m on the way',
    'Running late',
    'Reached destination',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.conversationId != null) {
      _fetchMessages(showFullLoader: true);
      ConversationService.markAsRead(widget.conversationId!);
    }
  }

  bool _isSystemMessage(Map<String, dynamic> msg) {
    final type = msg['type']?.toString().toUpperCase() ?? '';
    if (type == 'SYSTEM' || type == 'SYSTEM_MESSAGE') return true;
    if (msg['isSystem'] == true) return true;
    if (msg['senderId'] == null) return true;
    return false;
  }

  bool _isOnlyEmoji(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    final emojiOnly = RegExp(
      r'^(\s|[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}])+$',
      unicode: true,
    );
    return emojiOnly.hasMatch(trimmed);
  }

  Future<void> _fetchMessages({bool showFullLoader = false}) async {
    if (showFullLoader) setState(() => _isInitialLoading = true);
    final result =
    await ConversationService.getMessages(widget.conversationId!);
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      if (!mounted) return;
      setState(() {
        _messages = data.reversed.map<Map<String, dynamic>>((msg) {
          final isSystem = _isSystemMessage(msg);
          final isMe = !isSystem &&
              msg['senderId']?.toString() == widget.myUserId;

          String? imageUrl;
          final attachments = msg['attachments'] as List? ?? [];
          if (attachments.isNotEmpty) {
            final att = attachments.first;
            imageUrl = att['url']?.toString() ??
                att['file']?['url']?.toString() ??
                '';
          }

          return {
            'id': msg['id'] ?? '',
            'sender': msg['sender']?['name'] ?? 'System',
            'msg': ConversationService.stripHtml(msg['content']),
            'time': ConversationService.formatTime(msg['createdAt']),
            'isMe': isMe,
            'isSystem': isSystem,
            'isRead': false,
            if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
          };
        }).toList();
        _isInitialLoading = false;
      });
      _scrollToBottom();
    } else {
      if (mounted) setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _sendImageMessage(String filePath) async {
    setState(() {
      _messages.add({
        'sender': 'Me',
        'msg': '',
        'time': 'Now',
        'isMe': true,
        'isSystem': false,
        'isRead': false,
        'imagePath': filePath,
      });
    });
    _scrollToBottom();

    if (widget.conversationId == null) return;

    final uploadRes = await ChildService.uploadPhoto(filePath);
    if (uploadRes['success'] != true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(uploadRes['message'] ?? 'Image upload failed')),
        );
      }
      return;
    }

    final attachmentId =
    (uploadRes['data'] as List).first['id']?.toString();
    if (attachmentId == null) return;

    final result = await ConversationService.sendMessage(
      conversationId: widget.conversationId,
      content: '',
      attachmentIds: [attachmentId],
    );

    if (result['success'] == true) {
      await _fetchMessages(showFullLoader: false);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed to send image')),
      );
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String get _memberCountText {
    if (widget.chatData != null) {
      if (widget.chatData!['isGroup'] == true &&
          widget.chatData!.containsKey('memberCount')) {
        return "${widget.chatData!['memberCount']} members";
      }
    }
    return "";
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_msgCtrl.text.trim().isEmpty) return;
    final content = _msgCtrl.text.trim();
    _msgCtrl.clear();

    setState(() {
      _messages.add({
        'sender': 'Me',
        'msg': content,
        'time': 'Now',
        'isMe': true,
        'isSystem': false,
        'isRead': false,
      });
    });
    _scrollToBottom();

    if (widget.conversationId != null) {
      final result = await ConversationService.sendMessage(
        conversationId: widget.conversationId,
        content: content,
      );
      if (result['success'] == true) {
        await _fetchMessages(showFullLoader: false);
      }
    }
  }

  Widget _scrollablePlaceholder(Widget child) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
        Center(child: child),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFB),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leadingWidth: 72.w,
        titleSpacing: 8.w,
        leading: Padding(
          padding: EdgeInsets.only(left: 24.w),
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              child: Icon(Icons.arrow_back,
                  size: 22.sp, color: const Color(0xFF364153)),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.chatData?['name'] ?? widget.chatName ?? 'Chat',
                style: AppTextStyles.message),
            if (_memberCountText.isNotEmpty)
              Text(_memberCountText,
                  style: AppTextStyles.school
                      .copyWith(color: const Color(0xFF4A5565))),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 24.38.w),
            child: Container(
              decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              child: IconButton(
                icon: Icon(Icons.more_vert,
                    color: const Color(0xFF364153), size: 20.sp),
                onPressed: () {},
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6.0),
          child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _isInitialLoading
                ? const Center(child: CircularProgressIndicator())
                : GestureDetector(
              onTap: () {
                if (_showEmojiPicker) {
                  setState(() => _showEmojiPicker = false);
                }
              },
              child: RefreshIndicator(
                onRefresh: () => _fetchMessages(showFullLoader: false),
                color: AppColors.primary,
                child: _messages.isEmpty
                    ? _scrollablePlaceholder(
                  Text('No messages yet',
                      style: AppTextStyles.school),
                )
                    : ListView.builder(
                  controller: _scrollCtrl,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.symmetric(
                      horizontal: 24.38.w, vertical: 16.h),
                  itemCount: _messages.length,
                  itemBuilder: (_, i) {
                    final msg = _messages[i];
                    final bubble = msg['isSystem'] == true
                        ? _systemMessageBubble(msg)
                        : _messageBubble(msg);

                    return bubble
                        .animate()
                        .fadeIn(
                        delay: (i * 80).ms, duration: 300.ms);
                  },
                ),
              ),
            ),
          ),
          _buildQuickReplies(),
          SizedBox(height: 26.79.h),
          Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
          _buildInputBar(),
          if (_showEmojiPicker)
            Container(
              height: 200.h,
              color: Colors.white,
              padding: EdgeInsets.all(12.w),
              child: GridView.count(
                crossAxisCount: 8,
                children: [
                  '😊',
                  '😂',
                  '❤️',
                  '👍',
                  '🎉',
                  '😍',
                  '🙏',
                  '😭',
                  '😅',
                  '🔥',
                  '💪',
                  '✅',
                  '👋',
                  '🤔',
                  '😎',
                  '💯',
                  '🚗',
                  '🏫',
                  '👨‍👩‍👧',
                  '📍',
                  '⭐',
                  '🌟',
                  '💬',
                  '📞',
                  '😴',
                  '🤗',
                  '😇',
                  '🥰',
                  '😤',
                  '😢',
                  '😡',
                  '🤝',
                ]
                    .map((emoji) => GestureDetector(
                  onTap: () {
                    setState(() {
                      _msgCtrl.text += emoji;
                      _msgCtrl.selection =
                          TextSelection.fromPosition(TextPosition(
                              offset: _msgCtrl.text.length));
                      _showEmojiPicker = false;
                    });
                  },
                  child: Center(
                      child: Text(emoji,
                          style: TextStyle(fontSize: 24.sp))),
                ))
                    .toList(),
              ),
            ),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }

  Widget _systemMessageBubble(Map<String, dynamic> m) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32.w,
            height: 32.w,
            decoration: const BoxDecoration(
              color: Color(0xFFE5E7EB),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(Icons.info_outline,
                size: 16.sp, color: const Color(0xFF6A7282)),
          ),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: BoxConstraints(maxWidth: 0.65.sw),
                padding:
                EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Text(
                  m['msg'].toString(),
                  style: AppTextStyles.school.copyWith(
                    color: const Color(0xFF4A5565),
                  ),
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                m['time'].toString(),
                style: AppTextStyles.time.copyWith(
                  color: const Color(0xFF6A7282),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _messageBubble(Map<String, dynamic> m) {
    final isMe = m['isMe'] as bool;
    final isRead = m['isRead'] as bool? ?? false;
    final isEmoji = _isOnlyEmoji(m['msg'].toString());
    final imageUrl = m['imageUrl']?.toString();
    final hasLocalImage = m['imagePath'] != null;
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
            Container(
              width: 32.w,
              height: 32.w,
              decoration: const BoxDecoration(
                  gradient: AppColors.purplePinkGradient,
                  shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(
                  m['sender'].toString().isNotEmpty
                      ? m['sender'].toString()[0]
                      : '?',
                  style: AppTextStyles.displaySmall.copyWith(height: 1.33)),
            ),
            SizedBox(width: 8.w),
          ],
          Column(
            crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMe)
                Padding(
                  padding: EdgeInsets.only(bottom: 4.h),
                  child: Text(m['sender'],
                      style: AppTextStyles.time
                          .copyWith(color: const Color(0xFF4A5565))),
                ),
              if (hasImage)
                Container(
                  margin: EdgeInsets.only(bottom: 4.h),
                  width: 200.w,
                  height: 200.h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16.r),
                    image: DecorationImage(
                      image: hasLocalImage
                          ? FileImage(File(m['imagePath']))
                          : NetworkImage(imageUrl!) as ImageProvider,
                      fit: BoxFit.cover,
                    ),
                  ),
                )
              else if (isEmoji)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Text(m['msg'].toString(),
                      style: TextStyle(fontSize: 40.sp)),
                )
              else if (m['msg'].toString().isNotEmpty)
                  Container(
                    constraints: BoxConstraints(maxWidth: 0.65.sw),
                    padding: EdgeInsets.fromLTRB(
                        16.25.w, 12.19.h, 12.w, 12.19.h),
                    decoration: BoxDecoration(
                        color: isMe ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(16.26.r),
                        boxShadow: AppColors.cardShadow),
                    child: Text(m['msg'].toString(),
                        style: AppTextStyles.school.copyWith(
                            color: isMe
                                ? Colors.white
                                : const Color(0xFF101828))),
                  ),
              if (!isEmoji && !hasImage) SizedBox(height: 4.h),
              Padding(
                padding: EdgeInsets.only(top: isEmoji ? 2.h : 4.h),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(m['time'].toString(),
                        style: AppTextStyles.time
                            .copyWith(color: const Color(0xFF6A7282))),
                    if (isMe) ...[
                      SizedBox(width: 4.w),
                      SvgPicture.asset(
                        isRead
                            ? 'assets/icons/double_tick.svg'
                            : 'assets/icons/single_tick.svg',
                        width: 12.sp,
                        height: 12.sp,
                        colorFilter: ColorFilter.mode(
                            isRead
                                ? const Color(0xFF93C5FD)
                                : const Color(0xFF99A1AF),
                            BlendMode.srcIn),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickReplies() {
    return SizedBox(
      height: 36.h,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 24.38.w),
        itemCount: _quickReplies.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => setState(() => _msgCtrl.text = _quickReplies[i]),
          child: Container(
            margin: EdgeInsets.only(right: 8.w),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20.r)),
            child: Text(_quickReplies[i],
                style: AppTextStyles.mark
                    .copyWith(color: const Color(0xFF155DFC))),
          ),
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(24.38.w, 17.5.h, 24.38.w, 16.h),
      child: Row(
        children: [
          GestureDetector(
            onTap: () async {
              final XFile? image =
              await _picker.pickImage(source: ImageSource.gallery);
              if (image != null) {
                await _sendImageMessage(image.path);
              }
            },
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              alignment: Alignment.center,
              padding: EdgeInsets.all(10.w),
              child: SvgPicture.asset('assets/icons/image_outlined.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                      Color(0xFF4A5565), BlendMode.srcIn)),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(100.r),
                  border: Border.all(color: const Color(0xFFD1D5DC))),
              child: TextField(
                controller: _msgCtrl,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  hintStyle: AppTextStyles.medium.copyWith(
                      color: const Color(0x800A0A0A), height: 1),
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
            onTap: () => setState(() => _showEmojiPicker = !_showEmojiPicker),
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              alignment: Alignment.center,
              padding: EdgeInsets.all(10.w),
              child: SvgPicture.asset('assets/icons/emoji.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter: const ColorFilter.mode(
                      Color(0xFF4A5565), BlendMode.srcIn)),
            ),
          ),
          SizedBox(width: 12.w),
          GestureDetector(
            onTap: _sendMessage,
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                  color: Color(0xFF155DFC), shape: BoxShape.circle),
              alignment: Alignment.center,
              padding: EdgeInsets.all(10.w),
              child: SvgPicture.asset('assets/icons/send.svg',
                  width: 20.sp,
                  height: 20.sp,
                  colorFilter:
                  const ColorFilter.mode(Colors.white, BlendMode.srcIn)),
            ),
          ),
        ],
      ),
    );
  }
}