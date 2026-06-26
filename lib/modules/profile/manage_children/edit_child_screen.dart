import 'package:carpooling/core/l10n_extension.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/child_model.dart';
import '../../../services/child_service.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_snackbar.dart';
import '../../../widgets/app_text_field.dart';
import '../../../widgets/child_relationship_type.dart';

class EditChildScreen extends StatefulWidget {
  final ChildModel child;
  const EditChildScreen({super.key, required this.child});

  @override
  State<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends State<EditChildScreen> {
  final _nameCtrl = TextEditingController();
  final _schoolCtrl = TextEditingController();
  final _gradeCtrl = TextEditingController();

  late ChildRelationshipType _selectedRelationship;
  String? _photoPath;
  String? _existingPhotoId;
  String? _pickedLocalPhotoPath;
  String? _uploadedPhotoIdForPick;
  bool _isUploadingPhoto = false;
  bool _photoUploadFailed = false;
  bool _isSubmitting = false;

  bool get _canSaveChanges {
    if (_isUploadingPhoto || _isSubmitting || _photoUploadFailed) return false;
    if (_pickedLocalPhotoPath != null && _uploadedPhotoIdForPick == null) {
      return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _photoPath = widget.child.photoPath ?? widget.child.photoUrl;
    _existingPhotoId = widget.child.photoId;
    _nameCtrl.text = widget.child.fullName;
    _schoolCtrl.text = widget.child.schoolName;
    _gradeCtrl.text = widget.child.grade;
    _selectedRelationship = ChildRelationshipType.values.firstWhere(
          (e) => e.displayName.toLowerCase() == widget.child.relationship.toLowerCase(),
      orElse: () => ChildRelationshipType.values.first,
    );
  }

  Future<void> _uploadPickedPhoto(String path) async {
    setState(() {
      _isUploadingPhoto = true;
      _photoUploadFailed = false;
    });

    final uploadRes = await ChildService.uploadPhoto(path);

    if (!mounted) return;

    if (uploadRes['success'] == true) {
      final photoId =
          (uploadRes['data'] as List?)?.first?['id']?.toString();
      setState(() {
        _isUploadingPhoto = false;
        if (photoId != null && photoId.isNotEmpty) {
          _existingPhotoId = photoId;
          _uploadedPhotoIdForPick = photoId;
        } else {
          _photoUploadFailed = true;
        }
      });
      if (photoId == null || photoId.isEmpty) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.failedToUpdate,
          backgroundColor: Colors.red,
        );
      }
    } else {
      setState(() {
        _isUploadingPhoto = false;
        _photoUploadFailed = true;
      });
      AppSnackBar.show(
        context: context,
        message: uploadRes['message'] ?? context.l10n.failedToUpdate,
        backgroundColor: Colors.red,
      );
    }
  }

