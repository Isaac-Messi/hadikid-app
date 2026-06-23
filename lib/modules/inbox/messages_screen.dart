import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../core/app_storage.dart';
import '../../models/child_model.dart';
import '../../services/carpool_service.dart';
import '../../services/child_service.dart';
import '../../services/contact_service.dart';
import '../../services/conversation_service.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import '../carpools/carpool_profile_screen.dart';
import '../carpools/widgets/checkbox_list_item.dart';
import 'chat_detail_screen.dart';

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

  bool _isLoading = false;
  String? _myUserId;
  List<Map<String, dynamic>> _conversations = [];

  bool _isLoadingInvitations = false;
  List<Map<String, dynamic>> _contactInvitations = [];
  List<Map<String, dynamic>> _outgoingRequests = [];
  bool _isLoadingOutgoing = false;

  List<Map<String, dynamic>> _carpoolInvitations = [];
  List<Map<String, dynamic>> _outgoingCarpoolInvites = [];
  bool _isLoadingCarpoolInvites = false;
  bool _isLoadingOutgoingCarpool = false;

  List<Map<String, dynamic>> get _filteredChats => _conversations
      .where((c) => c['name']
      .toString()
      .toLowerCase()
      .contains(_searchQuery.toLowerCase()))
      .toList();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
        length: 3, vsync: this, initialIndex: widget.initialTab);
    _loadData();
  }

  Future<void> _loadData() async {
    _myUserId = await AppStorage.getUserId();
    _fetchConversations();
    _fetchIncomingRequests();
    _fetchOutgoingRequests();
    _fetchIncomingCarpoolInvites();
    _fetchOutgoingCarpoolInvites();
  }

  String _formatAddress(Map<String, dynamic> location) {
    final parts = [
      location['addressLine1'],
      location['addressLine2'],
      location['city'],
      location['state'],
      location['zipCode'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).toList();
    return parts.join(', ');
  }

  String _formatDistance(dynamic distanceKm) {
    if (distanceKm == null) return '0 km';
    if (distanceKm is num) {
      final value = distanceKm % 1 == 0
          ? distanceKm.toInt().toString()
          : distanceKm.toString();
      return '${value}km';
    }
    return '${distanceKm}km';
  }

  Future<void> _fetchConversations() async {
    setState(() => _isLoading = true);
    final result = await ConversationService.getConversations();
    if (result['success'] == true) {
      final List data = result['data'] ?? [];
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
            preview = '📷 Photo';
          }

          final lastType = lastMsg?['type']?.toString().toUpperCase() ?? '';
          if (lastType == 'SYSTEM' ||
              lastType == 'SYSTEM_MESSAGE' ||
              lastMsg?['senderId'] == null) {
            if (preview.isEmpty) preview = 'System message';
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
    } else {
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
              ? 'Request accepted!'
              : 'Request rejected'),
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
        const SnackBar(content: Text('Request cancelled')),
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
        const SnackBar(content: Text('Profile not available')),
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
    setState(() => _isLoadingCarpoolInvites = true);
    final result = await CarpoolService.getIncomingInvites();

    if (result['success'] == true) {
      final List data = result['data'] ?? [];
      setState(() {
        _carpoolInvitations = data.map<Map<String, dynamic>>((invite) {
          final pickup = invite['pickup'] as Map<String, dynamic>? ?? {};
          final owner = invite['owner'] as Map<String, dynamic>? ??
              invite['user'] as Map<String, dynamic>? ??
              {};
          final imageUrl = owner['profilePicture']?['url']?.toString() ?? '';
          final carpoolId = invite['id']?.toString() ??
              invite['carpoolId']?.toString() ??
              '';

          return {
            'carpoolId': carpoolId,
            'userId': owner['id'] ?? owner['userId'],
            'name': owner['name']?.toString() ??
                invite['title']?.toString() ??
                'Carpool',
            'address': _formatAddress(pickup),
            'distance': _formatDistance(invite['distanceKm']),
            'image': imageUrl,
            'isPending': false,
          };
        }).toList();
        _isLoadingCarpoolInvites = false;
      });
    } else {
      setState(() => _isLoadingCarpoolInvites = false);
    }
  }

  /// Outgoing: GET getOutgoingInvites
  Future<void> _fetchOutgoingCarpoolInvites() async {
    setState(() => _isLoadingOutgoingCarpool = true);
    final result = await CarpoolService.getOutgoingInvites();

    if (result['success'] != true) {
      if (mounted) setState(() => _isLoadingOutgoingCarpool = false);
      return;
    }

    final List data = result['data'] ?? [];
    final List<Map<String, dynamic>> mapped = [];

    for (final item in data) {
      final carpool = item as Map<String, dynamic>;
      final carpoolId = carpool['id']?.toString() ?? '';
      if (carpoolId.isEmpty) continue;


      final person = carpool['user'] as Map<String, dynamic>? ??
          carpool['invitee'] as Map<String, dynamic>? ??
          {};

      final invitedUserId = person['id']?.toString() ?? '';
      if (invitedUserId.isEmpty) continue;

      final pickup = carpool['pickup'] as Map<String, dynamic>? ?? {};
      final imageUrl = person['profilePicture'] is Map
          ? person['profilePicture']['url']?.toString() ?? ''
          : '';

      mapped.add({
        'carpoolId': carpoolId,
        'invitedUserId': invitedUserId,
        'userId': person['id'],
        'name': person['name']?.toString() ?? 'Unknown',
        'address': _formatAddress(pickup),
        'distance': _formatDistance(carpool['distanceKm']),
        'image': imageUrl,
        'isPending': true,
      });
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
          const SnackBar(content: Text('Invite data incomplete')),
        );
      }
      return;
    }

    print('WITHDRAW → DELETE /carpools/$carpoolId/invites/$invitedUserId');

    final result =
    await CarpoolService.withdrawInvite(carpoolId, invitedUserId);

    print('WITHDRAW RESULT → $result');

    if (!mounted) return;

    if (result['success'] == true) {
      setState(() {
        _outgoingCarpoolInvites.removeWhere((r) =>
        r['carpoolId'].toString() == carpoolId &&
            r['invitedUserId'].toString() == invitedUserId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invite cancelled')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to cancel invite'),
        ),
      );
    }
  }


  Future<void> _acceptCarpoolInvite(
      String carpoolId,
      List<String> selectedChildrenIds,
      ) async {
    if (selectedChildrenIds.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one child')),
        );
      }
      return;
    }

    final result = await CarpoolService.acceptInvite(
      carpoolId: carpoolId,
      selectedChildrenIds: selectedChildrenIds,
    );

    if (result['success'] == true && mounted) {
      setState(() => _carpoolInvitations
          .removeWhere((r) => r['carpoolId'] == carpoolId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Carpool invitation accepted!')),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to accept invite'),
        ),
      );
    }
  }


  Future<void> _declineCarpoolInvite(String carpoolId) async {
    final result = await CarpoolService.declineInvite(carpoolId);

    if (result['success'] == true && mounted) {
      setState(() => _carpoolInvitations
          .removeWhere((r) => r['carpoolId'] == carpoolId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Carpool invitation declined')),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(result['message'] ?? 'Failed to decline invite')),
      );
    }
  }

  Future<void> _showAcceptCarpoolSheet(String carpoolId) async {
    final response = await ChildService.getChildren();

    if (!mounted) return;

    if (response['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ?? 'Failed to load children'),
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
        const SnackBar(
          content: Text('No children found. Please add a child first.'),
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
                    'Select Children',
                    style: AppTextStyles.heading,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    'Choose at least one child for this carpool',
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
                    text: 'Confirm',
                    fontWeight: FontWeight.w600,
                    onPressed: selectedIds.isEmpty
                        ? null
                        : () async {
                      Navigator.pop(sheetContext);
                      await _acceptCarpoolInvite(
                        carpoolId,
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
  void dispose() {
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
        title: Text('Messages', style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(110.h),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 8.h),
                child: _buildSearchBar(),
              ),
              SizedBox(height: 16.h),
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.transparent,
                controller: _tabController,
                padding: EdgeInsets.only(left: 24.w),
                labelPadding: EdgeInsets.symmetric(horizontal: 12.w),
                labelColor: AppColors.primary,
                unselectedLabelColor: const Color(0xFF707070),
                indicatorColor: AppColors.primary,
                indicatorWeight: 1,
                labelStyle: AppTextStyles.display,
                unselectedLabelStyle: AppTextStyles.display,
                tabs: const [
                  Tab(text: 'Chats'),
                  Tab(text: 'Contact Invitations'),
                  Tab(text: 'Carpool Invitations'),
                ],
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildChatList(),
          _buildContactInvitationList(),
          _buildCarpoolInvitationList(),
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
      hintText: 'Search messages...',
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
      onChanged: (value) => setState(() => _searchQuery = value),
    );
  }

  Widget _buildChatList() {
    if (_isLoading) {
      return RefreshIndicator(
        onRefresh: _fetchConversations,
        color: AppColors.primary,
        child: _scrollablePlaceholder(const CircularProgressIndicator()),
      );
    }

    if (_conversations.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchConversations,
        color: AppColors.primary,
        child: _scrollablePlaceholder(
          Text('No conversations yet', style: AppTextStyles.school),
        ),
      );
    }

    final chats = _filteredChats;

    return RefreshIndicator(
      onRefresh: _fetchConversations,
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
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatDetailScreen(
                    chatData: c,
                    conversationId: c['id'],
                    myUserId: _myUserId,
                  ),
                ),
              );
              _fetchConversations();
            },
            child: Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFCFCFC),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24.r,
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
                                '📷 Photo',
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

  Widget _buildContactInvitationList() {
    Future<void> refresh() async {
      await Future.wait([
        _fetchIncomingRequests(),
        _fetchOutgoingRequests(),
      ]);
    }

    if (_isLoadingInvitations || _isLoadingOutgoing) {
      return RefreshIndicator(
        onRefresh: refresh,
        color: AppColors.primary,
        child: _scrollablePlaceholder(const CircularProgressIndicator()),
      );
    }

    final outgoing = _outgoingRequests
        .where((item) => item['name']
        .toString()
        .toLowerCase()
        .contains(_searchQuery.toLowerCase()))
        .toList();

    final incoming = _contactInvitations
        .where((item) => item['name']
        .toString()
        .toLowerCase()
        .contains(_searchQuery.toLowerCase()))
        .toList();

    final allItems = [...outgoing, ...incoming];

    if (allItems.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        color: AppColors.primary,
        child: _scrollablePlaceholder(
          Text('No contact invitations', style: AppTextStyles.school),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        itemCount: allItems.length,
        itemBuilder: (_, i) {
          final item = allItems[i];
          final isPending = item['isPending'] == true;
          final imageUrl = item['image']?.toString() ?? '';

          return GestureDetector(
            onTap: () => _openInvitationProfile(item),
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
                            Text(item['name'],
                                style: AppTextStyles.social
                                    .copyWith(color: const Color(0xFF0C0C0C))),
                            SizedBox(height: 4.h),
                            Text(item['phone'],
                                style: AppTextStyles.hintText
                                    .copyWith(color: const Color(0xFF707070))),
                          ],
                        ),
                      ),
                      if (isPending)
                        GestureDetector(
                          onTap: () => _cancelOutgoingRequest(item['id']),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 12.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD8D8),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child:
                            Text('Pending', style: AppTextStyles.pending),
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
                                    color: Color(0xFFF53838)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r)),
                              ),
                              onPressed: () =>
                                  _respondToRequest(item['id'], 'DECLINED'),
                              child: Text('Delete',
                                  style: AppTextStyles.display.copyWith(
                                      color: const Color(0xFFF53838))),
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
                                    borderRadius: BorderRadius.circular(12.r)),
                              ),
                              onPressed: () =>
                                  _respondToRequest(item['id'], 'ACCEPTED'),
                              child: Text('Confirm',
                                  style: AppTextStyles.display
                                      .copyWith(color: Colors.white)),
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

  Widget _buildCarpoolInvitationList() {
    Future<void> refresh() async {
      await Future.wait([
        _fetchIncomingCarpoolInvites(),
        _fetchOutgoingCarpoolInvites(),
      ]);
    }

    if (_isLoadingCarpoolInvites || _isLoadingOutgoingCarpool) {
      return RefreshIndicator(
        onRefresh: refresh,
        color: AppColors.primary,
        child: _scrollablePlaceholder(const CircularProgressIndicator()),
      );
    }

    final outgoing = _outgoingCarpoolInvites
        .where((item) => item['name']
        .toString()
        .toLowerCase()
        .contains(_searchQuery.toLowerCase()))
        .toList();

    final incoming = _carpoolInvitations
        .where((item) => item['name']
        .toString()
        .toLowerCase()
        .contains(_searchQuery.toLowerCase()))
        .toList();

    final allItems = [...outgoing, ...incoming];

    if (allItems.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        color: AppColors.primary,
        child: _scrollablePlaceholder(
          Text('No carpool invitations', style: AppTextStyles.school),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
        itemCount: allItems.length,
        itemBuilder: (_, i) {
          final item = allItems[i];
          final isPending = item['isPending'] == true;
          final imageUrl = item['image']?.toString() ?? '';

          return GestureDetector(
            onTap: () => _openInvitationProfile(item),
            behavior: HitTestBehavior.opaque,
            child: Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFFFCFCFC),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 32.r,
                        backgroundColor: const Color(0xFFEEEEEE),
                        backgroundImage: imageUrl.startsWith('http')
                            ? NetworkImage(imageUrl)
                            : null,
                        child: imageUrl.startsWith('http')
                            ? null
                            : SvgPicture.asset(
                          'assets/icons/person_outline.svg',
                          width: 32.w,
                          height: 32.h,
                          colorFilter: const ColorFilter.mode(
                              Colors.grey, BlendMode.srcIn),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item['name'].toString(),
                                    style: AppTextStyles.social.copyWith(
                                        color: const Color(0xFF0C0C0C)),
                                  ),
                                ),
                                if (isPending)
                                  GestureDetector(
                                    onTap: () => _withdrawCarpoolInvite(
                                      item['carpoolId'].toString(),
                                      item['invitedUserId'].toString(),
                                    ),
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 12.w, vertical: 4.h),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFD8D8),
                                        borderRadius:
                                        BorderRadius.circular(10.r),
                                      ),
                                      child: Text('Pending',
                                          style: AppTextStyles.pending),
                                    ),
                                  )
                                else
                                  Text(
                                    item['distance'].toString(),
                                    style: AppTextStyles.hintText.copyWith(
                                        color: const Color(0xFF0C0C0C)),
                                  ),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/location.svg',
                                  width: 24.sp,
                                  height: 24.sp,
                                  colorFilter: const ColorFilter.mode(
                                      Color(0xFF2A2B2D), BlendMode.srcIn),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Text(
                                    item['address'].toString(),
                                    style: AppTextStyles.address,
                                    maxLines: 2,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
                                    color: Color(0xFFF53838)),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r)),
                              ),
                              onPressed: () =>
                                  _declineCarpoolInvite(item['carpoolId']),
                              child: Text(
                                'Delete',
                                style: AppTextStyles.display
                                    .copyWith(color: const Color(0xFFF53838)),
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
                                    borderRadius: BorderRadius.circular(12.r)),
                              ),
                              onPressed: () => _showAcceptCarpoolSheet(
                                item['carpoolId'].toString(),
                              ),
                              child: Text(
                                'Confirm',
                                style: AppTextStyles.display
                                    .copyWith(color: const Color(0xFFFCFCFC)),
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