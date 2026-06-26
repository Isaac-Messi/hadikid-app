import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../services/child_service.dart';
import '../../services/conversation_service.dart';
import '../../services/conversation_socket_service.dart';
import 'conversation_members_screen.dart';
import 'helpers/chat_message_mapper.dart';
import 'widgets/chat_emoji_picker.dart';
import 'widgets/chat_full_screen_image_page.dart';
import 'widgets/chat_input_bar.dart';
import 'widgets/chat_message_bubble.dart';
import 'widgets/chat_quick_replies.dart';
import 'widgets/chat_system_message_bubble.dart';
import 'widgets/messages_scrollable_placeholder.dart';

class ChatDetailScreen extends StatefulWidget {
  final String? chatName;
  final Map<String, dynamic>? chatData;
  final String? conversationId;
  final int? recipientId;
  final String? myUserId;

  const ChatDetailScreen({
    super.key,
    this.chatName,
    this.chatData,
    this.conversationId,
    this.recipientId,
    this.myUserId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen> {
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _isInitialLoading = true;
  bool _showEmojiPicker = false;
  List<Map<String, dynamic>> _messages = [];
  String? _activeConversationId;

  String? get _conversationId =>
      _activeConversationId ?? widget.conversationId;

  final ConversationSocketService _socketService =
      ConversationSocketService.instance;
  void Function(Map<String, dynamic>)? _onSocketNewMessage;
  void Function(Map<String, dynamic>)? _onSocketDeliverAck;
  void Function(Map<String, dynamic>)? _onSocketMessagesSeen;
  void Function(Map<String, dynamic>)? _onSocketMessagesDelivered;

  List<String> _quickReplies(BuildContext context) => [
        context.l10n.quickReplyOnTheWay,
        context.l10n.quickReplyRunningLate,
        context.l10n.quickReplyReached,
      ];

  @override
  void initState() {
    super.initState();
    _activeConversationId = widget.conversationId;
    if (_conversationId != null) {
      _initializeChat();
    } else {
      _isInitialLoading = false;
    }
  }

  Future<void> _initializeChat() async {
    await _fetchMessages(showFullLoader: true);
    final conversationId = _conversationId;
    if (conversationId == null) return;

    await ConversationService.markDelivered(conversationId);
    await ConversationService.markAsRead(conversationId);
    await _initSocket();
  }

  Future<void> _initSocket() async {
    final conversationId = _conversationId;
    if (conversationId == null) return;

    _onSocketNewMessage = (data) {
      if (!mounted) return;
      _handleIncomingSocketMessage(data);
    };
    _onSocketDeliverAck = (data) {
      if (!mounted) return;
      _handleDeliverAck(data);
    };
    _onSocketMessagesSeen = (data) {
      if (!mounted) return;
      _handleMessagesSeen(data);
    };
    _onSocketMessagesDelivered = (data) {
      if (!mounted) return;
      _handleMessagesDelivered(data);
    };

    await _socketService.acquire();
    _socketService.onNewMessage(conversationId, _onSocketNewMessage!);
    _socketService.onDeliverAck(conversationId, _onSocketDeliverAck!);
    _socketService.onMessagesSeen(_onSocketMessagesSeen!);
    _socketService.onMessagesDelivered(_onSocketMessagesDelivered!);
  }

  void _handleIncomingSocketMessage(Map<String, dynamic> msg) {
    final isMe = !ChatMessageMapper.isSystemMessage(msg) &&
        msg['senderId']?.toString() == widget.myUserId;
    if (isMe) return;

    final id = msg['id']?.toString() ?? '';
    if (id.isNotEmpty && _messages.any((m) => m['id']?.toString() == id)) {
      return;
    }

    setState(() {
      _messages.add(_messageFromApi(msg));
    });
    _scrollToBottom();
    _acknowledgeIncomingMessage();
  }

  Future<void> _acknowledgeIncomingMessage() async {
    final conversationId = _conversationId;
    if (conversationId == null) return;

    await ConversationService.markDelivered(conversationId);
    await ConversationService.markAsRead(conversationId);
  }

  void _handleDeliverAck(Map<String, dynamic> ack) {
    final messageId = ack['messageId']?.toString();
    if (messageId == null || messageId.isEmpty) return;

    setState(() {
      for (var i = 0; i < _messages.length; i++) {
        if (_messages[i]['id']?.toString() == messageId &&
            _messages[i]['isMe'] == true) {
          _messages[i] = Map<String, dynamic>.from(_messages[i])
            ..['isDelivered'] = true;
        }
      }
    });
  }

  void _handleMessagesSeen(Map<String, dynamic> data) {
    if (data['conversationId']?.toString() != _conversationId) return;

    final seenBy = data['seenByUserId']?.toString();
    if (seenBy == null || seenBy == widget.myUserId) return;

    final lastSeenId = data['lastSeenMessageId']?.toString();
    if (lastSeenId == null || lastSeenId.isEmpty) return;

    _markOwnMessagesReadUpTo(lastSeenId);
  }

  void _handleMessagesDelivered(Map<String, dynamic> data) {
    if (data['conversationId']?.toString() != _conversationId) return;

    final deliveredTo = data['deliveredToUserId']?.toString();
    if (deliveredTo == null || deliveredTo == widget.myUserId) return;

    setState(() {
      for (var i = 0; i < _messages.length; i++) {
        if (_messages[i]['isMe'] == true) {
          _messages[i] = Map<String, dynamic>.from(_messages[i])
            ..['isDelivered'] = true;
        }
      }
    });
  }

  void _markOwnMessagesReadUpTo(String lastSeenMessageId) {
    final lastIndex = _messages.indexWhere(
      (m) => m['id']?.toString() == lastSeenMessageId,
    );
    if (lastIndex < 0) return;

    setState(() {
      for (var i = 0; i <= lastIndex; i++) {
        if (_messages[i]['isMe'] == true) {
          _messages[i] = Map<String, dynamic>.from(_messages[i])
            ..['isRead'] = true;
        }
      }
    });
  }

  Map<String, dynamic> _messageFromApi(Map<String, dynamic> msg) {
    return ChatMessageMapper.messageFromApi(
      msg,
      l10n: context.l10n,
      myUserId: widget.myUserId,
    );
  }

  Future<void> _fetchMessages({bool showFullLoader = false}) async {
    if (showFullLoader) setState(() => _isInitialLoading = true);
    final result = await ConversationService.getMessages(_conversationId!);
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      if (!mounted) return;
      setState(() {
        _messages = data.reversed
            .map<Map<String, dynamic>>(
              (msg) => _messageFromApi(Map<String, dynamic>.from(msg as Map)),
            )
            .toList();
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
        'sender': context.l10n.me,
        'msg': '',
        'time': context.l10n.now,
        'isMe': true,
        'isSystem': false,
        'isRead': false,
        'isDelivered': false,
        'imagePath': filePath,
      });
    });
    _scrollToBottom();

    if (_conversationId == null && widget.recipientId == null) return;

    final uploadRes = await ChildService.uploadPhoto(filePath);
    if (uploadRes['success'] != true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text(uploadRes['message'] ?? context.l10n.imageUploadFailed),
          ),
        );
      }
      return;
    }

    final attachmentId = (uploadRes['data'] as List).first['id']?.toString();
    if (attachmentId == null) return;

    final result = await ConversationService.sendMessage(
      conversationId: _conversationId,
      recipientId: _conversationId == null ? widget.recipientId : null,
      content: '',
      attachmentIds: [attachmentId],
    );

    if (result['success'] == true) {
      await _handleSendMessageSuccess(result);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? context.l10n.failedToSendImage),
        ),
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

  String _memberCountText(BuildContext context) {
    if (widget.chatData != null) {
      if (widget.chatData!['isGroup'] == true &&
          widget.chatData!.containsKey('memberCount')) {
        return context.l10n.memberCount(
          (widget.chatData!['memberCount'] as num).toInt(),
        );
      }
    }
    return '';
  }

  void _openMembersPage() {
    final conversationId = _conversationId;
    if (conversationId == null || conversationId.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConversationMembersScreen(
          conversationId: conversationId,
        ),
      ),
    );
  }

  @override
  void dispose() {
    final conversationId = _conversationId;
    if (conversationId != null &&
        _onSocketNewMessage != null &&
        _onSocketDeliverAck != null) {
      _socketService.offNewMessage(conversationId, _onSocketNewMessage!);
      _socketService.offDeliverAck(conversationId, _onSocketDeliverAck!);
    }
    if (_onSocketMessagesSeen != null) {
      _socketService.offMessagesSeen(_onSocketMessagesSeen!);
    }
    if (_onSocketMessagesDelivered != null) {
      _socketService.offMessagesDelivered(_onSocketMessagesDelivered!);
    }
    _socketService.release();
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
        'sender': context.l10n.me,
        'msg': content,
        'time': context.l10n.now,
        'isMe': true,
        'isSystem': false,
        'isRead': false,
        'isDelivered': false,
      });
    });
    _scrollToBottom();

    final result = await ConversationService.sendMessage(
      conversationId: _conversationId,
      recipientId: _conversationId == null ? widget.recipientId : null,
      content: content,
    );
    if (result['success'] == true) {
      await _handleSendMessageSuccess(result);
    }
  }

  Future<void> _handleSendMessageSuccess(Map<String, dynamic> result) async {
    final data = result['data'];
    if (_conversationId == null && data is Map) {
      final newConversationId = (data['conversationId'] ??
              data['conversation']?['id'] ??
              data['id'])
          ?.toString();
      if (newConversationId != null && newConversationId.isNotEmpty) {
        setState(() => _activeConversationId = newConversationId);
        await _initSocket();
      }
    }

    if (_conversationId != null) {
      await ConversationService.markDelivered(_conversationId!);
      await ConversationService.markAsRead(_conversationId!);
      await _fetchMessages(showFullLoader: false);
    }
  }

  void _openImagePreview({
    String? networkUrl,
    String? localPath,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatFullScreenImagePage(
          networkUrl: networkUrl,
          localPath: localPath,
        ),
      ),
    );
  }

  void _onEmojiSelected(String emoji) {
    setState(() {
      _msgCtrl.text += emoji;
      _msgCtrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _msgCtrl.text.length),
      );
      _showEmojiPicker = false;
    });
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
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.arrow_back,
                size: 22.sp,
                color: const Color(0xFF364153),
              ),
            ),
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.chatData?['name'] ?? widget.chatName ?? context.l10n.chat,
              style: AppTextStyles.message,
            ),
            if (_memberCountText(context).isNotEmpty)
              Text(
                _memberCountText(context),
                style: AppTextStyles.school
                    .copyWith(color: const Color(0xFF4A5565)),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: 24.38.w),
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF3F4F6),
                shape: BoxShape.circle,
              ),
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_vert,
                  color: const Color(0xFF364153),
                  size: 20.sp,
                ),
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                onSelected: (value) {
                  if (value == 'members') _openMembersPage();
                },
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    value: 'members',
                    child: Text(
                      context.l10n.members,
                      style: AppTextStyles.display,
                    ),
                  ),
                ],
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
                          ? MessagesScrollablePlaceholder(
                              child: Text(
                                context.l10n.noMessagesYet,
                                style: AppTextStyles.school,
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollCtrl,
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.symmetric(
                                horizontal: 24.38.w,
                                vertical: 16.h,
                              ),
                              itemCount: _messages.length,
                              itemBuilder: (_, i) {
                                final msg = _messages[i];
                                final bubble = msg['isSystem'] == true
                                    ? ChatSystemMessageBubble(message: msg)
                                    : ChatMessageBubble(
                                        message: msg,
                                        onImageTap: _openImagePreview,
                                      );

                                return bubble
                                    .animate()
                                    .fadeIn(
                                      delay: (i * 80).ms,
                                      duration: 300.ms,
                                    );
                              },
                            ),
                    ),
                  ),
          ),
          ChatQuickReplies(
            replies: _quickReplies(context),
            onReplySelected: (reply) => setState(() => _msgCtrl.text = reply),
          ),
          SizedBox(height: 26.79.h),
          Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
          ChatInputBar(
            controller: _msgCtrl,
            onSend: _sendMessage,
            onPickImage: _sendImageMessage,
            onToggleEmojiPicker: () =>
                setState(() => _showEmojiPicker = !_showEmojiPicker),
          ),
          if (_showEmojiPicker) ChatEmojiPicker(onEmojiSelected: _onEmojiSelected),
          SizedBox(height: 24.h),
        ],
      ),
    );
  }
}
