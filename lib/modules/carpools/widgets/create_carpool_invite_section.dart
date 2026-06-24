import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import ' invited_parent_card.dart';
import '../../../widgets/app_buttons.dart';
import '../carpool_profile_screen.dart';
import '../models/invited_parent_item.dart';

class CreateCarpoolInviteSection extends StatelessWidget {
  final List<InvitedParentItem> invitedParents;
  final List<InvitedParentItem> pendingInvites;
  final Set<int> withdrawingIndexes;
  final VoidCallback onInviteTap;
  final void Function(int index) onRemove;

  const CreateCarpoolInviteSection({
    super.key,
    required this.invitedParents,
    required this.pendingInvites,
    required this.withdrawingIndexes,
    required this.onInviteTap,
    required this.onRemove,
  });

  void _openParentProfile(BuildContext context, InvitedParentItem parent) {
    final userId = int.tryParse(parent.userId?.toString() ?? '');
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
          userId: userId,
          familyData: {
            'name': parent.name,
            'image': parent.imageUrl,
            'distance': '',
            'info': parent.children,
            'sentRequest': true,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (pendingInvites.isNotEmpty) ...[
          Text(
            context.l10n.invitedParentsCount(pendingInvites.length),
            style: AppTextStyles.mark.copyWith(
              color: const Color(0xFF364153),
            ),
          ),
          SizedBox(height: 12.h),
          ...pendingInvites.map((parent) {
            final index = invitedParents.indexOf(parent);
            return InvitedParentCard(
              parent: parent,
              isWithdrawing: withdrawingIndexes.contains(index),
              onRemove: () => onRemove(index),
              onTap: () => _openParentProfile(context, parent),
            );
          }),
          SizedBox(height: 12.h),
        ],
        OutlineButton2(
          text: context.l10n.inviteNearbyParents,
          onPressed: onInviteTap,
          borderColor: const Color(0xFF66B2A3),
          fontWeight: FontWeight.w600,
          icon: SvgPicture.asset(
            'assets/icons/carpool_outlined.svg',
            width: 20.sp,
            height: 20.sp,
            colorFilter: const ColorFilter.mode(
              Color(0xFF66B2A3),
              BlendMode.srcIn,
            ),
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          context.l10n.inviteContactsWithChildrenOnly,
          textAlign: TextAlign.center,
          style: AppTextStyles.notice,
        ),
        SizedBox(height: 24.h),
      ],
    );
  }
}