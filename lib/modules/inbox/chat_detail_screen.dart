import 'dart:io';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import 'package:gal/gal.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/app_credentials.dart';
import '../../core/app_storage.dart';
import '../../services/child_service.dart';
import '../../services/conversation_service.dart';
import '../../services/conversation_socket_service.dart';
import 'conversation_members_screen.dart';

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
  final ImagePicker _picker = ImagePicker();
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
    final isMe = !_isSystemMessage(msg) &&
        msg['senderId']?.toString() == widget.myUserId;
    if (isMe) return;

    final id = msg['id']?.toString() ?? '';
    if (id.isNotEmpty &&
        _messages.any((m) => m['id']?.toString() == id)) {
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
    final l10n = context.l10n;
    final isSystem = _isSystemMessage(msg);
    final isMe =
        !isSystem && msg['senderId']?.toString() == widget.myUserId;

    final sender = msg['sender'] as Map<String, dynamic>? ?? {};
    final senderImage = sender['profilePicture']?['url']?.toString() ?? '';

    String? imageUrl;
    final attachments = msg['attachments'] as List? ?? [];
    if (attachments.isNotEmpty) {
      final att = attachments.first;
      imageUrl =
          att['url']?.toString() ?? att['file']?['url']?.toString() ?? '';
    }

    final receipt = ConversationService.messageReceiptStatus(msg);

    return {
      'id': msg['id'] ?? '',
      'sender': sender['name']?.toString() ?? l10n.system,
      'senderImage': senderImage,
      'msg': ConversationService.stripHtml(msg['content']),
      'time': ConversationService.formatTime(msg['createdAt']),
      'isMe': isMe,
      'isSystem': isSystem,
      'isRead': isMe ? receipt.isRead : false,
      'isDelivered': isMe ? receipt.isDelivered : false,
      if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
    };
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
    await ConversationService.getMessages(_conversationId!);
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
              content: Text(uploadRes['message'] ?? context.l10n.imageUploadFailed)),
        );
      }
      return;
    }

    final attachmentId =
    (uploadRes['data'] as List).first['id']?.toString();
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
        SnackBar(content: Text(result['message'] ?? context.l10n.failedToSendImage)),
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
            (widget.chatData!['memberCount'] as num).toInt());
      }
    }
    return "";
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
        builder: (_) => _FullScreenImagePage(
          networkUrl: networkUrl,
          localPath: localPath,
        ),
      ),
    );
  }

  Future<void> _downloadChatImage({
    String? networkUrl,
    String? localPath,
  }) async {
    try {
      if (localPath != null && File(localPath).existsSync()) {
        await Gal.putImage(localPath);
      } else if (networkUrl != null && networkUrl.startsWith('http')) {
        final response = await http.get(Uri.parse(networkUrl));
        if (response.statusCode != 200) throw Exception('Download failed');

        final tempDir = await getTemporaryDirectory();
        final file = File(
          '${tempDir.path}/chat_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        await file.writeAsBytes(response.bodyBytes);
        await Gal.putImage(file.path);
      } else {
        throw Exception('No image found');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.imageSavedToGallery)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.failedToSaveImage)),
        );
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
            Text(widget.chatData?['name'] ?? widget.chatName ?? context.l10n.chat,
                style: AppTextStyles.message),
            if (_memberCountText(context).isNotEmpty)
              Text(_memberCountText(context),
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
              child: PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_vert,
                    color: const Color(0xFF364153), size: 20.sp),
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
                    ? _scrollablePlaceholder(
                  Text(context.l10n.noMessagesYet,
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
                children: ['😊', '😂', '❤️', '👍', '🎉', '😍', '🙏', '😭', '😅', '🔥', '💪', '✅', '👋', '🤔', '😎',
                  '💯', '🚗', '🏫', '👨‍👩‍👧', '📍', '⭐', '🌟', '💬', '📞', '😴', '🤗', '😇', '🥰', '😤', '😢', '😡', '🤝',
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
    final isDelivered = m['isDelivered'] as bool? ?? false;
    final showDoubleTick = isDelivered || isRead;
    final msgText = m['msg'].toString();
    final hasText = msgText.trim().isNotEmpty;
    final isEmoji = hasText && _isOnlyEmoji(msgText);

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
            _buildSenderAvatar(m),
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
                      m['sender'].toString(),
                      style: AppTextStyles.time
                          .copyWith(color: const Color(0xFF4A5565)),
                    ),
                  ),

                // 1) Image থাকলে আগে image
                if (hasImage)
                  GestureDetector(
                    onTap: () => _openImagePreview(
                      networkUrl: hasNetworkImage ? imageUrl : null,
                      localPath: hasLocalImage ? m['imagePath']?.toString() : null,
                    ),
                    child: Container(
                      margin: EdgeInsets.only(bottom: hasText ? 4.h : 0),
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
                    ),
                  ),

                // 2) Text থাকলে সবসময় দেখাবে
                if (hasText) ...[
                  if (isEmoji && !hasImage)
                  // শুধু emoji
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 4.h),
                      child: Text(msgText, style: TextStyle(fontSize: 40.sp)),
                    )
                  else
                  // text only / text+emoji / image+text caption
                    Container(
                      constraints: BoxConstraints(maxWidth: 0.65.sw),
                      padding: EdgeInsets.fromLTRB(
                          16.25.w, 12.19.h, 12.w, 12.19.h),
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
                        m['time'].toString(),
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

  Widget _buildSenderAvatar(Map<String, dynamic> m) {
    final imageUrl = m['senderImage']?.toString() ?? '';
    final name = m['sender']?.toString() ?? '?';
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

  Widget _buildQuickReplies() {
    final quickReplies = _quickReplies(context);
    return SizedBox(
      height: 36.h,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 24.38.w),
        itemCount: quickReplies.length,
        itemBuilder: (_, i) => GestureDetector(
          onTap: () => setState(() => _msgCtrl.text = quickReplies[i]),
          child: Container(
            margin: EdgeInsets.only(right: 8.w),
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
            decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20.r)),
            child: Text(quickReplies[i],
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
                  hintText: context.l10n.typeMessageHint,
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

class _FullScreenImagePage extends StatelessWidget {
  final String? networkUrl;
  final String? localPath;

  const _FullScreenImagePage({
    this.networkUrl,
    this.localPath,
  });

  ImageProvider get _imageProvider {
    if (localPath != null && File(localPath!).existsSync()) {
      return FileImage(File(localPath!));
    }
    return NetworkImage(networkUrl!);
  }

  Future<void> _saveImage(BuildContext context) async {
    final hasNetwork =
        networkUrl != null && networkUrl!.startsWith('http');
    final hasLocal =
        localPath != null && File(localPath!).existsSync();

    try {
      if (!await Gal.hasAccess(toAlbum: true)) {
        await Gal.requestAccess(toAlbum: true);
      }
      if (!await Gal.hasAccess(toAlbum: true)) {
        throw Exception('Gallery permission denied');
      }

      if (hasLocal) {
        await Gal.putImage(localPath!);
      } else if (hasNetwork) {
        final token = await AppStorage.getAccessToken();
        final fullUrl = networkUrl!.startsWith('http')
            ? networkUrl!
            : '${AppCredentials.domain}$networkUrl';

        final response = await http.get(
          Uri.parse(fullUrl),
          headers: {
            if (token != null) 'Authorization': 'Bearer $token',
          },
        );

        if (response.statusCode != 200) {
          throw Exception('Download failed: HTTP ${response.statusCode}');
        }

        await Gal.putImageBytes(response.bodyBytes);
      } else {
        throw Exception('No image found');
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.imageSavedToGallery)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.failedWithError(e.toString()))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                clipBehavior: Clip.none,
                child: SizedBox(
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  child: Image(
                    image: _imageProvider,
                    fit: BoxFit.contain,
                    width: constraints.maxWidth,
                    height: constraints.maxHeight,
                  ),
                ),
              );
            },
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(
                        Icons.download_outlined,
                        color: Colors.white,
                      ),
                      onPressed: () => _saveImage(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}