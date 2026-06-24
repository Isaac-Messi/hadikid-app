import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/svg.dart';
import '../../models/contact_model.dart';
import '../../services/contact_service.dart';
import 'helpers/carpool_invite_helper.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_text_field.dart';
import 'carpool_profile_screen.dart';

class ContactListScreen extends StatefulWidget {
  final bool isFromCreateCarpool;
  final List<int> excludedUserIds;

  const ContactListScreen({
    super.key,
    this.isFromCreateCarpool = false,
    this.excludedUserIds = const [],
  });

  @override
  State<ContactListScreen> createState() => _ContactListScreenState();
}

class _ContactListScreenState extends State<ContactListScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';
  bool _showOnlyInviteable = false;
  bool _isLoading = true;
  List<ContactModel> _contacts = [];
  final List<Map<String, dynamic>> _selectedForCarpool = [];

  bool _isExcludedFromCarpoolInvite(ContactModel c) {
    return widget.isFromCreateCarpool &&
        c.contactUserId != null &&
        widget.excludedUserIds.contains(c.contactUserId);
  }

  bool _canSelectForCarpool(ContactModel c) {
    return !_isExcludedFromCarpoolInvite(c);
  }

  bool _isSelectedForCarpool(ContactModel c) {
    return _selectedForCarpool.any(
          (item) => item['userId']?.toString() == c.contactUserId?.toString(),
    );
  }

  List<ContactModel> get _filtered => _contacts.where((c) {
    if (_isExcludedFromCarpoolInvite(c)) {
      return false;
    }

    final matchesSearch = c.displayName
        .toLowerCase()
        .contains(_searchQuery.toLowerCase());

    final matchesFilter = widget.isFromCreateCarpool
        ? true
        : (!_showOnlyInviteable || c.canInvite);

    return matchesSearch && matchesFilter;
  }).toList();

  @override
  void initState() {
    super.initState();
    _fetchContacts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchContacts() async {
    setState(() => _isLoading = true);
    final response = await ContactService.getContacts();
    if (response['success'] == true) {
      final data = response['data'] as List<dynamic>;
      setState(() {
        _contacts = data
            .map((e) => ContactModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });
    }
    setState(() => _isLoading = false);
  }

  void _toggleCarpoolSelection(ContactModel c) {
    if (!_canSelectForCarpool(c) || c.contactUserId == null) return;

    setState(() {
      final userId = c.contactUserId!.toString();
      final existingIndex = _selectedForCarpool.indexWhere(
            (item) => item['userId']?.toString() == userId,
      );

      if (existingIndex >= 0) {
        _selectedForCarpool.removeAt(existingIndex);
      } else {
        _selectedForCarpool.add({
          'userId': c.contactUserId,
          'name': c.displayName,
          'childrenCount': c.childrenCount,
          'children': CarpoolInviteHelper.formatChildrenLabel(c.childrenCount),
          'imageUrl': c.profilePictureUrl ?? '',
          'status': 'Pending',
        });
      }
    });
  }

  void _submitCarpoolSelections() {
    if (_selectedForCarpool.isEmpty) return;
    Navigator.pop(context, List<Map<String, dynamic>>.from(_selectedForCarpool));
  }

  void _openContactProfile(ContactModel c) {
    if (c.contactUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.profileNotAvailable)),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CarpoolProfileScreen(
          familyData: {
            'name': c.displayName,
            'image': c.profilePictureUrl ?? '',
            'info': c.publicPhone ?? c.publicEmail ?? '',
            'isAccepted': true,
            'childrenCount': c.childrenCount,
            'joinedCarpoolCount': c.joinedCarpoolCount,
          },
          userId: c.contactUserId,
        ),
      ),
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
        title: Text(context.l10n.contactList, style: AppTextStyles.heading),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 24.37.w,
                vertical: 16.25.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSearchBar(),
                  SizedBox(height: 16.h),
                  if (!widget.isFromCreateCarpool) _buildFilterButton(),
                ],
              ),
            ),
            Divider(color: Colors.grey.shade300, height: 2, thickness: 2),
            if (widget.isFromCreateCarpool) _buildNoticeBanner(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filtered.isEmpty
                  ? Center(
                child: Text(
                  context.l10n.noContactsFound,
                  style: AppTextStyles.medium
                      .copyWith(color: Colors.grey),
                ),
              )
                  : RefreshIndicator(
                onRefresh: _fetchContacts,
                child: Container(
                  color: const Color(0xFFFAF9F6),
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.w,
                      vertical: 10.h,
                    ),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) => _contactTile(_filtered[i])
                        .animate()
                        .fadeIn(
                      delay: (i * 80).ms,
                      duration: 400.ms,
                    ),
                  ),
                ),
              ),
            ),
            if (widget.isFromCreateCarpool) _buildCarpoolBottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildCarpoolBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: PrimaryButton(
        text: _selectedForCarpool.isEmpty
            ? context.l10n.addToInviteList
            : context.l10n.addToInviteListCount(_selectedForCarpool.length),
        onPressed:
        _selectedForCarpool.isEmpty ? null : _submitCarpoolSelections,
      ),
    );
  }

  Widget _buildSearchBar() {
    return AppTextField(
      controller: _searchCtrl,
      hintText: context.l10n.searchContactsHint,
      fillColor: Colors.white,
      borderColor: const Color(0xFFD1D5DC),
      borderRadius: 14.22.r,
      prefixIcon: SvgPicture.asset(
        'assets/icons/search_outlined.svg',
        width: 20.sp,
        height: 20.sp,
        colorFilter: const ColorFilter.mode(
          Color(0xFF99A1AF),
          BlendMode.srcIn,
        ),
      ),
      onChanged: (value) => setState(() => _searchQuery = value),
    );
  }

  Widget _buildFilterButton() {
    return InkWell(
      onTap: () => setState(() => _showOnlyInviteable = !_showOnlyInviteable),
      borderRadius: BorderRadius.circular(10.16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.25.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: _showOnlyInviteable
              ? const Color(0xFF66B2A3)
              : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(10.16.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              'assets/icons/filter_alt_outlined.svg',
              width: 16.sp,
              height: 16.sp,
              colorFilter: ColorFilter.mode(
                _showOnlyInviteable ? Colors.white : const Color(0xFF364153),
                BlendMode.srcIn,
              ),
            ),
            SizedBox(width: 7.w),
            Text(
              context.l10n.filter,
              style: AppTextStyles.mark.copyWith(
                color: _showOnlyInviteable
                    ? Colors.white
                    : const Color(0xFF364153),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 24.37.w, vertical: 16.25.h),
      padding: EdgeInsets.fromLTRB(28.18.w, 15.24.h, 23.92.w, 16.91.h),
      decoration: BoxDecoration(
        color: const Color(0x3366B2A3),
        borderRadius: BorderRadius.circular(10.16.r),
        border: const Border(
          left: BorderSide(color: Color(0xFF66B2A3), width: 3.81),
        ),
      ),
      child: Text(
        context.l10n.inviteParentsWithChildrenOnly,
        style: AppTextStyles.school.copyWith(color: const Color(0xFF66B2A3)),
      ),
    );
  }

  Widget _contactTile(ContactModel c) {
    final isCarpoolMode = widget.isFromCreateCarpool;
    final canSelect = _canSelectForCarpool(c);
    final isSelected = _isSelectedForCarpool(c);

    final tile = Opacity(
      opacity: isCarpoolMode && !canSelect ? 0.5 : 1,
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: isCarpoolMode && isSelected
              ? const Color(0xFFE8F5F2)
              : const Color(0xFFF3F3F3),
          borderRadius: BorderRadius.circular(12.r),
          border: isCarpoolMode && isSelected
              ? Border.all(color: const Color(0xFF66B2A3))
              : null,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28.r,
              backgroundColor: const Color(0xFFF8F8F5),
              backgroundImage: c.profilePictureUrl != null
                  ? NetworkImage(c.profilePictureUrl!) as ImageProvider
                  : null,
              child: c.profilePictureUrl == null
                  ? Text(
                c.initials,
                style: AppTextStyles.title
                    .copyWith(color: const Color(0xFF0C0C0C)),
              )
                  : null,
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.displayName,
                    style: AppTextStyles.title.copyWith(
                      fontSize: 16.sp,
                      color: const Color(0xFF0C0C0C),
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    c.publicPhone ?? c.publicEmail ?? '',
                    style: AppTextStyles.hintText,
                  ),
                ],
              ),
            ),
            if (isCarpoolMode)
              _buildCarpoolAction(c, canSelect, isSelected)
            else
              _buildNormalAction(c),
          ],
        ),
      ),
    );

    if (isCarpoolMode) return tile;

    return GestureDetector(
      onTap: () => _openContactProfile(c),
      behavior: HitTestBehavior.opaque,
      child: tile,
    );
  }

  Widget _buildCarpoolAction(
      ContactModel c,
      bool canSelect,
      bool isSelected,
      ) {
    if (!canSelect) {
      return Text(
        context.l10n.notAvailable,
        style: AppTextStyles.hintText,
      );
    }

    return GestureDetector(
      onTap: () => _toggleCarpoolSelection(c),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 17.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : const Color(0xFF66B2A3),
          borderRadius: BorderRadius.circular(10.16.r),
          border: isSelected
              ? Border.all(color: const Color(0xFF66B2A3))
              : null,
        ),
        child: Text(
          isSelected ? context.l10n.invited : context.l10n.invite,
          style: AppTextStyles.displaySmall.copyWith(
            color: isSelected ? const Color(0xFF66B2A3) : Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildNormalAction(ContactModel c) {
    return GestureDetector(
      onTap: () => _showDeleteDialog(c),
      behavior: HitTestBehavior.opaque,
      child: CircleAvatar(
        radius: 20.r,
        backgroundColor: const Color(0xFFFAE6E6),
        child: SvgPicture.asset(
          'assets/icons/delete_outline.svg',
          width: 24.sp,
          height: 24.sp,
          colorFilter: const ColorFilter.mode(
            Color(0xFFF53838),
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }

  void _showDeleteDialog(ContactModel contact) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        backgroundColor: const Color(0xFFFCFCFC),
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.deleteContact,
                style: AppTextStyles.digit
                    .copyWith(color: const Color(0xFFF53838)),
              ),
              SizedBox(height: 24.h),
              Divider(
                color: Colors.grey.shade300,
                height: 2,
                thickness: 1,
              ),
              SizedBox(height: 24.h),
              Text(
                context.l10n.deleteContactConfirm,
                style: AppTextStyles.delete,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 24.h),
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      text: context.l10n.no,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: DangerButton(
                      text: context.l10n.yes,
                      backgroundColor: Colors.white,
                      borderColor: const Color(0xFFF53838),
                      onPressed: () async {
                        Navigator.pop(context);
                        final response =
                        await ContactService.removeContact(contact.id);
                        if (response['success'] == true && mounted) {
                          setState(() {
                            _contacts.removeWhere((c) => c.id == contact.id);
                          });
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}