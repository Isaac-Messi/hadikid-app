import 'dart:async';

import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../models/child_model.dart';
import '../carpools/helpers/carpool_invite_helper.dart';
import '../../services/carpool_service.dart';
import '../../services/child_service.dart';
import '../../services/contact_service.dart';
import '../../services/conversation_service.dart';
import '../../services/conversation_socket_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import '../carpools/carpool_profile_screen.dart';
import '../carpools/widgets/checkbox_list_item.dart';
import 'chat_detail_screen.dart';
import 'helpers/messages_carpool_mapper.dart';
import 'widgets/messages_chat_list.dart';
import 'widgets/messages_contact_invitations_tab.dart';
import 'widgets/messages_carpool_invitations_tab.dart';

class MessagesScreen extends StatefulWidget {
  final int initialTab;
  final bool showBottomNav;
  const MessagesScreen(
      {super.key, this.initialTab = 0, this.showBottomNav = true});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  Timer? _searchDebounce;

  bool _isLoading = false;
  bool _isSearchLoading = false;
  String? _myUserId;
  List<Map<String, dynamic>> _conversations = [];
  List<Map<String, dynamic>> _searchChats = [];

  bool _isLoadingInvitations = false;
  List<Map<String, dynamic>> _contactInvitations = [];
  List<Map<String, dynamic>> _outgoingRequests = [];
  bool _isLoadingOutgoing = false;

  List<Map<String, dynamic>> _carpoolInvitations = [];
  List<Map<String, dynamic>> _outgoingCarpoolInvites = [];
  bool _isLoadingCarpoolInvites = false;
  bool _isLoadingOutgoingCarpool = false;

  final ConversationSocketService _socketService =
      ConversationSocketService.instance;
  final Set<String> _subscribedConversationIds = {};

  bool get _isChatSearchActive => _searchQuery.trim().isNotEmpty;

  List<Map<String, dynamic>> get _chatsForList =>
      _isChatSearchActive ? _searchChats : _conversations;

  bool get _isChatsTabLoading =>
      _isChatSearchActive ? _isSearchLoading : _isLoading;

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
    _searchDebounce?.cancel();

