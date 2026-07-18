import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/place_picker_map_screen.dart';
import 'package:carpooling/theme/app_colors.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../data/app_data.dart';
import '../../models/child_model.dart';
import '../../services/carpool_service.dart';
import '../../services/child_service.dart';
import '../../services/places_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/places_autocomplete_field.dart';
import 'contact_list_screen.dart';
import 'helpers/carpool_invite_helper.dart';
import 'helpers/create_carpool_form_helper.dart';
import 'helpers/carpool_l10n_helper.dart';
import 'models/invited_parent_item.dart';
import 'widgets/checkbox_list_item.dart';
import 'widgets/create_carpool_invite_section.dart';

class CreateCarpoolScreen extends StatefulWidget {
  final Map<String, dynamic>? carpoolToEdit;
  final int? index;

  const CreateCarpoolScreen({super.key, this.carpoolToEdit, this.index});

  @override
  State<CreateCarpoolScreen> createState() => _CreateCarpoolScreenState();
}

class _CreateCarpoolScreenState extends State<CreateCarpoolScreen> {
  final _titleCtrl = TextEditingController();
  final _pickupCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool get _isEditing => widget.carpoolToEdit != null;

  String? get _carpoolId =>
      widget.carpoolToEdit?['id']?.toString() ??
          widget.carpoolToEdit?['carpoolId']?.toString();

  String _selectedSchedule = '';
  final List<String> _schedules = ['Once', 'Daily', 'Custom'];
  final List<String> _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  final Set<String> _selectedDays = {};
  final Set<String> _initialInvitedUserIds = {};

  List<ChildModel> _children = [];
  final Set<String> _selectedChildren = {};
  List<InvitedParentItem> _invitedParents = [];
  List<int> _memberUserIds = [];

  Map<String, dynamic> _pickupData = {};
  Map<String, dynamic> _dropoffData = {};

  String _selectedDate = '';
  String _selectedStartTime = '';
  String _selectedArrivalTime = '';

  bool _isSubmitting = false;
  bool _isLoadingDetails = false;
  final Set<int> _withdrawingInviteIndexes = {};

  Color get _editableFillColor => const Color(0xFFF9FAFB);
  Color get _readOnlyFillColor => const Color(0xFFF3F4F6);

  List<InvitedParentItem> get _pendingInvites =>
      CarpoolInviteHelper.pendingOnly(_invitedParents);

