import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../services/carpool_service.dart';
import '../../widgets/app_buttons.dart';
import 'helpers/profile_carpool_invite_helper.dart';

class InviteToCarpoolScreen extends StatefulWidget {
  final int targetUserId;
  final String targetName;

  const InviteToCarpoolScreen({
    super.key,
    required this.targetUserId,
    required this.targetName,
  });

  @override
  State<InviteToCarpoolScreen> createState() => _InviteToCarpoolScreenState();
}

class _InviteToCarpoolScreenState extends State<InviteToCarpoolScreen> {
  bool _isLoading = true;
  bool _isSending = false;
  List<Map<String, dynamic>> _carpools = [];
  final Set<String> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _loadCarpools();
  }

  Future<void> _loadCarpools() async {
    setState(() => _isLoading = true);

    final results = await Future.wait([
      CarpoolService.getMyCarpools(),
      CarpoolService.getOutgoingInvites(),
    ]);

    if (!mounted) return;

    final carpoolsResult = results[0];
    final outgoingResult = results[1];

    if (carpoolsResult['success'] == true) {
      final data = carpoolsResult['data'] as List<dynamic>? ?? [];
      final outgoing = outgoingResult['success'] == true
          ? outgoingResult['data'] as List<dynamic>? ?? []
          : <dynamic>[];

      setState(() {
        _carpools = ProfileCarpoolInviteHelper.filterInvitableCarpools(
          carpools: data,
          targetUserId: widget.targetUserId,
          outgoingInvites: outgoing,
        );
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
    }
  }

  void _toggleSelection(String carpoolId) {
    setState(() {
      if (_selectedIds.contains(carpoolId)) {
        _selectedIds.remove(carpoolId);
      } else {
        _selectedIds.add(carpoolId);
      }
    });
  }

  Future<void> _sendInvites() async {
    if (_selectedIds.isEmpty || _isSending) return;

    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final failedToSendInvitation = l10n.failedToSendInvitation;

    setState(() => _isSending = true);

    var successCount = 0;
    String? lastError;

    for (final carpoolId in _selectedIds) {
      final result = await CarpoolService.inviteUserToCarpool(
        carpoolId: carpoolId,
        userId: widget.targetUserId,
      );

      if (result['success'] == true) {
        successCount++;
      } else {
        lastError = result['message']?.toString() ?? failedToSendInvitation;
      }
    }

    if (!mounted) return;

    setState(() => _isSending = false);

    if (successCount > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            successCount == 1
                ? l10n.invitationSent
                : l10n.invitationsSentCount(successCount),
          ),
        ),
      );
      navigator.pop(true);
      return;
    }

    messenger.showSnackBar(
      SnackBar(content: Text(lastError ?? failedToSendInvitation)),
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
        title: Text(context.l10n.inviteToCarpool, style: AppTextStyles.heading),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(2.h),
          child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 8.h),
            child: Text(
              context.l10n.selectCarpoolsToInvite(widget.targetName),
              style: AppTextStyles.school.copyWith(
                color: const Color(0xFF4A5565),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _carpools.isEmpty
                    ? Center(
                        child: Text(
                          context.l10n.noCarpoolsToInvite,
                          style: AppTextStyles.medium.copyWith(color: Colors.grey),
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                          horizontal: 24.w,
                          vertical: 8.h,
                        ),
                        itemCount: _carpools.length,
                        itemBuilder: (_, i) => _carpoolTile(_carpools[i]),
                      ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(24.w, 8.h, 24.w, 24.h),
            child: PrimaryButton(
              text: _selectedIds.isEmpty
                  ? context.l10n.sendInvite
                  : context.l10n.sendInviteCount(_selectedIds.length),
              isLoading: _isSending,
              onPressed: _selectedIds.isEmpty || _isSending ? null : _sendInvites,
            ),
          ),
        ],
      ),
    );
  }

  Widget _carpoolTile(Map<String, dynamic> carpool) {
    final id = carpool['id']?.toString() ?? '';
    final selected = _selectedIds.contains(id);

    return GestureDetector(
      onTap: () => _toggleSelection(id),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected ? AppColors.primary : const Color(0xFFE5E7EB),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: AppColors.softCardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22.w,
              height: 22.w,
              margin: EdgeInsets.only(top: 2.h),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(6.r),
                border: Border.all(
                  color: selected ? AppColors.primary : const Color(0xFFD1D5DC),
                  width: 1.5,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, size: 16.sp, color: Colors.white)
                  : null,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    carpool['title']?.toString() ?? context.l10n.defaultCarpoolName,
                    style: AppTextStyles.head.copyWith(height: 1.4),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    carpool['date']?.toString() ?? '',
                    style: AppTextStyles.time,
                  ),
                  if ((carpool['from']?.toString() ?? '').isNotEmpty ||
                      (carpool['to']?.toString() ?? '').isNotEmpty) ...[
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        SvgPicture.asset(
                          'assets/icons/location.svg',
                          width: 14.sp,
                          height: 14.sp,
                          colorFilter: const ColorFilter.mode(
                            Color(0xFF6A7282),
                            BlendMode.srcIn,
                          ),
                        ),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            '${carpool['from']} → ${carpool['to']}',
                            style: AppTextStyles.school.copyWith(
                              color: const Color(0xFF6A7282),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
