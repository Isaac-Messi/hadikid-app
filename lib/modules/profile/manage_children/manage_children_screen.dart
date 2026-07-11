import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../../data/app_data.dart';
import '../../../models/child_model.dart';
import '../../../services/child_service.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/custom_delete_dialog.dart';
import '../../child/child_card.dart';
import 'add_child_screen.dart';
import 'child_detail_screen.dart';
import 'edit_child_screen.dart';

class ManageChildrenScreen extends StatefulWidget {
  final List<ChildModel> initialChildren;
  const ManageChildrenScreen({super.key, this.initialChildren = const []});

  @override
  State<ManageChildrenScreen> createState() => _ManageChildrenScreenState();
}
class _ManageChildrenScreenState extends State<ManageChildrenScreen> {
  List<ChildModel> _children = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchChildren();
  }

  Future<void> _fetchChildren() async {
    setState(() => _isLoading = true);
    final response = await ChildService.getChildren();

    if (response['success'] == true) {
      final data = response['data'] as List<dynamic>;
      final fetchedChildren = data.map((e) => ChildModel.fromJson(e)).toList();

      setState(() {
        _children = fetchedChildren;
        AppData().children.value = fetchedChildren;
      });
    }
    setState(() => _isLoading = false);
  }

  void _applyChildUpdate(ChildModel updated) {
    setState(() {
      final index = _children.indexWhere((c) => c.id == updated.id);
      if (index != -1) {
        _children[index] = updated;
      }
    });
    AppData().children.value = List.from(_children);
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
              child: Icon(Icons.arrow_back, size: 22.sp, color: const Color(0xFF364153)),
            ),
          ),
        ),
        title: Text(l10n.myChildren, style: AppTextStyles.heading),
        actions: [
          GestureDetector(
            onTap: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddChildScreen()),
              );
              if (result != null && result is ChildModel) {
                setState(() {
                  _children.add(result);
                });
                AppData().children.value = List.from(_children);
              }
            },
            child: Container(
              margin: EdgeInsets.only(right: 24.38.w),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFFF6900), Color(0xFFF54900)],
                ),
                borderRadius: BorderRadius.circular(14.26.r),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 2.04), blurRadius: 4.07, spreadRadius: -2.04),
                  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 4.07), blurRadius: 6.11, spreadRadius: -1.02),
                ],
              ),
              child: Row(
                children: [
                  SvgPicture.asset(
                    'assets/icons/carpool_outlined.svg',
                    width: 24.sp, height: 24.sp,
                    colorFilter: const ColorFilter.mode(AppColors.white, BlendMode.srcIn),
                  ),
                  SizedBox(width: 4.w),
                  Text(l10n.addChild, style: AppTextStyles.action.copyWith(color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _children.isEmpty
          ? Center(
          child: Text(
            l10n.noChildrenAddedYet,
            textAlign: TextAlign.center,
            style: AppTextStyles.medium.copyWith(color: Colors.grey),
          ))
          : RefreshIndicator(
        onRefresh: _fetchChildren,
        child: ListView.builder(
          padding: EdgeInsets.all(16.w),
          itemCount: _children.length,
          itemBuilder: (_, i) {
            final child = _children[i];
            return Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: ChildCard(
                child: child,
                onView: () async {
                  final result = await Navigator.push<ChildModel>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChildDetailScreen(
                        child: child,
                        onDelete: () => _confirmDeleteChild(child, isFromDetailScreen: true),
                      ),
                    ),
                  );
                  if (result != null) {
                    _applyChildUpdate(result);
                  }
                },
                onEdit: () async {
                  final result = await Navigator.push<ChildModel>(
                    context,
                    MaterialPageRoute(builder: (_) => EditChildScreen(child: child)),
                  );
                  if (result != null) {
                    _applyChildUpdate(result);
                  }
                },
                onDelete: () => _confirmDeleteChild(child, isFromDetailScreen: false),
              ).animate().fadeIn(delay: (i * 80).ms, duration: 300.ms),
            );
          },
        ),
      ),
    );
  }

  void _confirmDeleteChild(ChildModel childToDelete, {bool isFromDetailScreen = false}) {
    if (_children.length <= 1) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(context.l10n.unableToDelete),
          content: Text(context.l10n.cannotDeleteLastChildMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.l10n.ok),
            ),
          ],
        ),
      );
      return;
    }

    CustomDeleteDialog.show(
      context: context,
      title: context.l10n.deleteChild,
      message: context.l10n.deleteChildConfirmMessage,
      onConfirm: () async {
        final response = await ChildService.deleteChild(childToDelete.id);
        if (response['success'] == true) {
          setState(() {
            _children.removeWhere((c) => c.id == childToDelete.id);
            final updatedList = List<ChildModel>.from(AppData().children.value);
            updatedList.removeWhere((c) => c.id == childToDelete.id);
            AppData().children.value = updatedList;
          });

          if (isFromDetailScreen && mounted) Navigator.pop(context);
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(response['message'] ?? context.l10n.failedToDelete)),
            );
          }
        }
      },
    );
  }
}