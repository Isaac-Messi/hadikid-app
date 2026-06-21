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
import '../../widgets/app_buttons.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_text_field.dart';
import 'widgets/checkbox_list_item.dart';
import 'contact_list_screen.dart';
import 'nearby_families_screen.dart';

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

  List<ChildModel> _children = [];
  final Set<String> _selectedChildren = {};

  // Invited parents
  final List<Map<String, dynamic>> _invitedParents = [];

  String _selectedDate = '';
  String _selectedStartTime = '';
  String _selectedArrivalTime = '';

  bool _isSubmitting = false;
  bool _isLoadingDetails = false;

  static const Map<String, String> _uiDayToApi = {
    'Monday': 'MO',
    'Tuesday': 'TU',
    'Wednesday': 'WE',
    'Thursday': 'TH',
    'Friday': 'FR',
    'Saturday': 'SA',
    'Sunday': 'SU',
  };

  static const Map<String, String> _apiDayToUi = {
    'MO': 'Monday',
    'TU': 'Tuesday',
    'WE': 'Wednesday',
    'TH': 'Thursday',
    'FR': 'Friday',
    'SA': 'Saturday',
    'SU': 'Sunday',
  };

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
      final children =
      data.map((e) => ChildModel.fromJson(e as Map<String, dynamic>)).toList();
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
        message: result['message'] ?? 'Failed to load carpool details',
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
    _titleCtrl.text = data['title']?.toString() ?? '';
    _notesCtrl.text = data['notes']?.toString() ?? '';

    final pickup = data['pickup'] as Map<String, dynamic>? ?? {};
    final dropoff = data['dropoff'] as Map<String, dynamic>? ??
        data['destination'] as Map<String, dynamic>? ??
        {};

    _pickupCtrl.text = pickup['addressLine1']?.toString() ?? '';
    _destCtrl.text = dropoff['addressLine1']?.toString() ?? '';

    final repeatRule = data['repeatRule'] as Map<String, dynamic>? ?? {};
    _selectedSchedule = _mapFrequencyToUi(repeatRule['frequency']?.toString());
    _selectedStartTime = repeatRule['timeOfDay']?.toString() ?? '';
    _selectedDate = _formatIsoDateToDisplay(repeatRule['startDate']?.toString());
    _selectedArrivalTime =
        data['estimatedArrivalTime']?.toString() ??
            data['arrivalTime']?.toString() ??
            '';

    _selectedDays.clear();
    final byDay = repeatRule['byDay'];
    if (byDay is List) {
      for (final day in byDay) {
        final uiDay = _apiDayToUi[day.toString().toUpperCase()];
        if (uiDay != null) _selectedDays.add(uiDay);
      }
    } else if (byDay is String && byDay.isNotEmpty) {
      for (final day in byDay.split(',')) {
        final uiDay = _apiDayToUi[day.trim().toUpperCase()];
        if (uiDay != null) _selectedDays.add(uiDay);
      }
    }

    _selectedChildren.clear();
    final childIds = data['childIds'];
    if (childIds is List) {
      for (final id in childIds) {
        _selectedChildren.add(id.toString());
      }
    } else {
      final members = data['members'] as List<dynamic>? ?? [];
      for (final member in members) {
        final children = member['children'] as List<dynamic>? ?? [];
        for (final child in children) {
          final childId = child['id'] ?? child['childId'];
          if (childId != null) _selectedChildren.add(childId.toString());
        }
      }
    }

    _invitedParents.clear();
    final invites = data['invites'] as List<dynamic>? ?? [];
    for (final invite in invites) {
      final inviteMap = invite as Map<String, dynamic>;
      final invitee = inviteMap['invitee'] as Map<String, dynamic>? ?? {};
      final childrenCount = inviteMap['childrenCount'] ??
          invitee['childrenCount'] ??
          0;

      _invitedParents.add({
        'userId': inviteMap['inviteeUserId'] ??
            inviteMap['userId'] ??
            invitee['id'],
        'name': invitee['name']?.toString() ?? 'Parent',
        'children': '$childrenCount children',
        'status': inviteMap['status']?.toString() ?? 'Pending',
        'inviteId': inviteMap['id']?.toString(),
      });
    }
  }

  String _mapScheduleToApi(String schedule) {
    switch (schedule) {
      case 'Daily':
        return 'DAILY';
      case 'Custom':
        return 'CUSTOM';
      default:
        return 'ONCE';
    }
  }

  String _mapFrequencyToUi(String? frequency) {
    switch (frequency?.toUpperCase()) {
      case 'DAILY':
        return 'Daily';
      case 'CUSTOM':
        return 'Custom';
      case 'ONCE':
        return 'Once';
      default:
        return '';
    }
  }

  List<String> _mapDaysToApi(Set<String> days) {
    return days
        .map((day) => _uiDayToApi[day])
        .whereType<String>()
        .toList();
  }

  String _toIsoDate(String uiDate) {
    final parts = uiDate.split('/');
    if (parts.length != 3) return uiDate;
    return '${parts[2]}-${parts[0].padLeft(2, '0')}-${parts[1].padLeft(2, '0')}';
  }

  String _formatIsoDateToDisplay(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    final date = DateTime.tryParse(isoDate);
    if (date == null) return isoDate;
    return '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Map<String, dynamic> _buildRequestBody() {
    return {
      'title': _titleCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
      'pickup': {
        'addressLine1': _pickupCtrl.text.trim(),
      },
      'dropoff': {
        'addressLine1': _destCtrl.text.trim(),
      },
      'estimatedArrivalTime': _selectedArrivalTime,
      'repeatRule': {
        'frequency': _mapScheduleToApi(_selectedSchedule),
        'timeOfDay': _selectedStartTime,
        'startDate': _toIsoDate(_selectedDate),
        if (_selectedSchedule == 'Custom')
          'byDay': _mapDaysToApi(_selectedDays),
      },
      'childIds': _selectedChildren.toList(),
      'inviteUserIds': _invitedParents
          .map((p) => p['userId'])
          .where((id) => id != null)
          .toList(),
    };
  }

  Future<void> _createCarpool() async {
    if (_titleCtrl.text.trim().isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please enter a carpool title',
        backgroundColor: Colors.redAccent,
      );
      return;
    }
    if (_pickupCtrl.text.trim().isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please enter pickup location',
        backgroundColor: Colors.redAccent,
      );
      return;
    }
    if (_destCtrl.text.trim().isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please enter destination',
        backgroundColor: Colors.redAccent,
      );
      return;
    }

    if (_selectedDate.isEmpty ||
        _selectedStartTime.isEmpty ||
        _selectedArrivalTime.isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please select Date, Start Time, and Arrival Time',
        backgroundColor: Colors.red,
      );
      return;
    }

    if (_selectedSchedule.isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please select a schedule',
        backgroundColor: Colors.red,
      );
      return;
    }

    if (_selectedChildren.isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please select at least one child',
        backgroundColor: Colors.red,
      );
      return;
    }

    if (_selectedSchedule == 'Custom' && _selectedDays.isEmpty) {
      AppSnackBar.show(
        context: context,
        message: 'Please select at least one day for custom schedule',
        backgroundColor: Colors.red,
      );
      return;
    }

    if (_isEditing && (_carpoolId == null || _carpoolId!.isEmpty)) {
      AppSnackBar.show(
        context: context,
        message: 'Carpool id not found',
        backgroundColor: Colors.redAccent,
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final body = _buildRequestBody();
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
            ? 'Carpool updated successfully'
            : 'Carpool created successfully',
        backgroundColor: AppColors.primary,
      );
      Navigator.pop(context, true);
    } else {
      AppSnackBar.show(
        context: context,
        message: result['message'] ??
            (_isEditing
                ? 'Failed to update carpool'
                : 'Failed to create carpool'),
        backgroundColor: Colors.redAccent,
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate =
      '${picked.month.toString().padLeft(2, '0')}/${picked.day.toString().padLeft(2, '0')}/${picked.year}');
    }
  }

  Future<void> _pickTime(bool isArrival) async {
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

  void _inviteNearbyParents() {
    if (_invitedParents.isEmpty) {
      setState(() {
        _invitedParents.add({
          'name': 'Sarah Ahmed',
          'children': '2 children',
          'status': 'Pending',
        });
      });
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
                          shape: BoxShape.circle),
                      child: Icon(Icons.arrow_back,
                          size: 22.sp, color: const Color(0xFF364153))))),
          title: Text(_isEditing ? 'Edit Carpool' : 'Create Carpool',
              style: AppTextStyles.heading),
          bottom: PreferredSize(
              preferredSize: const Size.fromHeight(2.0),
              child: Divider(
                  color: Colors.grey.shade300, height: 2, thickness: 2))),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.all(25.11.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Event Title'),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    controller: _titleCtrl,
                    hintText: 'E.g., Morning School Run',
                    inputFormatters: [LengthLimitingTextInputFormatter(50)],
                    fillColor: const Color(0xFFF9FAFB),
                    borderColor: const Color(0xFFD1D5DC),
                    borderRadius: 14.66.r,
                  ),
                  SizedBox(height: 20.h),

                  _buildLabel('Pickup Location'),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    controller: _pickupCtrl,
                    hintText: 'Enter pickup address',
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z0-9\s,.-]'))
                    ],
                    fillColor: const Color(0xFFF9FAFB),
                    borderRadius: 14.66.r,
                    borderColor: const Color(0xFFD1D5DC),
                    prefixIcon: SvgPicture.asset(
                      'assets/icons/location.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFF009966), BlendMode.srcIn),
                    ),
                    suffixIcon: SvgPicture.asset(
                      'assets/icons/send1.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          AppColors.primary, BlendMode.srcIn),
                    ),
                  ),
                  SizedBox(height: 20.h),

                  _buildLabel('Destination'),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    controller: _destCtrl,
                    hintText: 'Enter destination address',
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[a-zA-Z0-9\s,.-]'))
                    ],
                    fillColor: const Color(0xFFF9FAFB),
                    borderRadius: 14.66.r,
                    borderColor: const Color(0xFFD1D5DC),
                    prefixIcon: SvgPicture.asset(
                      'assets/icons/location.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFFE7000B), BlendMode.srcIn),
                    ),
                    suffixIcon: SvgPicture.asset(
                      'assets/icons/send1.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          AppColors.primary, BlendMode.srcIn),
                    ),
                  ),
                  SizedBox(height: 20.h),

                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Date'),
                            SizedBox(height: 8.36.h),
                            AppTextField(
                              hintText: _selectedDate.isEmpty
                                  ? 'mm/dd/yyyy'
                                  : _selectedDate,
                              readOnly: true,
                              onTap: _pickDate,
                              fillColor: const Color(0xFFF9FAFB),
                              borderRadius: 14.66.r,
                              borderColor: const Color(0xFFD1D5DC),
                              prefixIcon: SvgPicture.asset(
                                'assets/icons/calender.svg',
                                width: 20.sp,
                                height: 20.sp,
                                colorFilter: const ColorFilter.mode(
                                    Color(0xFF99A1AF), BlendMode.srcIn),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 16.75.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Start Time'),
                            SizedBox(height: 8.36.h),
                            AppTextField(
                              hintText: _selectedStartTime.isEmpty
                                  ? '--/--/--'
                                  : _selectedStartTime,
                              readOnly: true,
                              onTap: () => _pickTime(false),
                              fillColor: const Color(0xFFF9FAFB),
                              borderRadius: 14.66.r,
                              borderColor: const Color(0xFFD1D5DC),
                              prefixIcon: SvgPicture.asset(
                                'assets/icons/clock.svg',
                                width: 20.sp,
                                height: 20.sp,
                                colorFilter: const ColorFilter.mode(
                                    Color(0xFF99A1AF), BlendMode.srcIn),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),

                  _buildLabel('Estimated Arrival Time'),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    hintText: _selectedArrivalTime.isEmpty
                        ? '--/--/--'
                        : _selectedArrivalTime,
                    readOnly: true,
                    onTap: () => _pickTime(true),
                    fillColor: const Color(0xFFF9FAFB),
                    borderRadius: 14.66.r,
                    borderColor: const Color(0xFFD1D5DC),
                    prefixIcon: SvgPicture.asset(
                      'assets/icons/clock.svg',
                      width: 20.sp,
                      height: 20.sp,
                      colorFilter: const ColorFilter.mode(
                          Color(0xFF99A1AF), BlendMode.srcIn),
                    ),
                  ),
                  SizedBox(height: 20.h),

                  _buildLabel('Calendar'),
                  SizedBox(height: 12.56.h),
                  _buildScheduleSelector(),
                  SizedBox(height: 16.h),

                  if (_selectedSchedule == 'Custom') ...[
                    _buildDaysSelector(),
                    SizedBox(height: 20.h),
                  ],

                  _buildLabel('Select Children Attending'),
                  SizedBox(height: 12.56.h),
                  _buildChildrenSelector(),
                  SizedBox(height: 20.h),

                  _buildLabel('Notes (Optional)'),
                  SizedBox(height: 8.36.h),
                  AppTextField(
                    controller: _notesCtrl,
                    hintText: 'Add any additional information...',
                    inputFormatters: [LengthLimitingTextInputFormatter(300)],
                    maxLines: 4,
                    fillColor: const Color(0xFFF9FAFB),
                    borderRadius: 14.66.r,
                    borderColor: const Color(0xFFD1D5DC),
                  ),
                  SizedBox(height: 20.h),

                  if (_invitedParents.isEmpty) ...[
                    OutlineButton2(
                      text: 'Invite Nearby Parents',
                      onPressed: _inviteNearbyParents,
                      borderColor: const Color(0xFF66B2A3),
                      fontWeight: FontWeight.w600,
                      icon: SvgPicture.asset(
                        'assets/icons/carpool_outlined.svg',
                        width: 20.sp,
                        height: 20.sp,
                        colorFilter: const ColorFilter.mode(
                            Color(0xFF66B2A3), BlendMode.srcIn),
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'You can only select contacts who have child(ren) under their profile',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.notice,
                    ),
                    SizedBox(height: 24.h),
                  ],

                  if (_invitedParents.isNotEmpty) ...[
                    Text(
                      'Invited Parents (${_invitedParents.length})',
                      style: AppTextStyles.mark
                          .copyWith(color: const Color(0xFF364153)),
                    ),
                    SizedBox(height: 12.h),
                    ..._invitedParents.asMap().entries.map(
                          (e) => _invitedParentCard(e.value, e.key),
                    ),
                    OutlineButton2(
                      text: 'Add to the Contact List',
                      borderColor: const Color(0xFF66B2A3),
                      fontWeight: FontWeight.w600,
                      icon: SvgPicture.asset(
                        'assets/icons/carpool_outlined.svg',
                        width: 20.sp,
                        height: 20.sp,
                        colorFilter: const ColorFilter.mode(
                            Color(0xFF66B2A3), BlendMode.srcIn),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ContactListScreen(
                              isFromCreateCarpool: true,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 8.h),
                    PrimaryButton(
                      text: 'Find Families',
                      fontWeight: FontWeight.w600,
                      icon: SvgPicture.asset(
                        'assets/icons/carpool_outlined.svg',
                        width: 20.sp,
                        height: 20.sp,
                        colorFilter: const ColorFilter.mode(
                            Color(0xFFFCFCFC), BlendMode.srcIn),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const NearbyFamiliesScreen(),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'You can only select contacts who have child(ren) under their profile',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.notice,
                    ),
                    SizedBox(height: 24.h),
                  ],

                  PrimaryButton(
                    text: _isEditing ? 'Update Carpool' : 'Create Carpool',
                    fontWeight: FontWeight.w600,
                    onPressed: (_isSubmitting || _isLoadingDetails)
                        ? null
                        : _createCarpool,
                  ),
                  SizedBox(height: 16.h),
                ],
              ),
            ),
            if (_isLoadingDetails)
              Container(
                color: Colors.black.withOpacity(0.05),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) =>
      Text(text, style: AppTextStyles.carpool);

  Widget _buildScheduleSelector() {
    return Column(
      children: _schedules
          .map((s) => CheckboxListItem(
        label: s,
        selected: _selectedSchedule == s,
        showArrow: s == 'Custom',
        onTap: () => setState(() => _selectedSchedule = s),
      ))
          .toList(),
    );
  }

  Widget _buildDaysSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Select Days'),
        SizedBox(height: 12.56.h),
        ..._days.map((d) => CheckboxListItem(
          label: d,
          selected: _selectedDays.contains(d),
          onTap: () => setState(() {
            _selectedDays.contains(d)
                ? _selectedDays.remove(d)
                : _selectedDays.add(d);
          }),
        )),
      ],
    );
  }

  Widget _buildChildrenSelector() {
    if (_children.isEmpty) {
      return Text(
        'No children found. Please add children first.',
        style: AppTextStyles.school.copyWith(color: const Color(0xFF4A5565)),
      );
    }

    return Column(
      children: _children
          .map((child) => CheckboxListItem(
        label: child.fullName,
        subtitle: child.grade.isNotEmpty ? child.grade : null,
        selected: _selectedChildren.contains(child.id),
        onTap: () => setState(() {
          _selectedChildren.contains(child.id)
              ? _selectedChildren.remove(child.id)
              : _selectedChildren.add(child.id);
        }),
      ))
          .toList(),
    );
  }

  Widget _invitedParentCard(Map<String, dynamic> parent, int index) {
    return Container(
      margin: EdgeInsets.only(bottom: 20.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24.r,
            backgroundColor: Colors.white,
            backgroundImage: const AssetImage('assets/images/avatar.jpg'),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(parent['name'],
                    style: AppTextStyles.display
                        .copyWith(color: const Color(0xFF101828))),
                Text(parent['children'],
                    style: AppTextStyles.school
                        .copyWith(color: const Color(0xFF4A5565))),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset('assets/icons/pending.svg',
                    width: 20.sp, height: 20.sp),
                SizedBox(width: 6.w),
                Text('Pending',
                    style: AppTextStyles.mark
                        .copyWith(color: const Color(0xFFD08700))),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () => setState(() => _invitedParents.removeAt(index)),
            child: Container(
              width: 32.w,
              height: 32.w,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFF3F4F6),
              ),
              child: Icon(Icons.close,
                  size: 16.sp, color: const Color(0xFF4A5565)),
            ),
          ),
        ],
      ),
    );
  }
}