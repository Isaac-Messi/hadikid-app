import 'package:carpooling/core/l10n_extension.dart';
import 'package:carpooling/modules/carpools/trip_in_progress_screen.dart';
import 'package:carpooling/services/carpool_service.dart';
import 'package:carpooling/theme/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import '../../widgets/app_buttons.dart';
import 'helpers/ready_to_start_mapper.dart';
import 'helpers/trip_child_mapper.dart';
import 'helpers/trip_resume_storage.dart';
import 'widgets/ready_to_start_route_children.dart';
import 'widgets/ready_to_start_sections.dart';

class ReadyToStartScreen extends StatefulWidget {
  final Map<String, dynamic> carpool;

  const ReadyToStartScreen({super.key, required this.carpool});

  @override
  State<ReadyToStartScreen> createState() => _ReadyToStartScreenState();
}

class _ReadyToStartScreenState extends State<ReadyToStartScreen> {
  bool _isLoading = true;
  String? _errorMessage;
  bool _reachedTripInProgress = false;
  Map<String, dynamic> _carpoolView = {};
  List<Map<String, dynamic>> _children = [];

  String? get _carpoolId =>
      widget.carpool['carpoolId']?.toString() ??
      widget.carpool['id']?.toString() ??
      _carpoolView['carpoolId']?.toString() ??
      _carpoolView['id']?.toString();

  String get _title =>
      _carpoolView['title']?.toString().trim().isNotEmpty == true
          ? _carpoolView['title'].toString()
          : 'Carpool Trip';

  String get _date =>
      _carpoolView['date']?.toString().trim().isNotEmpty == true
          ? _carpoolView['date'].toString()
          : 'Date & Time TBD';

  String get _pickupAddress =>
      _carpoolView['from']?.toString().trim().isNotEmpty == true
          ? _carpoolView['from'].toString()
          : 'No pickup address';

  String get _destinationAddress =>
      _carpoolView['to']?.toString().trim().isNotEmpty == true
          ? _carpoolView['to'].toString()
          : 'No destination address';

  bool get _hasFallbackData =>
      _title != 'Carpool Trip' ||
      _pickupAddress != 'No pickup address' ||
      _destinationAddress != 'No destination address';

  @override
  void initState() {
    super.initState();
    _carpoolView = ReadyToStartMapper.buildFallbackView(widget.carpool);
    _children =
        ReadyToStartMapper.childrenFromPassedData(widget.carpool['tripChildren']);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadCarpoolData();
    });
  }

  Future<void> _loadCarpoolData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final carpoolId = _carpoolId;
      if (carpoolId == null || carpoolId.isEmpty) {
        setState(() {
          _isLoading = false;
          _errorMessage = _hasFallbackData ? null : 'Carpool not found';
        });
        return;
      }

      final result = await CarpoolService.getCarpoolDetails(carpoolId);

      if (!mounted) return;

      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>? ?? {};
        final members = data['members'] as List<dynamic>? ?? [];
        final pickupChecklist =
            TripChildMapper.extractChecklist(data, isPickup: true);
        final apiChildren = ReadyToStartMapper.extractChildrenFromMembers(
          members,
          pickupChecklist: pickupChecklist,
        );

        setState(() {
          _carpoolView = ReadyToStartMapper.buildCarpoolView(
            raw: data,
            members: members,
            fallback: widget.carpool,
          );
          _children = apiChildren.isNotEmpty
              ? apiChildren
              : ReadyToStartMapper.childrenFromPassedData(
                  widget.carpool['tripChildren'],
                );
          _isLoading = false;
          _errorMessage = null;
        });
        return;
      }

      final message =
          result['message']?.toString() ?? 'Failed to load carpool';

      setState(() {
        _isLoading = false;
        _errorMessage = _hasFallbackData ? null : message;
      });

      if (_hasFallbackData) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _hasFallbackData ? null : 'Failed to load carpool';
      });
    }
  }

  Map<String, dynamic> _tripCarpoolPayload() {
    return ReadyToStartMapper.tripCarpoolPayload(
      sourceCarpool: widget.carpool,
      carpoolView: _carpoolView,
      children: _children,
    );
  }

  Future<void> _popWithResumeResult() async {
    final navigator = Navigator.of(context);
    final carpoolId = _carpoolId;

    if (carpoolId != null && carpoolId.isNotEmpty) {
      await TripResumeStorage.save(
        carpoolId: carpoolId,
        target: _reachedTripInProgress ? 'inProgress' : 'readyToStart',
        payload: _tripCarpoolPayload(),
      );
    }

    if (!mounted) return;
    navigator.pop(_reachedTripInProgress ? 'inProgress' : 'ready');
  }

  Future<void> _openTripInProgress() async {
    setState(() => _reachedTripInProgress = true);

    final navigator = Navigator.of(context);
    final payload = _tripCarpoolPayload();
    final carpoolId = _carpoolId;

    if (carpoolId != null && carpoolId.isNotEmpty) {
      await TripResumeStorage.save(
        carpoolId: carpoolId,
        target: 'inProgress',
        payload: payload,
      );
    }

    if (!mounted) return;

    final result = await navigator.push<String>(
      MaterialPageRoute(
        builder: (_) => TripInProgressScreen(carpool: payload),
      ),
    );

    if (!mounted) return;
    if (result == 'completed') {
      navigator.pop('completed');
    }
  }

  void _showStartTripDialog() {
    showReadyToStartDialog(
      context: context,
      onConfirm: _openTripInProgress,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _popWithResumeResult();
      },
      child: Scaffold(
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
              onTap: _popWithResumeResult,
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
          title: Text(context.l10n.readyToStart, style: AppTextStyles.heading),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(2.0),
            child: Divider(
              color: Colors.grey.shade300,
              height: 2,
              thickness: 2,
            ),
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
                ? ReadyToStartErrorState(
                    errorMessage: _errorMessage,
                    onRetry: _loadCarpoolData,
                  )
                : SingleChildScrollView(
                    padding: EdgeInsets.all(24.38.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ReadyToStartHeaderCard(title: _title, date: _date),
                        SizedBox(height: 20.h),
                        ReadyToStartRouteCard(
                          pickupAddress: _pickupAddress,
                          destinationAddress: _destinationAddress,
                        ),
                        SizedBox(height: 20.h),
                        ReadyToStartChildrenList(children: _children),
                        SizedBox(height: 20.h),
                        const ReadyToStartBeforeCard(),
                        SizedBox(height: 20.h),
                        PrimaryButton(
                          text: context.l10n.startTrip,
                          icon: SvgPicture.asset(
                            'assets/icons/arrow_send.svg',
                            width: 24.sp,
                            height: 24.sp,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                          onPressed:
                              _children.isEmpty ? null : _showStartTripDialog,
                        ),
                        SizedBox(height: 16.h),
                      ],
                    ),
                  ),
      ),
    );
  }
}