  @override
  void initState() {
    super.initState();
    _loadChildren();

    if (_isEditing && _carpoolId != null) {
      _loadCarpoolDetails();
    } else if (widget.carpoolToEdit != null) {
      _prefillFromLocalMap(widget.carpoolToEdit!);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _pickupCtrl.dispose();
    _destCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadChildren() async {
    if (AppData().children.value.isNotEmpty) {
      setState(() => _children = List.from(AppData().children.value));
      return;
    }

    final response = await ChildService.getChildren();
    if (response['success'] == true && mounted) {
      final data = response['data'] as List<dynamic>? ?? [];
      final children = data
          .map((e) => ChildModel.fromJson(e as Map<String, dynamic>))
          .toList();
      AppData().children.value = children;
      setState(() => _children = children);
    }
  }

  Future<void> _loadCarpoolDetails() async {
    if (_carpoolId == null) return;

    setState(() => _isLoadingDetails = true);
    final result = await CarpoolService.getCarpoolDetails(_carpoolId!);

    if (!mounted) return;

    if (result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>? ?? {};
      _applyCarpoolDetails(data);
    } else {
      AppSnackBar.show(
        context: context,
        message: result['message'] ?? context.l10n.failedToLoadCarpoolDetails,
        backgroundColor: Colors.redAccent,
      );
      if (widget.carpoolToEdit != null) {
        _prefillFromLocalMap(widget.carpoolToEdit!);
      }
    }

    setState(() => _isLoadingDetails = false);
  }

  void _prefillFromLocalMap(Map<String, dynamic> carpool) {
    _titleCtrl.text = carpool['title']?.toString() ?? '';
    _pickupCtrl.text = carpool['from']?.toString() ?? '';
    _destCtrl.text = carpool['to']?.toString() ?? '';
    _notesCtrl.text = carpool['notes']?.toString() ?? '';
  }

  void _applyCarpoolDetails(Map<String, dynamic> data) {
    final parsed = CreateCarpoolFormHelper.parseDetails(data);

    _titleCtrl.text = parsed.title;
    _notesCtrl.text = parsed.notes;
    _pickupData = parsed.pickupData;
    _dropoffData = parsed.dropoffData;
    _pickupCtrl.text = parsed.pickupAddress;
    _destCtrl.text = parsed.dropoffAddress;
    _selectedSchedule = parsed.selectedSchedule;
    _selectedStartTime = parsed.selectedStartTime;
    _selectedDate = parsed.selectedDate;
    _selectedArrivalTime = parsed.selectedArrivalTime;
    _selectedDays
      ..clear()
      ..addAll(parsed.selectedDays);
    _selectedChildren
      ..clear()
      ..addAll(parsed.selectedChildren);
    _invitedParents = parsed.invitedParents;
    _memberUserIds = parsed.memberUserIds;

    _initialInvitedUserIds
      ..clear()
      ..addAll(
        CarpoolInviteHelper.currentlyLinkedUserIdStrings(
          pendingInvites: parsed.invitedParents,
          memberUserIds: parsed.memberUserIds,
        ),
      );
  }

  void _syncInitialInvitedUserIds(List<InvitedParentItem> pendingInvites) {
    _initialInvitedUserIds
      ..clear()
      ..addAll(
        CarpoolInviteHelper.currentlyLinkedUserIdStrings(
          pendingInvites: pendingInvites,
          memberUserIds: _memberUserIds,
        ),
      );
  }

  Map<String, dynamic> _mapSelectedPlace(SelectedPlace place) {
    return {
      'addressLine1': place.address.split(',').first.trim(),
      'latitude': place.latitude,
      'longitude': place.longitude,
      if (place.addressLine2 != null && place.addressLine2!.isNotEmpty)
        'addressLine2': place.addressLine2,
      if (place.city != null && place.city!.isNotEmpty) 'city': place.city,
      if (place.state != null && place.state!.isNotEmpty) 'state': place.state,
      if (place.country != null && place.country!.isNotEmpty)
        'country': place.country,
      if (place.zipCode != null && place.zipCode!.isNotEmpty)
        'zipCode': place.zipCode,
    };
  }

  Future<void> _openPlacePicker({required bool isPickup}) async {
    final data = isPickup ? _pickupData : _dropoffData;
    final initial = isPickup ? _pickupCtrl.text : _destCtrl.text;

    final selected = await Navigator.push<SelectedPlace>(
      context,
      MaterialPageRoute(
        builder: (_) => PlacePickerMapScreen(
          title: isPickup ? context.l10n.pickupLocation : context.l10n.destination,
          initialQuery: initial,
          initialLat: (data['latitude'] as num?)?.toDouble(),
          initialLng: (data['longitude'] as num?)?.toDouble(),
        ),
      ),
    );

    if (!mounted || selected == null) return;

    setState(() {
      final mapped = _mapSelectedPlace(selected);
      if (isPickup) {
        _pickupCtrl.text = selected.address;
        _pickupData = mapped;
      } else {
        _destCtrl.text = selected.address;
        _dropoffData = mapped;
      }
    });
  }

  bool _validateLocation({
    required String address,
    required Map<String, dynamic> data,
    required String fieldLabel,
  }) {
    if (address.trim().isEmpty) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.pleaseSelectField(fieldLabel),
        backgroundColor: Colors.redAccent,
      );
      return false;
    }

    if (!CreateCarpoolFormHelper.hasCoordinates(data)) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.pleaseSelectFieldFromSearch(fieldLabel),
        backgroundColor: Colors.redAccent,
      );
      return false;
    }

    return true;
  }

  Future<void> _submitCarpool() async {
    if (_titleCtrl.text.trim().isEmpty) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.pleaseEnterCarpoolTitle,
        backgroundColor: Colors.redAccent,
      );
      return;
    }

    if (!_validateLocation(
      address: _pickupCtrl.text,
      data: _pickupData,
      fieldLabel: context.l10n.pickupLocationLower,
    )) {
      return;
    }

    if (!_validateLocation(
      address: _destCtrl.text,
      data: _dropoffData,
      fieldLabel: context.l10n.destination,
    )) {
      return;
    }

    if (!_isEditing) {
      if (_selectedDate.isEmpty ||
          _selectedStartTime.isEmpty ||
          _selectedArrivalTime.isEmpty) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.pleaseSelectDateAndTimes,
          backgroundColor: Colors.red,
        );
        return;
      }
      if (_selectedSchedule.isEmpty) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.pleaseSelectSchedule,
          backgroundColor: Colors.red,
        );
        return;
      }
      if (_selectedChildren.isEmpty) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.pleaseSelectAtLeastOneChild,
          backgroundColor: Colors.red,
        );
        return;
      }
      if (_selectedSchedule == 'Custom' && _selectedDays.isEmpty) {
        AppSnackBar.show(
          context: context,
          message: context.l10n.pleaseSelectCustomDays,
          backgroundColor: Colors.red,
        );
        return;
      }
    }

    if (_isEditing && (_carpoolId == null || _carpoolId!.isEmpty)) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.carpoolIdNotFound,
        backgroundColor: Colors.redAccent,
      );
      return;
    }

    final newMemberIds = _isEditing
        ? CreateCarpoolFormHelper.extractNewMemberIds(
      invitedParents: _invitedParents,
      initialInvitedUserIds: _initialInvitedUserIds,
    )
        : <int>[];

    setState(() => _isSubmitting = true);

    final Map<String, dynamic> body;
    if (_isEditing) {
      body = CreateCarpoolFormHelper.buildUpdateBody(
        title: _titleCtrl.text,
        notes: _notesCtrl.text,
        pickupData: _pickupData,
        dropoffData: _dropoffData,
        pickupAddress: _pickupCtrl.text,
        dropoffAddress: _destCtrl.text,
        newMemberIds: newMemberIds,
      );
    } else {
      final timezone = await CreateCarpoolFormHelper.resolveDeviceTimezone();
      if (!mounted) return;

      body = CreateCarpoolFormHelper.buildCreateBody(
        title: _titleCtrl.text,
        notes: _notesCtrl.text,
        pickupData: _pickupData,
        dropoffData: _dropoffData,
        pickup: _pickupCtrl.text,
        dropoff: _destCtrl.text,
        selectedArrivalTime: _selectedArrivalTime,
        selectedSchedule: _selectedSchedule,
        selectedStartTime: _selectedStartTime,
        selectedDate: _selectedDate,
        selectedDays: _selectedDays,
        selectedChildren: _selectedChildren,
        invitedParents: _invitedParents,
        timezone: timezone,
      );
    }

    final result = _isEditing
        ? await CarpoolService.updateCarpool(
      carpoolId: _carpoolId!,
      body: body,
    )
        : await CarpoolService.createCarpool(body: body);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      AppSnackBar.show(
        context: context,
        message: _isEditing
            ? context.l10n.carpoolUpdatedSuccess
            : context.l10n.carpoolCreatedSuccess,
        backgroundColor: AppColors.primary,
      );
      Navigator.pop(context, true);
    } else {
      AppSnackBar.show(
        context: context,
        message: _apiErrorMessage(
          result,
          fallback: _isEditing
              ? context.l10n.failedToUpdateCarpool
              : context.l10n.failedToCreateCarpool,
        ),
        backgroundColor: Colors.redAccent,
      );
    }
  }

  String _apiErrorMessage(
    Map<String, dynamic> result, {
    required String fallback,
  }) {
    final message = result['message']?.toString().trim();
    final errors = result['errors'] ?? result['error'] ?? result['data'];

    String? detail;
    if (errors is List && errors.isNotEmpty) {
      detail = errors
          .map((e) {
            if (e is Map) {
              final path = e['path'] ?? e['field'] ?? e['property'];
              final msg = e['message'] ?? e['msg'] ?? e['error'];
              if (path != null && msg != null) return '$path: $msg';
              return msg?.toString() ?? e.toString();
            }
            return e.toString();
          })
          .where((s) => s.trim().isNotEmpty)
          .join('\n');
    } else if (errors is Map && errors.isNotEmpty) {
      detail = errors.entries
          .map((e) => '${e.key}: ${e.value}')
          .join('\n');
    }

    if (message != null &&
        message.isNotEmpty &&
        detail != null &&
        detail.isNotEmpty) {
      return '$message\n$detail';
    }
    if (message != null && message.isNotEmpty) return message;
    if (detail != null && detail.isNotEmpty) return detail;
    return fallback;
  }

  Future<void> _pickDate() async {
    if (_isEditing) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate =
        '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}';
      });
    }
  }

  Future<void> _pickTime(bool isArrival) async {
    if (_isEditing) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        if (isArrival) {
          _selectedArrivalTime = formatted;
        } else {
          _selectedStartTime = formatted;
        }
      });
    }
  }

  List<InvitedParentItem> _localSessionPendingInvites() {
    return _invitedParents.where((invite) {
      if (!invite.isPending) return false;
      final userId = invite.userId?.toString();
      return userId != null &&
          userId.isNotEmpty &&
          !_initialInvitedUserIds.contains(userId);
    }).toList();
  }

  Future<void> _openContactList() async {
    var excludedUserIds = CarpoolInviteHelper.buildExcludedUserIds(
      invitedParents: _invitedParents,
      memberUserIds: _memberUserIds,
    );

    if (_isEditing && _carpoolId != null) {
      final result = await CarpoolService.getCarpoolDetails(_carpoolId!);
      if (!mounted) return;

      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>? ?? {};
        final parsed = CreateCarpoolFormHelper.parseDetails(data);

        setState(() {
          _invitedParents = CarpoolInviteHelper.mergeInviteState(
            serverInvites: parsed.allInvites,
            localInvites: _invitedParents,
            memberUserIds: parsed.memberUserIds,
          );
          _memberUserIds = parsed.memberUserIds;
          _syncInitialInvitedUserIds(_invitedParents);
        });

        excludedUserIds = CarpoolInviteHelper.buildExcludedUserIdsFromCarpool(
          data,
          additionalPendingInvites: _localSessionPendingInvites(),
        );
      }
    }

    final result = await Navigator.push<List<Map<String, dynamic>>>(
      context,
      MaterialPageRoute(
        builder: (context) => ContactListScreen(
          isFromCreateCarpool: true,
          excludedUserIds: excludedUserIds,
        ),
      ),
    );

    if (!mounted || result == null || result.isEmpty) return;

    setState(() {
      _invitedParents = CarpoolInviteHelper.mergeSelectedContacts(
        _invitedParents,
        result,
      );
      _invitedParents = CarpoolInviteHelper.pendingOnly(_invitedParents);
    });
  }

  Future<void> _removeInvitedParent(int index) async {
    final parent = _invitedParents[index];
    final userId = parent.userId?.toString();

    if (!_isEditing || _carpoolId == null) {
      setState(() => _invitedParents.removeAt(index));
      return;
    }

    if (userId == null || userId.isEmpty) {
      AppSnackBar.show(
        context: context,
        message: context.l10n.cannotCancelInviteUserIdMissing,
        backgroundColor: Colors.redAccent,
      );
      return;
    }

    setState(() => _withdrawingInviteIndexes.add(index));

    final result = await CarpoolService.withdrawInvite(_carpoolId!, userId);

    if (!mounted) return;
    setState(() => _withdrawingInviteIndexes.remove(index));

    if (result['success'] == true) {
      setState(() {
        _invitedParents.removeAt(index);
        _initialInvitedUserIds.remove(userId);
      });
      AppSnackBar.show(
        context: context,
        message: context.l10n.inviteCancelled,
        backgroundColor: AppColors.primary,
      );
    } else {
      AppSnackBar.show(
        context: context,
        message: result['message'] ?? context.l10n.failedToCancelInvite,
        backgroundColor: Colors.redAccent,
      );
    }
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
        title: Text(
          _isEditing ? context.l10n.editCarpool : context.l10n.createCarpool,
          style: AppTextStyles.heading,
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(2.0),
          child: Divider(
            color: Colors.grey.shade300,
            height: 2,
            thickness: 2,
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.all(25.11.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel(context.l10n.eventTitle),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    controller: _titleCtrl,
                    hintText: context.l10n.eventTitleHint,
                    inputFormatters: [LengthLimitingTextInputFormatter(50)],
                    fillColor: _editableFillColor,
                    borderColor: const Color(0xFFD1D5DC),
                    borderRadius: 14.66.r,
                  ),
                  SizedBox(height: 20.h),
                  _buildLocationField(
                    label: context.l10n.pickupLocation,
                    controller: _pickupCtrl,
                    hint: context.l10n.searchPickupAddress,
                    iconColor: const Color(0xFF009966),
                    isPickup: true,
                  ),
                  SizedBox(height: 20.h),
                  _buildLocationField(
                    label: context.l10n.destination,
                    controller: _destCtrl,
                    hint: context.l10n.searchDestinationAddress,
                    iconColor: const Color(0xFFE7000B),
                    isPickup: false,
                  ),
                  SizedBox(height: 20.h),
                  Row(
                    children: [
                      Expanded(child: _buildDateField()),
                      SizedBox(width: 16.75.w),
                      Expanded(child: _buildStartTimeField()),
                    ],
                  ),
                  SizedBox(height: 20.h),
                  _buildArrivalTimeField(),
                  SizedBox(height: 20.h),
                  _buildLabel(context.l10n.calendar),
                  SizedBox(height: 12.56.h),
                  _buildScheduleSelector(context),
                  SizedBox(height: 16.h),
                  if (_selectedSchedule == 'Custom') ...[
                    _buildDaysSelector(context),
                    SizedBox(height: 20.h),
                  ],
                  _buildLabel(context.l10n.selectChildrenAttending),
                  SizedBox(height: 12.56.h),
                  _buildChildrenSelector(context),
                  SizedBox(height: 20.h),
                  _buildLabel(context.l10n.notesOptional),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    controller: _notesCtrl,
                    hintText: context.l10n.notesHint,
                    inputFormatters: [LengthLimitingTextInputFormatter(300)],
                    maxLines: 4,
                    fillColor: _editableFillColor,
                    borderRadius: 14.66.r,
                    borderColor: const Color(0xFFD1D5DC),
                  ),
                  SizedBox(height: 20.h),
                  CreateCarpoolInviteSection(
                    invitedParents: _invitedParents,
                    pendingInvites: _pendingInvites,
                    withdrawingIndexes: _withdrawingInviteIndexes,
                    onInviteTap: _openContactList,
                    onRemove: _removeInvitedParent,
                  ),
                  PrimaryButton(
                    text: _isEditing ? context.l10n.updateCarpool : context.l10n.createCarpool,
                    fontWeight: FontWeight.w600,
                    isLoading: _isSubmitting,
                    onPressed: (_isSubmitting || _isLoadingDetails)
                        ? null
                        : _submitCarpool,
                  ),
                  SizedBox(height: 16.h),
                ],
              ),
            ),
            if (_isLoadingDetails)
              Container(
                color: Colors.black.withValues(alpha: 0.05),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) =>
      Text(text, style: AppTextStyles.carpool);

  Widget _buildLocationField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required Color iconColor,
    required bool isPickup,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label),
        SizedBox(height: 8.36.h),
        PlacesAutocompleteField(
          controller: controller,
          hintText: hint,
          mode: PlacesSearchMode.address,
          fillColor: _editableFillColor,
          borderRadius: 14.66.r,
          borderColor: const Color(0xFFD1D5DC),
          prefixIcon: SvgPicture.asset(
            'assets/icons/location.svg',
            width: 20.sp,
            height: 20.sp,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
          suffixIcon: GestureDetector(
            onTap: () => _openPlacePicker(isPickup: isPickup),
            child: SvgPicture.asset(
              'assets/icons/send1.svg',
              width: 20.sp,
              height: 20.sp,
              colorFilter: const ColorFilter.mode(
                AppColors.primary,
                BlendMode.srcIn,
              ),
            ),
          ),
          onTextChanged: (_) {
            if (isPickup) {
              if (_pickupData.isNotEmpty) setState(() => _pickupData = {});
            } else if (_dropoffData.isNotEmpty) {
              setState(() => _dropoffData = {});
            }
          },
          onPlaceSelected: (place) {
            if (place == null) return;
            setState(() {
              final mapped = _mapSelectedPlace(place);
              if (isPickup) {
                _pickupData = mapped;
              } else {
                _dropoffData = mapped;
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildDateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(context.l10n.date),
        SizedBox(height: 8.36.h),
        AppTextField(
          hintText: _selectedDate.isEmpty ? context.l10n.datePlaceholder : _selectedDate,
          readOnly: true,
          onTap: _isEditing ? null : _pickDate,
          fillColor: _isEditing ? _readOnlyFillColor : _editableFillColor,
          borderRadius: 14.66.r,
          borderColor: const Color(0xFFD1D5DC),
          prefixIcon: SvgPicture.asset(
            'assets/icons/calender.svg',
            width: 20.sp,
            height: 20.sp,
            colorFilter: const ColorFilter.mode(
              Color(0xFF99A1AF),
              BlendMode.srcIn,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStartTimeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(context.l10n.startTime),
        SizedBox(height: 8.36.h),
        AppTextField(
          hintText: _selectedStartTime.isEmpty ? context.l10n.timePlaceholder : _selectedStartTime,
          readOnly: true,
          onTap: _isEditing ? null : () => _pickTime(false),
          fillColor: _isEditing ? _readOnlyFillColor : _editableFillColor,
          borderRadius: 14.66.r,
          borderColor: const Color(0xFFD1D5DC),
          prefixIcon: SvgPicture.asset(
            'assets/icons/clock.svg',
            width: 20.sp,
            height: 20.sp,
            colorFilter: const ColorFilter.mode(
              Color(0xFF99A1AF),
              BlendMode.srcIn,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildArrivalTimeField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(context.l10n.estimatedArrivalTime),
        SizedBox(height: 8.36.h),
        AppTextField(
          hintText:
          _selectedArrivalTime.isEmpty ? context.l10n.timePlaceholder : _selectedArrivalTime,
          readOnly: true,
          onTap: _isEditing ? null : () => _pickTime(true),
          fillColor: _isEditing ? _readOnlyFillColor : _editableFillColor,
          borderRadius: 14.66.r,
          borderColor: const Color(0xFFD1D5DC),
          prefixIcon: SvgPicture.asset(
            'assets/icons/clock.svg',
            width: 20.sp,
            height: 20.sp,
            colorFilter: const ColorFilter.mode(
              Color(0xFF99A1AF),
              BlendMode.srcIn,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleSelector(BuildContext context) {
    return Opacity(
      opacity: _isEditing ? 0.6 : 1,
      child: Column(
        children: _schedules
            .map(
              (s) => CheckboxListItem(
            label: CarpoolL10nHelper.scheduleLabel(context.l10n, s),
            selected: _selectedSchedule == s,
            showArrow: s == 'Custom',
            onTap: _isEditing
                ? () {}
                : () => setState(() => _selectedSchedule = s),
          ),
        )
            .toList(),
      ),
    );
  }

  Widget _buildDaysSelector(BuildContext context) {
    return Opacity(
      opacity: _isEditing ? 0.6 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(context.l10n.selectDays),
          SizedBox(height: 12.56.h),
          ..._days.map(
                (d) => CheckboxListItem(
              label: CarpoolL10nHelper.dayLabel(context.l10n, d),
              selected: _selectedDays.contains(d),
              onTap: _isEditing
                  ? () {}
                  : () => setState(() {
                _selectedDays.contains(d)
                    ? _selectedDays.remove(d)
                    : _selectedDays.add(d);
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildrenSelector(BuildContext context) {
    if (_children.isEmpty) {
      return Text(
        context.l10n.noChildrenAddFirst,
        style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565)),
      );
    }

    return Opacity(
      opacity: _isEditing ? 0.6 : 1,
      child: Column(
        children: _children
            .map(
              (child) => CheckboxListItem(
            label: child.fullName,
            subtitle: child.grade.isNotEmpty ? child.grade : null,
            selected: _selectedChildren.contains(child.id),
            onTap: _isEditing
                ? () {}
                : () => setState(() {
              _selectedChildren.contains(child.id)
                  ? _selectedChildren.remove(child.id)
                  : _selectedChildren.add(child.id);
            }),
          ),
        )
            .toList(),
      ),
    );
  }
}