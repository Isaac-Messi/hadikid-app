import 'dart:io';
import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:carpooling/widgets/app_text_field.dart';
import 'package:carpooling/widgets/places_autocomplete_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_storage.dart';
import '../../core/app_settings.dart';
import '../../models/profile_model.dart';
import '../../services/child_service.dart';
import '../../services/places_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../carpools/place_picker_map_screen.dart';

class EditProfileScreen extends StatefulWidget {
  final ProfileModel profile;

  const EditProfileScreen({super.key, required this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _schoolCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _emergencyCtrl;
  late final TextEditingController _addressLine1Ctrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _stateCtrl;
  late final TextEditingController _countryCtrl;
  late final TextEditingController _zipCtrl;

  String? _photoPath;
  String? _photoId;
  String? _pickedLocalPhotoPath;
  String? _uploadedPhotoIdForPick;
  double? _latitude;
  double? _longitude;
  bool _isGettingLocation = false;
  bool _isUploadingPhoto = false;
  bool _photoUploadFailed = false;
  bool _isSubmitting = false;
  bool _emailVerifiedUiLocked = false;
  bool _isRequestingEmailVerification = false;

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
    final p = widget.profile;
    _nameCtrl         = TextEditingController(text: p.name ?? '');
    _emailCtrl        = TextEditingController(text: p.email ?? '');
    _bioCtrl          = TextEditingController(text: p.bio ?? '');
    _schoolCtrl = TextEditingController(text: p.schoolName ?? '');
    _emergencyCtrl    = TextEditingController(text: p.emergencyPhone ?? '');
    _addressCtrl      = TextEditingController(text: p.location?.displayAddress ?? '');
    _addressLine1Ctrl = TextEditingController(text: p.location?.addressLine1 ?? '');
    _cityCtrl         = TextEditingController(text: p.location?.city ?? '');
    _stateCtrl        = TextEditingController(text: p.location?.state ?? '');
    _countryCtrl      = TextEditingController(text: p.location?.country ?? '');
    _zipCtrl          = TextEditingController(text: p.location?.zipCode ?? '');
    _photoPath        = p.profilePictureUrl;
    _photoId          = p.profilePictureId;
    _latitude  = p.location?.latitude;
    _longitude = p.location?.longitude;

    _emailVerifiedUiLocked = p.isEmailVerified == true;
    _syncEmailVerifiedFromDeepLink();
  }

  Future<void> _syncEmailVerifiedFromDeepLink() async {
    final fromLink = await AppStorage.takePendingEmailVerified();
    if (!mounted) return;
    if (fromLink) {
      setState(() => _emailVerifiedUiLocked = true);
    }
  }

  Future<void> _requestEmailVerification() async {
    if (_isRequestingEmailVerification) return;
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) return;

    setState(() => _isRequestingEmailVerification = true);
    try {
      final res = await ProfileService.requestEmailConnection(email: email);
      if (!mounted) return;
      AppSnackBar.show(
        context: context,
        message: res['message']?.toString() ??
            (res['success'] == true
                ? context.l10n.verificationEmailSent
                : context.l10n.somethingWentWrong),
        backgroundColor: res['success'] == true ? Colors.green : Colors.red,
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context: context,
        message: context.l10n.somethingWentWrong,
        backgroundColor: Colors.red,
      );
    } finally {
      if (mounted) setState(() => _isRequestingEmailVerification = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _bioCtrl.dispose();
    _schoolCtrl.dispose();
    _emergencyCtrl.dispose();
    _addressCtrl.dispose();
    _addressLine1Ctrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _countryCtrl.dispose();
    _zipCtrl.dispose();
    super.dispose();
  }

  Future<void> _uploadPickedPhoto(String path) async {
    setState(() {
      _isUploadingPhoto = true;
      _photoUploadFailed = false;
    });

    final uploadRes = await ChildService.uploadPhoto(path);

    if (!mounted) return;

    if (uploadRes['success'] == true) {
      final uploadedId =
          (uploadRes['data'] as List?)?.first?['id']?.toString();
      setState(() {
        _isUploadingPhoto = false;
        if (uploadedId != null && uploadedId.isNotEmpty) {
          _photoId = uploadedId;
          _uploadedPhotoIdForPick = uploadedId;
        } else {
          _photoUploadFailed = true;
        }
      });
      if (uploadedId == null || uploadedId.isEmpty) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.failedToUpdateProfile,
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
        message: uploadRes['message'] ?? context.l10n.failedToUpdateProfile,
        backgroundColor: Colors.red,
      );
    }
  }

  Future<void> _pickPhoto() async {
    if (_isUploadingPhoto) return;

    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;

    setState(() {
      _photoPath = picked.path;
      _pickedLocalPhotoPath = picked.path;
      _uploadedPhotoIdForPick = null;
      _photoUploadFailed = false;
    });

    await _uploadPickedPhoto(picked.path);
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.locationServiceDisabled,
          backgroundColor: Colors.red,
        );
      }
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          AppSnackBar.show(
            context: context,
            message: context.l10n.locationPermissionDenied,
            backgroundColor: Colors.red,
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.locationPermissionPermanentlyDenied,
          backgroundColor: Colors.red,
        );
      }
      return;
    }

    setState(() => _isGettingLocation = true);

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: AppSettings.instance.locationSettings,
      );

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        setState(() {
          _latitude  = position.latitude;
          _longitude = position.longitude;

          final addressParts = [
            place.street,
            place.subLocality,
            place.locality,
          ].where((e) => e != null && e.isNotEmpty).join(', ');

          _addressCtrl.text      = addressParts;
          _addressLine1Ctrl.text = (place.street?.trim().isNotEmpty == true)
              ? place.street!.trim()
              : (place.subLocality ?? place.locality ?? '').trim();
          _cityCtrl.text         = place.locality ?? '';
          _stateCtrl.text        = place.administrativeArea ?? '';
          _countryCtrl.text      = place.country ?? '';
          _zipCtrl.text          = place.postalCode ?? '';
          _isGettingLocation     = false;
        });
      }
    } catch (e) {
      setState(() => _isGettingLocation = false);
      if (mounted) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.failedToGetLocation,
          backgroundColor: Colors.red,
        );
      }
    }
  }

  void _save() async {
    if (!_canSaveChanges) return;

    setState(() => _isSubmitting = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    final response = await ProfileService.updateProfile(
      name: _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      bio: _bioCtrl.text.trim(),
      schoolName: _schoolCtrl.text.trim(),
      emergencyPhone: _emergencyCtrl.text.trim(),
      profilePicture: _pickedLocalPhotoPath != null ? _photoId : null,
      address: _buildAddressPayload(),
    );

    if (!mounted) return;
    context.pop();
    setState(() => _isSubmitting = false);

    if (response['success'] == true) {
      final name = _nameCtrl.text.trim();
      await AppStorage.saveUserName(name);
      if (!mounted) return;

      AppSnackBar.show(
        context: context,
        message: context.l10n.profileUpdatedSuccess,
        backgroundColor: Colors.green,
      );
      Navigator.pop(context, true);
    } else {
      if (!mounted) return;
      AppSnackBar.show(
        context: context,
        message: response['message'] ?? context.l10n.failedToUpdateProfile,
        backgroundColor: Colors.red,
      );
    }
  }

  Future<void> _openAddressPicker() async {
    final selected = await Navigator.push<SelectedPlace>(
      context,
      MaterialPageRoute(
        builder: (_) => PlacePickerMapScreen(
          title: context.l10n.selectAddress,
          initialQuery: _addressCtrl.text,
          initialLat: _latitude,
          initialLng: _longitude,
        ),
      ),
    );

    if (!mounted || selected == null) return;

    setState(() {
      _latitude = selected.latitude;
      _longitude = selected.longitude;

      _addressCtrl.text = selected.address;
      _addressLine1Ctrl.text = _primaryAddressLine(selected);
      _cityCtrl.text = selected.city ?? '';
      _stateCtrl.text = selected.state ?? '';
      _countryCtrl.text = selected.country ?? '';
      _zipCtrl.text = selected.zipCode ?? '';
    });
  }

  String _primaryAddressLine(SelectedPlace place) {
    final line1 = place.address.split(',').first.trim();
    return line1.isNotEmpty ? line1 : place.address.trim();
  }

  Map<String, dynamic> _buildAddressPayload() {
    final line1 = _addressLine1Ctrl.text.trim().isNotEmpty
        ? _addressLine1Ctrl.text.trim()
        : _addressCtrl.text.split(',').first.trim();

    return {
      if (line1.isNotEmpty) 'addressLine1': line1,
      if (_cityCtrl.text.isNotEmpty) 'city': _cityCtrl.text.trim(),
      if (_stateCtrl.text.isNotEmpty) 'state': _stateCtrl.text.trim(),
      if (_countryCtrl.text.isNotEmpty) 'country': _countryCtrl.text.trim(),
      if (_zipCtrl.text.isNotEmpty) 'zipCode': _zipCtrl.text.trim(),
      if (_latitude != null) 'latitude': _latitude,
      if (_longitude != null) 'longitude': _longitude,
    };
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
                          color: Color(0xFFF3F4F6), shape: BoxShape.circle),
                      child: Icon(Icons.arrow_back, size: 22.sp,
                          color: const Color(0xFF364153))))),
          title: Text(l10n.editProfile, style: AppTextStyles.heading),
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2.0),
              child: Divider(color: Colors.grey.shade300, height: 2, thickness: 2))),

      body: SingleChildScrollView(
        padding: EdgeInsets.all(20.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Avatar ──
            Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3.31),
                          boxShadow: const [
                            BoxShadow(color: Color(0x1A000000), offset: Offset(0, 3.61), blurRadius: 5.41),
                            BoxShadow(color: Color(0x1A000000), offset: Offset(0, 9.02), blurRadius: 13.54),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 65.r,
                          backgroundColor: const Color(0x3366B2A3),
                          backgroundImage: _photoPath != null
                              ? (_photoPath!.startsWith('assets/')
                              ? AssetImage(_photoPath!) as ImageProvider
                              : _photoPath!.startsWith('http')
                              ? NetworkImage(_photoPath!) as ImageProvider
                              : FileImage(File(_photoPath!)))
                              : null,
                          child: _photoPath == null
                              ? SvgPicture.asset('assets/icons/person_outline.svg',
                              width: 65.w, height: 65.w,
                              colorFilter: const ColorFilter.mode(
                                  AppColors.primary, BlendMode.srcIn))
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
                    GestureDetector(
                        onTap: _isUploadingPhoto ? null : _pickPhoto,
                        child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3.31)),
                            child: Icon(Icons.camera_alt_outlined,
                                size: 14.sp, color: Colors.white))),
                  ],
                )),
            SizedBox(height: 8.h),
            Center(
                child: Text(
                  l10n.clickCameraToChangePhoto,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.school.copyWith(
                      color: const Color(0xFF4A5565)),
                )),
            SizedBox(height: 24.h),

            _buildField(l10n.fullName,         _nameCtrl,    'assets/icons/person_outline.svg',
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]'))]),

            _buildLabel(l10n.email),
            SizedBox(height: 8.h),
            AppTextField(
              hintText: l10n.email,
              borderColor: const Color(0xFFD1D5DC),
              borderRadius: 14.23.r,
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              readOnly: _emailVerifiedUiLocked,
              fillColor: const Color(0xFFF9FAFB),
              prefixIcon: Padding(
                padding: const EdgeInsets.all(0),
                child: SvgPicture.asset(
                  'assets/icons/email_outlined.svg',
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF99A1AF),
                    BlendMode.srcIn,
                  ),
                  width: 20.sp,
                  height: 20.sp,
                ),
              ),
              suffixIcon: _emailVerifiedUiLocked
                  ? null
                  : GestureDetector(
                      onTap: _requestEmailVerification,
                      child: Padding(
                        padding: EdgeInsets.all(12.w),
                        child: _isRequestingEmailVerification
                            ? SizedBox(
                                width: 18.w,
                                height: 18.w,
                                child: const CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 18.sp,
                                color: AppColors.primary,
                              ),
                      ),
                    ),
            ),
            SizedBox(height: 14.h),

            // Phone — readonly
            _buildLabel(l10n.phoneNumber),
            SizedBox(height: 8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(14.23.r),
                  border: Border.all(color: const Color(0xFFD1D5DC))),
              child: Row(
                children: [
                  SvgPicture.asset('assets/icons/phone_outlined.svg', width: 20.sp, height: 20.sp,
                      colorFilter: const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn)),
                  SizedBox(width: 12.w),
                  Text(widget.profile.phone ?? '',
                    style: AppTextStyles.buttonText.copyWith(color: const Color(0xFF99A1AF)),
                  ),
                ],
              ),
            ),

            SizedBox(height: 12.h),

            _buildLabel(l10n.address),
            SizedBox(height: 8.h),
            AppTextField(
              hintText: l10n.tapToSelectAddress,
              borderColor: const Color(0xFFD1D5DC),
              borderRadius: 14.23.r,
              controller: _addressCtrl,
              fillColor: const Color(0xFFF9FAFB),
              readOnly: true,
              onTap: _openAddressPicker,
              prefixIcon: Padding(
                padding: const EdgeInsets.all(0),
                child: SvgPicture.asset(
                  'assets/icons/location.svg',
                  colorFilter: const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn),
                  width: 20.sp,
                  height: 20.sp,
                ),
              ),
              suffixIcon: GestureDetector(
                onTap: _isGettingLocation ? null : _getCurrentLocation,  // optional GPS
                child: _isGettingLocation
                    ? Padding(
                  padding: EdgeInsets.all(12.w),
                  child: SizedBox(
                    width: 20.w,
                    height: 20.w,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
                    : Icon(Icons.my_location, size: 20.sp, color: const Color(0xFF99A1AF)),
              ),
            ),

            SizedBox(height: 14.h),

            _buildLabel(l10n.schoolName),
            SizedBox(height: 8.h),
            PlacesAutocompleteField(
              controller: _schoolCtrl,
              hintText: l10n.enterSchoolName,
              mode: PlacesSearchMode.school,
              fillColor: const Color(0xFFF9FAFB),
              borderColor: const Color(0xFFD1D5DC),
              borderRadius: 14.23.r,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s.]')),
              ],
              prefixIcon: Padding(
                padding: const EdgeInsets.all(0),
                child: SvgPicture.asset(
                  'assets/icons/school_outlined.svg',
                  colorFilter: const ColorFilter.mode(
                    Color(0xFF99A1AF),
                    BlendMode.srcIn,
                  ),
                  width: 20.sp,
                  height: 20.sp,
                ),
              ),
            ),
            SizedBox(height: 14.h),

            _buildLabel(l10n.bioAbout),
            SizedBox(height: 8.h),
            Container(
              decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14.23.r),
                  border: Border.all(color: const Color(0xFFD1D5DC))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(left: 10.w, top: 14.h,),
                    child: SvgPicture.asset(
                      'assets/icons/description_outlined.svg',
                      width: 20.sp, height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFF99A1AF), BlendMode.srcIn),
                    ),
                  ),
                  Expanded(
                    child: TextFormField(
                      controller: _bioCtrl,
                      maxLines: 3,
                      style: AppTextStyles.buttonText,
                      decoration: InputDecoration(
                        hintText: l10n.tellAboutYourselfHint,
                        hintStyle: AppTextStyles.hintText,
                        border: InputBorder.none,
                        fillColor: const Color(0xFFF9FAFB),
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 14.h),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.h),

            _buildField(
              l10n.emergencyContact,
              _emergencyCtrl,
              'assets/icons/info_outline.svg',
              hintText: l10n.emergencyContactHint,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
            ),
            SizedBox(height: 24.h),

            Row(
              children: [
                Expanded(
                  child: OutlineButton2(
                    text: l10n.cancel,
                    height: 57.h,
                    backgroundColor: const Color(0xFFE5E7EB),
                    textColor: const Color(0xFF364153),
                    borderColor: Colors.transparent,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: PrimaryButton(
                    text: l10n.saveChanges,
                    height: 57.h,
                    onPressed: _canSaveChanges ? _save : null,
                    isLoading: _isSubmitting,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Padding(
      padding: EdgeInsets.only(bottom: 2.h),
      child: Text(text, style: AppTextStyles.mark.copyWith(color:const Color(0xFF364153))));
  Widget _buildField(
      String label,
      TextEditingController ctrl,
      String svgPath, {
        String? hintText,
        List<TextInputFormatter>? inputFormatters,
        TextInputType? keyboardType,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        SizedBox(height: 8.h),
        AppTextField(
          hintText: hintText ?? label,
          borderColor:const Color(0xFFD1D5DC),
          borderRadius: 14.23.r,
          controller: ctrl,
          inputFormatters: inputFormatters,
          keyboardType: keyboardType,
          fillColor: const Color(0xFFF9FAFB),
          prefixIcon: Padding(
            padding:const EdgeInsets.all(0),
            child: SvgPicture.asset(
              svgPath,
              colorFilter: const ColorFilter.mode(Color(0xFF99A1AF), BlendMode.srcIn),
              width: 20.sp,
              height: 20.sp,
            ),
          ),
        ),
        SizedBox(height: 14.h),
      ],
    );
  }
}