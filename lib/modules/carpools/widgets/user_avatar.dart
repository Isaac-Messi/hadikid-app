import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import '../../../services/profile_service.dart';

class UserAvatar extends StatefulWidget {
  final int? userId;
  final String? imageUrl;
  final String? fallbackName;
  final double radius;

  const UserAvatar({
    super.key,
    required this.userId,
    this.imageUrl,
    this.fallbackName,
    required this.radius,
  });

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  String? _loadedUrl;

  @override
  void initState() {
    super.initState();
    _resolveImage();
  }

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.imageUrl != widget.imageUrl) {
      _resolveImage();
    }
  }

  Future<void> _resolveImage() async {
    final direct = widget.imageUrl?.trim() ?? '';
    if (direct.startsWith('http')) {
      if (mounted) setState(() => _loadedUrl = direct);
      return;
    }

    final userId = widget.userId;
    if (userId == null) return;

    final result = await ProfileService.getUserProfile(userId);
    if (!mounted || result['success'] != true) return;

    final data = result['data'] as Map<String, dynamic>? ?? {};
    final url = data['profilePicture']?['url']?.toString() ?? '';

    if (url.startsWith('http') && mounted) {
      setState(() => _loadedUrl = url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.fallbackName ?? '';
    final hasImage = _loadedUrl != null && _loadedUrl!.startsWith('http');

    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: const Color(0xFFF3F4F6),
      backgroundImage: hasImage ? NetworkImage(_loadedUrl!) : null,
      child: hasImage
          ? null
          : (name.isNotEmpty
          ? Text(
        name[0].toUpperCase(),
        style: AppTextStyles.medium.copyWith(
          color: AppColors.primary,
          fontSize: widget.radius * 0.85,
        ),
      )
          : SvgPicture.asset(
        'assets/icons/person_outline.svg',
        width: widget.radius,
        height: widget.radius,
        colorFilter: const ColorFilter.mode(
          AppColors.primary,
          BlendMode.srcIn,
        ),
      )),
    );
  }
}