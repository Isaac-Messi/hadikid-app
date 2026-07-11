import 'package:carpooling/core/l10n_extension.dart';
import 'dart:io';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../../data/app_data.dart';
import '../../../models/child_model.dart';
import '../../../services/child_service.dart';
import '../../../widgets/app_buttons.dart';
import 'edit_child_screen.dart';

class ChildDetailScreen extends StatefulWidget {
  final ChildModel child;
  final VoidCallback onDelete;

  const ChildDetailScreen({
    super.key,
    required this.child,
    required this.onDelete,
  });

  @override
  State<ChildDetailScreen> createState() => _ChildDetailScreenState();
}
class _ChildDetailScreenState extends State<ChildDetailScreen> {
  late ChildModel _currentChild;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _currentChild = widget.child;
    _fetchChildDetail();
  }

  Future<void> _fetchChildDetail() async {
    setState(() => _isLoading = true);
    final response = await ChildService.getChildById(_currentChild.id);
    if (response['success'] == true) {
      final data = response['data'] as Map<String, dynamic>;
      setState(() => _currentChild = ChildModel.fromJson(data));
    }
    setState(() => _isLoading = false);
  }

  Future<void> _goToEdit() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditChildScreen(child: _currentChild)),
    );
    if (result != null && result is ChildModel) {
      setState(() {
        _currentChild = result;
        final currentList = List<ChildModel>.from(AppData().children.value);
        final index = currentList.indexWhere((c) => c.id == _currentChild.id);
        if (index != -1) { currentList[index] = result;
          AppData().children.value = currentList;
        }
      });
    }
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
            onTap: () => Navigator.pop(context, _currentChild),
            child: Container(
              decoration: const BoxDecoration(color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              child: Icon(Icons.arrow_back, size: 22.sp, color: const Color(0xFF364153)),
            ),
          ),
        ),
        title: Text(l10n.childDetails, style: AppTextStyles.heading),
        actions: [
          GestureDetector(
            onTap: _goToEdit,
            child: Container(
              margin: EdgeInsets.only(right: 24.38.w),
              padding: EdgeInsets.all(10.w),
              decoration: const BoxDecoration(color: Color(0xFFDBEAFE), shape: BoxShape.circle),
              child: SvgPicture.asset(
                'assets/icons/edit_outlined.svg',
                width: 20.sp, height: 20.sp,
                colorFilter: const ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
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
          : SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3.31),
                boxShadow: const [
                  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 3.61), blurRadius: 5.41, spreadRadius: -3.61),
                  BoxShadow(color: Color(0x1A000000), offset: Offset(0, 9.02), blurRadius: 13.54, spreadRadius: -2.71),
                ],
              ),
              child: CircleAvatar(
                radius: 58.r,
                backgroundColor: const Color(0x3366B2A3),
                backgroundImage: (_currentChild.photoUrl != null && _currentChild.photoUrl!.isNotEmpty)
                    ? NetworkImage(_currentChild.photoUrl!) as ImageProvider
                    : (_currentChild.photoPath != null && _currentChild.photoPath!.isNotEmpty
                    ? FileImage(File(_currentChild.photoPath!)) as ImageProvider
                    : null),
                child: (_currentChild.photoUrl == null && _currentChild.photoPath == null)
                    ? SvgPicture.asset(
                  'assets/icons/person_outline.svg',
                  width: 58.w, height: 58.w,
                  colorFilter: const ColorFilter.mode(AppColors.primary, BlendMode.srcIn),
                )
                    : null,
              ),
            ),
            SizedBox(height: 16.h),
            Text(_currentChild.fullName, style: AppTextStyles.heading),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(20.r),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/icons/group_outlined.svg',
                    width: 16.sp, height: 16.sp,
                    colorFilter: const ColorFilter.mode(Color(0xFF66B2A3), BlendMode.srcIn),
                  ),
                  SizedBox(width: 8.w),
                  Text(l10n.addedByRelationship(_currentChild.relationship),
                      style: AppTextStyles.mark.copyWith(color: const Color(0xFF66B2A3))),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            _detailItem(
              svgPath: 'assets/icons/school_outlined.svg',
              iconColor: const Color(0xFF009966),
              backgroundColor: const Color(0xFFDBEAFE),
              label: l10n.school,
              value: _currentChild.schoolName,
            ),
            _detailItem(
              svgPath: 'assets/icons/school_outlined.svg',
              iconColor: const Color(0xFF9810FA),
              backgroundColor: const Color(0xFFF3E8FF),
              label: l10n.gradeClass,
              value: _currentChild.grade,
            ),
            _detailItem(
              svgPath: 'assets/icons/carpool_outlined.svg',
              iconColor: const Color(0xFFE17100),
              backgroundColor: const Color(0xFFFEF3C6),
              label: l10n.yourRelationship,
              value: _currentChild.relationship,
            ),
            SizedBox(height: 45.h),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    text: l10n.editDetails,
                    icon: SvgPicture.asset(
                      'assets/icons/edit_outlined.svg',
                      width: 20.sp, height: 20.sp,
                      colorFilter: const ColorFilter.mode(AppColors.white, BlendMode.srcIn),
                    ),
                    onPressed: _goToEdit,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: DangerButton(
                    text: l10n.deleteChild,
                    icon: SvgPicture.asset(
                      'assets/icons/delete_outline.svg',
                      width: 20.sp, height: 20.sp,
                      colorFilter: const ColorFilter.mode(AppColors.danger, BlendMode.srcIn),
                    ),
                    onPressed: widget.onDelete,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailItem({
    required String svgPath,
    required Color iconColor,
    required Color backgroundColor,
    required String label,
    required String value,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.23.r),
        boxShadow: const [
          BoxShadow(color: Color(0x1A000000), offset: Offset(0, 3.61), blurRadius: 5.41, spreadRadius: -3.61),
          BoxShadow(color: Color(0x1A000000), offset: Offset(0, 9.02), blurRadius: 13.54, spreadRadius: -2.71),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
            child: SvgPicture.asset(
              svgPath, width: 18.sp, height: 18.sp,
              colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
            ),
          ),
          SizedBox(width: 16.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565))),
              Text(value, style: AppTextStyles.head.copyWith(height: 1.55)),
            ],
          ),
        ],
      ),
    );
  }
}