    final query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _searchChats = [];
        _isSearchLoading = false;
      });
      return;
    }

    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      _fetchSearchResults(query);
    });
  }

  Map<String, dynamic>? _findConversation(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final chat in _conversations) {
      if (chat['id']?.toString() == id) return chat;
    }
    return null;
  }

  Future<void> _fetchSearchResults(String query) async {
    if (!mounted) return;
    setState(() => _isSearchLoading = true);

    final result = await ConversationService.searchConversations(query);
    if (!mounted || _searchQuery.trim() != query) return;

    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      final l10n = context.l10n;
      setState(() {
        _searchChats = data.map<Map<String, dynamic>>((item) {
          final conv = Map<String, dynamic>.from(item['conversation'] as Map);
          final matched =
              Map<String, dynamic>.from(item['matchedMessage'] as Map);

          final existing = _findConversation(conv['id']?.toString());

          String preview = matched['plainText']?.toString() ??
              ConversationService.stripHtml(matched['content']?.toString());
          String lastImageUrl = '';

          final attachments = matched['attachments'] as List? ?? [];
          if (attachments.isNotEmpty) {
            final att = attachments.first;
            lastImageUrl =
                att['url']?.toString() ?? att['file']?['url']?.toString() ?? '';
          }

          if (preview.isEmpty &&
              lastImageUrl.isNotEmpty) {
            preview = l10n.chatPhoto;
          }

          final lastType = matched['type']?.toString().toUpperCase() ?? '';
          if (lastType == 'SYSTEM' ||
              lastType == 'SYSTEM_MESSAGE' ||
              matched['senderId'] == null) {
            if (preview.isEmpty) preview = l10n.systemMessage;
          }

          return {
            'id': conv['id'] ?? '',
            'name': conv['name'] ?? '',
            'msg': preview,
            'lastImageUrl': lastImageUrl,
            'time': ConversationService.formatTime(matched['createdAt']),
            'unreadCount': existing?['unreadCount'] ?? 0,
            'isGroup': conv['type'] == 'GROUP',
            'image': conv['image']?['url'] ?? '',
            'memberCount': existing?['memberCount'] ?? 0,
          };
        }).toList();
        _isSearchLoading = false;
      });
    } else if (mounted) {
      setState(() {
        _searchChats = [];
        _isSearchLoading = false;
      });
    }
  }

  Future<void> _refreshChatsTab() async {
    if (_isChatSearchActive) {
      await _fetchSearchResults(_searchQuery.trim());
    } else {
      await _fetchConversations();
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
        length: 3, vsync: this, initialIndex: widget.initialTab);
    _tabController.addListener(_onTabChanged);
    _loadData();
    _initSocket();
  }

  Future<void> _initSocket() async {
    await _socketService.acquire();
    _socketService.onConversationCreated(_onConversationCreated);
    _socketService.onMessagesSeen(_onMessagesSeen);
    _socketService.onMessagesDelivered(_onMessagesDelivered);
  }

  void _onConversationCreated(Map<String, dynamic> data) {
    if (!mounted) return;
    _fetchConversations(showLoader: false);
  }

  void _onMessagesSeen(Map<String, dynamic> data) {
    if (!mounted) return;
    _fetchConversations(showLoader: false);
  }

  void _onMessagesDelivered(Map<String, dynamic> data) {
    if (!mounted) return;
    _fetchConversations(showLoader: false);
  }

  void _onConversationNewMessage(Map<String, dynamic> data) {
    if (!mounted) return;
    _fetchConversations(showLoader: false);
  }

  void _syncConversationSocketListeners() {
    final ids = _conversations
        .map((c) => c['id']?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();

    for (final oldId in _subscribedConversationIds.toList()) {
      if (!ids.contains(oldId)) {
        _socketService.offNewMessage(oldId, _onConversationNewMessage);
        _subscribedConversationIds.remove(oldId);
      }
    }

    for (final id in ids) {
      if (_subscribedConversationIds.contains(id)) continue;
      _socketService.onNewMessage(id, _onConversationNewMessage);
      _subscribedConversationIds.add(id);
    }
  }

  void _disposeSocketListeners() {
    _socketService.offConversationCreated(_onConversationCreated);
    _socketService.offMessagesSeen(_onMessagesSeen);
    _socketService.offMessagesDelivered(_onMessagesDelivered);
    for (final id in _subscribedConversationIds.toList()) {
      _socketService.offNewMessage(id, _onConversationNewMessage);
    }
    _subscribedConversationIds.clear();
    _socketService.release();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging) return;
    setState(() {});
    if (_tabController.index == 2) _fetchIncomingCarpoolInvites();
  }

  Future<void> _loadData() async {
    _myUserId = await AppStorage.getUserId();
    _fetchConversations();
    _fetchIncomingRequests();
    _fetchOutgoingRequests();
    _fetchIncomingCarpoolInvites();
    _fetchOutgoingCarpoolInvites();
  }

  Future<void> _fetchConversations({bool showLoader = true}) async {
    if (showLoader) setState(() => _isLoading = true);
    final result = await ConversationService.getConversations();
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      if (!mounted) return;
      final l10n = context.l10n;
      setState(() {
        _conversations = data.map<Map<String, dynamic>>((conv) {
          final participants = conv['participants'] as List? ?? [];
          int unread = 0;
          for (final p in participants) {
            if (p['id'].toString() == _myUserId) {
              unread = p['unreadCount'] ?? 0;
              break;
            }
          }

          final lastMsg = conv['lastMessage'];
          String preview =
          ConversationService.stripHtml(lastMsg?['content']);
          String? lastImageUrl;

          final attachments = lastMsg?['attachments'] as List? ?? [];
          if (attachments.isNotEmpty) {
            final att = attachments.first;
            lastImageUrl =
                att['url']?.toString() ?? att['file']?['url']?.toString();
          }

          if (preview.isEmpty &&
              lastImageUrl != null &&
              lastImageUrl.isNotEmpty) {
            preview = l10n.chatPhoto;
          }

          final lastType = lastMsg?['type']?.toString().toUpperCase() ?? '';
          if (lastType == 'SYSTEM' ||
              lastType == 'SYSTEM_MESSAGE' ||
              lastMsg?['senderId'] == null) {
            if (preview.isEmpty) preview = l10n.systemMessage;
          }

          return {
            'id': conv['id'] ?? '',
            'name': conv['name'] ?? '',
            'msg': preview,
            'lastImageUrl': lastImageUrl ?? '',
            'time': ConversationService.formatTime(conv['updatedAt']),
            'unreadCount': unread,
            'isGroup': conv['type'] == 'GROUP',
            'image': conv['image']?['url'] ?? '',
            'memberCount': participants.length,
          };
        }).toList();
        _isLoading = false;
      });
      _syncConversationSocketListeners();
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchIncomingRequests() async {
    setState(() => _isLoadingInvitations = true);
    final result = await ContactService.getIncomingRequests();
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      setState(() {
        _contactInvitations = data.map<Map<String, dynamic>>((req) {
          final sender = req['sender'] as Map<String, dynamic>? ?? {};
          final imageUrl = sender['profilePicture']?['url']?.toString() ?? '';
          return {
            'id': req['id']?.toString() ?? '',
            'userId': sender['id'] ?? sender['userId'],
            'name': sender['name']?.toString() ?? '',
            'phone': sender['publicPhone']?.toString() ??
                sender['phone']?.toString() ??
                '',
            'image': imageUrl,
            'isPending': false,
          };
        }).toList();
        _isLoadingInvitations = false;
      });
    } else {
      setState(() => _isLoadingInvitations = false);
    }
  }

  Future<void> _respondToRequest(String requestId, String status) async {
    final result = await ContactService.respondToRequest(requestId, status);
    if (result['success'] == true && mounted) {
      setState(() =>
          _contactInvitations.removeWhere((r) => r['id'] == requestId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(status == 'ACCEPTED'
              ? context.l10n.requestAccepted
              : context.l10n.requestRejected),
        ),
      );
    }
  }

  Future<void> _fetchOutgoingRequests() async {
    setState(() => _isLoadingOutgoing = true);
    final result = await ContactService.getOutgoingRequests();
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      setState(() {
        _outgoingRequests = data.map<Map<String, dynamic>>((req) {
          final receiver = req['receiver'] as Map<String, dynamic>? ?? {};
          final imageUrl =
              receiver['profilePicture']?['url']?.toString() ?? '';
          return {
            'id': req['id']?.toString() ?? '',
            'userId': receiver['id'] ?? receiver['userId'],
            'name': receiver['name']?.toString() ?? '',
            'phone': receiver['publicPhone']?.toString() ??
                receiver['phone']?.toString() ??
                '',
            'image': imageUrl,
            'isPending': true,
          };
        }).toList();
        _isLoadingOutgoing = false;
      });
    } else {
      setState(() => _isLoadingOutgoing = false);
    }
  }

  Future<void> _cancelOutgoingRequest(String requestId) async {
    final result = await ContactService.cancelRequest(requestId);
    if (result['success'] == true && mounted) {
      setState(() =>
          _outgoingRequests.removeWhere((r) => r['id'] == requestId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.requestCancelled)),
      );
    }
  }

  void _openInvitationProfile(Map<String, dynamic> item) {
    final userId = int.tryParse(
      item['userId']?.toString() ??
          item['invitedUserId']?.toString() ??
          '',
    );
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profileNotAvailable)),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarpoolProfileScreen(
          familyData: {
            'name': item['name'] ?? '',
            'image': item['image'] ?? '',
            'distance': item['distance']?.toString() ?? '',
            'info': item['address'] ?? item['phone'] ?? '',
            'sentRequest': item['isPending'] == true,
          },
          userId: userId,
        ),
      ),
    );
  }

  Future<void> _fetchIncomingCarpoolInvites() async {
    if (!mounted) return;
    setState(() => _isLoadingCarpoolInvites = true);

    final myUserId = _myUserId ?? await AppStorage.getUserId();
    final mapped = <Map<String, dynamic>>[];

    final result = await CarpoolService.getIncomingInvites();
    if (!mounted) return;
    final l10n = context.l10n;
    final defaultCarpoolName = l10n.defaultCarpoolName;
    if (result['success'] == true) {
      final records =
          CarpoolInviteHelper.extractIncomingInviteRecords(result['data']);
      for (final record in records) {
        if (!CarpoolInviteHelper.isActiveIncomingInvite(record)) {
          continue;
        }
        if (!CarpoolInviteHelper.isIncomingInviteForUser(record, myUserId)) {
          continue;
        }
        final invite = MessagesCarpoolMapper.mapIncomingCarpoolInvite(
          record,
          defaultCarpoolName: defaultCarpoolName,
          l10n: l10n,
        );
        if (invite['carpoolId'].toString().isEmpty) {
          continue;
        }
        mapped.add(invite);
      }
    }

    if (!mounted) return;
    setState(() {
      _carpoolInvitations = mapped;
      _isLoadingCarpoolInvites = false;
    });
  }

  /// Outgoing: GET getOutgoingInvites
  Future<void> _fetchOutgoingCarpoolInvites() async {
    setState(() => _isLoadingOutgoingCarpool = true);
    final result = await CarpoolService.getOutgoingInvites();

    if (result['success'] != true) {
      if (mounted) setState(() => _isLoadingOutgoingCarpool = false);
      return;
    }

    if (!mounted) return;
    final l10n = context.l10n;
    final unknownName = l10n.unknown;

    final List data = result['data'] ?? [];
    final List<Map<String, dynamic>> mapped = [];

    for (final item in data) {
      final mappedInvite = MessagesCarpoolMapper.mapOutgoingCarpoolInvite(
        item as Map<String, dynamic>,
        unknownName: unknownName,
        l10n: l10n,
      );
      if (mappedInvite != null) {
        mapped.add(mappedInvite);
      }
    }

    if (mounted) {
      setState(() {
        _outgoingCarpoolInvites = mapped;
        _isLoadingOutgoingCarpool = false;
      });
    }
  }


  Future<void> _withdrawCarpoolInvite(
      String carpoolId, String invitedUserId) async {
    if (carpoolId.isEmpty || invitedUserId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.inviteDataIncomplete)),
        );
      }
      return;
    }

    final result =
    await CarpoolService.withdrawInvite(carpoolId, invitedUserId);

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _outgoingCarpoolInvites.removeWhere((r) =>
        r['carpoolId'].toString() == carpoolId &&
            r['invitedUserId'].toString() == invitedUserId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.inviteCancelled)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? context.l10n.failedToCancelInvite),
        ),
      );
    }
  }


  Future<void> _acceptCarpoolInvite(
      Map<String, dynamic> inviteItem,
      List<String> selectedChildrenIds,
      ) async {
    final carpoolId = inviteItem['carpoolId']?.toString() ?? '';
    final inviteId = inviteItem['inviteId']?.toString() ??
        inviteItem['id']?.toString() ??
        '';

    if (carpoolId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.invalidCarpoolInvitation)),
        );
      }
      return;
    }

    if (inviteId.isNotEmpty && inviteId == carpoolId) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.invitationDataInvalid),
          ),
        );
      }
      return;
    }

    final childIds = selectedChildrenIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toList();

    if (childIds.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.pleaseSelectAtLeastOneChild)),
        );
      }
      return;
    }

    final result = await CarpoolService.acceptInvite(
      carpoolId: carpoolId,
      selectedChildrenIds: childIds,
      inviteId: inviteId.isNotEmpty ? inviteId : null,
    );

    if (result['success'] == true && mounted) {
      setState(() => _carpoolInvitations.removeWhere((r) {
            final sameCarpool = r['carpoolId']?.toString() == carpoolId;
            final sameInvite = inviteId.isNotEmpty &&
                r['inviteId']?.toString() == inviteId;
            return sameCarpool || sameInvite;
          }));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.carpoolInvitationAccepted)),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? context.l10n.failedToAcceptInvite),
        ),
      );
    }
  }


  Future<void> _declineCarpoolInvite(Map<String, dynamic> inviteItem) async {
    final carpoolId = inviteItem['carpoolId']?.toString() ?? '';
    final inviteId = inviteItem['inviteId']?.toString() ??
        inviteItem['id']?.toString() ??
        '';

    if (carpoolId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.invalidCarpoolInvitation)),
        );
      }
      return;
    }

    if (inviteId.isNotEmpty && inviteId == carpoolId) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.invitationDataInvalid),
          ),
        );
      }
      return;
    }

    final result = await CarpoolService.declineInvite(carpoolId);

    if (result['success'] == true && mounted) {
      setState(() => _carpoolInvitations.removeWhere((r) {
            final sameCarpool = r['carpoolId']?.toString() == carpoolId;
            final sameInvite = inviteId.isNotEmpty &&
                r['inviteId']?.toString() == inviteId;
            return sameCarpool || sameInvite;
          }));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.carpoolInvitationDeclined)),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(result['message'] ?? context.l10n.failedToDeclineInvite)),
      );
    }
  }

  Future<void> _showAcceptCarpoolSheet(Map<String, dynamic> inviteItem) async {
    final carpoolId = inviteItem['carpoolId']?.toString() ?? '';
    if (carpoolId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.invalidCarpoolInvitation)),
        );
      }
      return;
    }

    final response = await ChildService.getChildren();

    if (!mounted) return;

    if (response['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? context.l10n.failedToLoadChildren),
        ),
      );
      return;
    }

    final List data = response['data'] ?? [];
    final children = data
        .map((e) => ChildModel.fromJson(e as Map<String, dynamic>))
        .where((c) => c.id.isNotEmpty)
        .toList();

    if (children.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.noChildrenAddChildFirst),
        ),
      );
      return;
    }

    final selectedIds = <String>{};

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24.w,
                right: 24.w,
                top: 16.h,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5E7EB),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    context.l10n.selectChildren,
                    style: AppTextStyles.heading,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    context.l10n.chooseChildForCarpool,
                    style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF707070),
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        children: children.map((child) {
                          final isSelected = selectedIds.contains(child.id);
                          return CheckboxListItem(
                            label: child.fullName,
                            subtitle:
                            child.grade.isNotEmpty ? child.grade : null,
                            selected: isSelected,
                            onTap: () {
                              setSheetState(() {
                                isSelected
                                    ? selectedIds.remove(child.id)
                                    : selectedIds.add(child.id);
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  PrimaryButton(
                    text: context.l10n.confirm,
                    fontWeight: FontWeight.w600,
                    onPressed: selectedIds.isEmpty
                        ? null
                        : () async {
                      Navigator.pop(sheetContext);
                      await _acceptCarpoolInvite(
                        inviteItem,
                        selectedIds.toList(),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> get _filteredContactInvitationItems {
    final query = _searchQuery.toLowerCase();
    final outgoing = _outgoingRequests
        .where((item) => item['name'].toString().toLowerCase().contains(query))
        .toList();
    final incoming = _contactInvitations
        .where((item) => item['name'].toString().toLowerCase().contains(query))
        .toList();
    return [...outgoing, ...incoming];
  }

  List<Map<String, dynamic>> get _filteredCarpoolInvitationItems {
    final query = _searchQuery.toLowerCase();
    final outgoing = _outgoingCarpoolInvites
        .where((item) => item['name'].toString().toLowerCase().contains(query))
        .toList();
    final outgoingCarpoolIds = outgoing
        .map((item) => item['carpoolId']?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
    final incoming = _carpoolInvitations.where((item) {
      final carpoolId = item['carpoolId']?.toString() ?? '';
      if (carpoolId.isNotEmpty && outgoingCarpoolIds.contains(carpoolId)) {
        return false;
      }
      return item['name'].toString().toLowerCase().contains(query);
    }).toList();
    return [...outgoing, ...incoming];
  }

  Future<void> _openChat(Map<String, dynamic> chat) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          chatData: chat,
          conversationId: chat['id'],
          myUserId: _myUserId,
        ),
      ),
    );
    _fetchConversations();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _disposeSocketListeners();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9FAFB),
        elevation: 0,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: 24.w,
        title: Text(context.l10n.navInbox, style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(110.h),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
                child: _buildSearchBar(),
              ),
              SizedBox(height: 16.h),
              _buildTabsRow(context),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          MessagesChatList(
            isLoading: _isChatsTabLoading,
            chats: _chatsForList,
            onRefresh: _refreshChatsTab,
            onChatTap: _openChat,
          ),
          MessagesContactInvitationsTab(
            isLoading: _isLoadingInvitations || _isLoadingOutgoing,
            items: _filteredContactInvitationItems,
            onRefresh: () async {
              await Future.wait([
                _fetchIncomingRequests(),
                _fetchOutgoingRequests(),
              ]);
            },
            onOpenProfile: _openInvitationProfile,
            onCancelOutgoing: _cancelOutgoingRequest,
            onRespond: _respondToRequest,
          ),
          MessagesCarpoolInvitationsTab(
            isLoading: _isLoadingCarpoolInvites || _isLoadingOutgoingCarpool,
            items: _filteredCarpoolInvitationItems,
            onRefresh: () async {
              await Future.wait([
                _fetchIncomingCarpoolInvites(),
                _fetchOutgoingCarpoolInvites(),
              ]);
            },
            onOpenProfile: _openInvitationProfile,
            onWithdraw: _withdrawCarpoolInvite,
            onDecline: _declineCarpoolInvite,
            onAccept: _showAcceptCarpoolSheet,
          ),
        ],
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const AppBottomNav(currentIndex: 2)
          : null,
    );
  }

  Widget _buildSearchBar() {
    return AppTextField(
      controller: _searchCtrl,
      hintText: context.l10n.searchMessagesHint,
      fillColor: Colors.white,
      borderColor: const Color(0xFFD1D5DC),
      borderRadius: 14.r,
      prefixIcon: SvgPicture.asset(
        'assets/icons/search_outlined.svg',
        width: 20.sp,
        height: 20.sp,
        colorFilter:
        const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn),
      ),
      onChanged: _onSearchChanged,
    );
  }

  Widget _buildTabsRow(BuildContext context) {
    final tabs = [
      context.l10n.tabChats,
      context.l10n.tabContactInvitations,
      context.l10n.tabCarpoolInvitations,
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(tabs.length, (i) {
            final selected = _tabController.index == i;
            return GestureDetector(
              onTap: () => _tabController.animateTo(i),
              child: Container(
                height: 36.h,
                margin: EdgeInsets.only(right: i == tabs.length - 1 ? 0 : 7.w),
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: selected
                        ? AppColors.primary
                        : const Color(0xFFF3F4F6),
                  ),
                ),
                child: Center(
                  child: Text(
                    tabs[i],
                    style: AppTextStyles.mark.copyWith(
                      color: selected ? Colors.white : const Color(0xFF4A5565),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}