  Future<void> _submitEdit() async {
    if (!_canSaveChanges) return;

    if (_nameCtrl.text.trim().isEmpty ||
        _schoolCtrl.text.trim().isEmpty ||
        _gradeCtrl.text.trim().isEmpty) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.validationFillAllFields,
        backgroundColor: Colors.red,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final response = await ChildService.updateChild(
      childId: widget.child.id,
      name: _nameCtrl.text.trim(),
      schoolName: _schoolCtrl.text.trim(),
      grade: _gradeCtrl.text.trim(),
      relationship: _selectedRelationship.displayName,
      photoId: _existingPhotoId,
    );

    if (!mounted) return;
    Navigator.pop(context);
    setState(() => _isSubmitting = false);

    if (response['success'] == true) {
      final updatedChild = ChildModel.fromJson(response['data']);
      AppSnackBar.show(
        context: context,
        message: context.l10n.childUpdatedSuccess,
        backgroundColor: Colors.green,
      );
      Navigator.pop(context, updatedChild);
    } else {
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.failedToUpdate,
        backgroundColor: Colors.red,
      );
    }
  }

  Future<void> _pickPhoto() async {
    if (_isUploadingPhoto) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    setState(() {
      _photoPath = picked.path;
      _pickedLocalPhotoPath = picked.path;
      _uploadedPhotoIdForPick = null;
      _photoUploadFailed = false;
    });

    await _uploadPickedPhoto(picked.path);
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
                          shape: BoxShape.circle),
                      child: Icon(Icons.arrow_back, size: 22.sp, color: const Color(0xFF364153))))),
          title: Text(l10n.editChild, style: AppTextStyles.heading),
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2.0),
              child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2))),

      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          children: [
            _buildAvatar(l10n.changeChildPhoto),
            SizedBox(height: 24.h),

            _fieldLabel(l10n.childFullName),
            SizedBox(height: 7.21.h),
            AppTextField(
                controller: _nameCtrl,
                fillColor: Colors.white,
                borderColor:const Color(0xFFD1D5DC),
                hintText: l10n.enterChildName,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))],
                prefixIcon: SvgPicture.asset(
                    'assets/icons/person_outline.svg', width: 20.sp, height: 20.sp,
                    colorFilter: const ColorFilter.mode(AppColors.muted, BlendMode.srcIn))),

            SizedBox(height: 16.h),

            _fieldLabel(l10n.schoolName),
            SizedBox(height: 7.21.h),
            AppTextField(
                controller: _schoolCtrl,
                fillColor: Colors.white,
                borderColor:const Color(0xFFD1D5DC),
                hintText: l10n.enterSchoolName,
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s.]'))],
                prefixIcon: SvgPicture.asset(
                    'assets/icons/school_outlined.svg', width: 20.sp, height: 20.sp,
                    colorFilter: const ColorFilter.mode(AppColors.muted, BlendMode.srcIn))),

            SizedBox(height: 16.h),

            _fieldLabel(l10n.gradeClass),
            SizedBox(height: 7.21.h),
            AppTextField(
                controller: _gradeCtrl,
                fillColor: Colors.white,
                borderColor:const Color(0xFFD1D5DC),
                hintText: l10n.gradeExample,
                inputFormatters: [LengthLimitingTextInputFormatter(15)],
                prefixIcon: SvgPicture.asset(
                    'assets/icons/school_outlined.svg', width: 20.sp, height: 20.sp,
                    colorFilter: const ColorFilter.mode(AppColors.muted, BlendMode.srcIn))),

            SizedBox(height: 16.h),
            _fieldLabel(l10n.yourRelationship),
            SizedBox(height: 8.13.h),
            Container(
              decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFD1D5DC)),
                  borderRadius: BorderRadius.circular(14.r)),
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  SvgPicture.asset(
                      'assets/icons/group_outlined.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(AppColors.muted, BlendMode.srcIn)),
                  SizedBox(width: 14.w),

                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<ChildRelationshipType>(
                        isExpanded: true,
                        value: _selectedRelationship,
                        icon: const Icon(Icons.keyboard_arrow_down, color: Color(0xFF99A1AF)),
                        style: AppTextStyles.dropHitText,
                        borderRadius: BorderRadius.circular(14.r),
                        items: ChildRelationshipType.values.map((type) {
                          return DropdownMenuItem<ChildRelationshipType>(
                            value: type,
                            child: Text(
                              type.localizedLabel(context.l10n),
                              style: AppTextStyles.dropHitText.copyWith(color: AppColors.heading),
                            ),
                          );
                        }).toList(),
                        onChanged: (v) => setState(() => _selectedRelationship = v!),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    backgroundColor:const Color(0xFFE5E7EB),
                    textColor: const Color(0xFF364153),
                    text: l10n.cancel,
                    onPressed: () {
                      FocusScope.of(context).unfocus();
                      Navigator.pop(context);
                    },
                  ),
                ),

                SizedBox(width: 12.w),
                Expanded(
                  child: PrimaryButton(
                    text: l10n.saveChanges,
                    onPressed: _canSaveChanges ? _submitEdit : null,
                    isLoading: _isSubmitting,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String label) {
    return Column(
      children: [
        GestureDetector(
          onTap: _isUploadingPhoto ? null : _pickPhoto,
          child: Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3.31),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x1A000000),
                          offset: Offset(0, 3.61),
                          blurRadius: 5.41,
                          spreadRadius: -3.61),
                      BoxShadow(
                          color: Color(0x1A000000),
                          offset: Offset(0, 9.02),
                          blurRadius: 13.54,
                          spreadRadius: -2.71),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 58.r,
                    backgroundColor: const Color(0x3366B2A3),
                    backgroundImage: _photoPath != null
                        ? (_photoPath!.startsWith('http')
                        ? NetworkImage(_photoPath!) as ImageProvider
                        : FileImage(File(_photoPath!)) as ImageProvider)
                        : null,
                    child: _photoPath == null
                        ? SvgPicture.asset(
                        'assets/icons/person_outline.svg',
                        width: 58.w,
                        height: 58.w,
                        colorFilter: const ColorFilter.mode(AppColors.primary, BlendMode.srcIn)
                    )
                        : null,
                  )),
              if (_isUploadingPhoto)
                Positioned.fill(
                  child: Container(
                    margin: const EdgeInsets.all(3.31),
                    decoration: const BoxDecoration(
                      color: Color(0x99000000),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: SizedBox(
                        width: 28.w,
                        height: 28.w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3.31),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x1A000000),
                        offset: Offset(0, 3.61),
                        blurRadius: 5.41,
                        spreadRadius: -3.61),
                    BoxShadow(
                        color: Color(0x1A000000),
                        offset: Offset(0, 9.02),
                        blurRadius: 13.54,
                        spreadRadius: -2.71),
                  ],
                ),
                child:Icon(Icons.camera_alt_outlined, size: 14.sp, color: AppColors.white),
              )
            ],
          ),
        ),
        SizedBox(height: 10.h),
        Text(context.l10n.changeChildPhoto,
            style: AppTextStyles.small),
      ],
    );
  }

  Widget _fieldLabel(String text) => Align(
    alignment: Alignment.centerLeft,
    child: Text(text, style: AppTextStyles.textSmall),
  );
}