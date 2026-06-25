import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../carpools/carpool_profile_screen.dart';
import '../carpools/widgets/user_avatar.dart';
import '../../services/conversation_service.dart';

class ConversationMembersScreen extends StatefulWidget {
  final String conversationId;

  const ConversationMembersScreen({
    super.key,
    required this.conversationId,
  });

  @override
  State<ConversationMembersScreen> createState() =>
      _ConversationMembersScreenState();
}

class _ConversationMembersScreenState extends State<ConversationMembersScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  List<Map<String, dynamic>> _participants = [];

  @override
  void initState() {
    super.initState();
    _fetchMembers();
  }

  Future<void> _fetchMembers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result =
        await ConversationService.getConversationById(widget.conversationId);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      final participants = data['participants'] as List<dynamic>? ?? [];

      setState(() {
        _participants = participants
            .map((p) => Map<String, dynamic>.from(p as Map))
            .toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage =
            result['message']?.toString() ?? context.l10n.somethingWentWrong;
        _isLoading = false;
      });
    }
  }

  String _roleLabel(String? role) {
    final l10n = context.l10n;
    switch (role?.toUpperCase()) {
      case 'ADMIN':
        return l10n.chatRoleAdmin;
      default:
        return l10n.member;
    }
  }

  void _openMemberProfile(Map<String, dynamic> participant) {
    final userId = participant['id'];
    final parsedUserId =
        userId is int ? userId : int.tryParse(userId?.toString() ?? '');
    if (parsedUserId == null) return;

    final name = participant['name']?.toString() ?? context.l10n.userLabel;
    final imageUrl =
        participant['profilePicture']?['url']?.toString() ?? '';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarpoolProfileScreen(
          userId: parsedUserId,
          familyData: {
            'name': name,
            'image': imageUrl,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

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
        title: Text(l10n.members, style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.medium,
                    ),
                  ),
                )
              : _participants.isEmpty
                  ? Center(
                      child: Text(
                        l10n.noMembersFound,
                        style: AppTextStyles.school.copyWith(color: Colors.grey),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _fetchMembers,
                      color: AppColors.primary,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.all(16.w),
                        itemCount: _participants.length,
                        itemBuilder: (_, i) {
                          final participant = _participants[i];
                          final name = participant['name']?.toString() ??
                              l10n.userLabel;
                          final role = participant['role']?.toString();
                          final imageUrl = participant['profilePicture']?['url']
                                  ?.toString() ??
                              '';
                          final userId = participant['id'];
                          final parsedUserId = userId is int
                              ? userId
                              : int.tryParse(userId?.toString() ?? '');
                          final isAdmin = role?.toUpperCase() == 'ADMIN';

                          return GestureDetector(
                            onTap: () => _openMemberProfile(participant),
                            child: Container(
                              margin: EdgeInsets.only(bottom: 12.h),
                              padding: EdgeInsets.symmetric(
                                horizontal: 16.w,
                                vertical: 14.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14.r),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                                boxShadow: AppColors.softCardShadow,
                              ),
                              child: Row(
                                children: [
                                  UserAvatar(
                                    userId: parsedUserId,
                                    imageUrl: imageUrl,
                                    fallbackName: name,
                                    radius: 24.r,
                                  ),
                                  SizedBox(width: 14.w),
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: AppTextStyles.name.copyWith(
                                        color: const Color(0xFF101828),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isAdmin
                                          ? const Color(0xFFD0FAE5)
                                          : const Color(0xFFF3F4F6),
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Text(
                                      _roleLabel(role),
                                      style: AppTextStyles.status.copyWith(
                                        color: isAdmin
                                            ? AppColors.primary
                                            : const Color(0xFF4A5565),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                              .animate()
                              .fadeIn(delay: (i * 60).ms, duration: 300.ms);
                        },
                      ),
                    ),
    );
  }
}
