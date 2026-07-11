import '../models/invited_parent_item.dart';
import 'carpool_invite_helper.dart';
import 'package:timezone_provider/timezone_provider.dart';

import 'create_carpool_mapper.dart';

class CarpoolDetailsParsed {
  final String title;
  final String notes;
  final Map<String, dynamic> pickupData;
  final Map<String, dynamic> dropoffData;
  final String pickupAddress;
  final String dropoffAddress;
  final String selectedSchedule;
  final String selectedStartTime;
  final String selectedDate;
  final String selectedArrivalTime;
  final Set<String> selectedDays;
  final Set<String> selectedChildren;
  final List<InvitedParentItem> invitedParents;
  final List<InvitedParentItem> allInvites;
  final List<int> memberUserIds;

  const CarpoolDetailsParsed({
    required this.title,
    required this.notes,
    required this.pickupData,
    required this.dropoffData,
    required this.pickupAddress,
    required this.dropoffAddress,
    required this.selectedSchedule,
    required this.selectedStartTime,
    required this.selectedDate,
    required this.selectedArrivalTime,
    required this.selectedDays,
    required this.selectedChildren,
    required this.invitedParents,
    required this.allInvites,
    required this.memberUserIds,
  });
}

class CreateCarpoolFormHelper {
  CreateCarpoolFormHelper._();

  static const _turkeyTimezone = 'Europe/Istanbul';
  static final TimezoneProvider _timezoneProvider = TimezoneProvider();

  /// Device IANA timezone for createCarpool (doc #67). Falls back to Turkey.
  static Future<String> resolveDeviceTimezone() async {
    try {
      final timezone = await _timezoneProvider.getTimezone();
      if (timezone.trim().isNotEmpty) return timezone.trim();
    } catch (_) {}
    return _turkeyTimezone;
  }

  static const _serverOnlyKeys = {
    'id',
    'createdAt',
    'updatedAt',
    'deletedAt',
    'userId',
    'pickupId',
    'dropoffId',
  };

  static const _addressAllowedKeys = {
    'remarks',
    'latitude',
    'longitude',
    'addressLine1',
    'addressLine2',
    'country',
    'state',
    'city',
    'zipCode',
    'note',
  };

  static CarpoolDetailsParsed parseDetails(Map<String, dynamic> data) {
    final pickup = data['pickup'] as Map<String, dynamic>? ??
        data['pickupAddress'] as Map<String, dynamic>? ??
        {};
    final dropoff = data['dropoff'] as Map<String, dynamic>? ??
        data['dropoffAddress'] as Map<String, dynamic>? ??
        data['destination'] as Map<String, dynamic>? ??
        {};

    final repeatRule = data['repeatRule'] as Map<String, dynamic>? ?? {};

    final selectedChildren = <String>{};

    final selectedChildrenIds = data['selectedChildrenIds'];
    if (selectedChildrenIds is List) {
      for (final id in selectedChildrenIds) {
        selectedChildren.add(id.toString());
      }
    }

    final childIds = data['childIds'];
    if (childIds is List) {
      for (final id in childIds) {
        selectedChildren.add(id.toString());
      }
    }

    if (selectedChildren.isEmpty) {
      final members = data['members'] as List<dynamic>? ?? [];
      for (final member in members) {
        final children = member['children'] as List<dynamic>? ?? [];
        for (final child in children) {
          final childId = child['id'] ?? child['childId'];
          if (childId != null) selectedChildren.add(childId.toString());
        }
      }
    }

    var selectedStartTime = repeatRule['timeOfDay']?.toString() ?? '';
    var selectedDate = CreateCarpoolMapper.formatIsoDateToDisplay(
      repeatRule['startDate']?.toString(),
    );

    final topLevelDate = data['date']?.toString();
    if (topLevelDate != null && topLevelDate.isNotEmpty) {
      final dt = DateTime.tryParse(topLevelDate);
      if (dt != null) {
        if (selectedDate.isEmpty) {
          selectedDate =
              CreateCarpoolMapper.formatIsoDateToDisplay(topLevelDate);
        }
        if (selectedStartTime.isEmpty) {
          selectedStartTime =
          '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        }
      }
    }

    final selectedDays = <String>{
      ...CreateCarpoolMapper.parseSelectedDays(repeatRule['byDay']),
      ...CreateCarpoolMapper.parseWeekdays(repeatRule['weekdays']),
    };

    final invites = data['invites'] as List<dynamic>? ?? [];
    final allInvites = CarpoolInviteHelper.fromApiInvites(invites);
    final memberUserIds = CarpoolInviteHelper.memberUserIdsFromCarpool(data);
    final pendingInvites = CarpoolInviteHelper.pendingInvitesForCarpool(
      allInvites: allInvites,
      activeMemberIds: memberUserIds,
    );

    return CarpoolDetailsParsed(
      title: data['title']?.toString() ?? '',
      notes: data['notes']?.toString() ?? '',
      pickupData: Map<String, dynamic>.from(pickup),
      dropoffData: Map<String, dynamic>.from(dropoff),
      pickupAddress: pickup['addressLine1']?.toString() ?? '',
      dropoffAddress: dropoff['addressLine1']?.toString() ?? '',
      selectedSchedule: CreateCarpoolMapper.frequencyToUi(
        repeatRule['frequency']?.toString(),
      ),
      selectedStartTime: selectedStartTime,
      selectedDate: selectedDate,
      selectedArrivalTime: data['estimatedArrivalTime']?.toString() ??
          data['arrivalTime']?.toString() ??
          '',
      selectedDays: selectedDays,
      selectedChildren: selectedChildren,
      invitedParents: pendingInvites,
      allInvites: allInvites,
      memberUserIds: memberUserIds,
    );
  }

  static Map<String, dynamic> buildLocationBody({
    required Map<String, dynamic> data,
    required String addressLine1,
    bool stripServerFields = true,
  }) {
    final map = <String, dynamic>{};

    for (final entry in data.entries) {
      final key = entry.key;
      final value = entry.value;

      if (value == null) continue;
      if (stripServerFields && _serverOnlyKeys.contains(key)) continue;
      if (!_addressAllowedKeys.contains(key)) continue;
      if (value is String && value.trim().isEmpty) continue;

      map[key] = value;
    }

    map['addressLine1'] = addressLine1.trim();

    return map;
  }

  static bool hasCoordinates(Map<String, dynamic> data) {
    final lat = data['latitude'];
    final lng = data['longitude'];
    return lat != null &&
        lng != null &&
        lat.toString().isNotEmpty &&
        lng.toString().isNotEmpty;
  }


  static List<int> extractNewMemberIds({
    required List<InvitedParentItem> invitedParents,
    required Set<String> initialInvitedUserIds,
  }) {
    return invitedParents
        .where((p) {
      final id = p.userId?.toString();
      return id != null &&
          id.isNotEmpty &&
          !initialInvitedUserIds.contains(id);
    })
        .map((p) => int.tryParse(p.userId.toString()) ?? p.userId as int)
        .toList();
  }

  static String? _defaultEndDate(String selectedDate) {
    final isoDate = CreateCarpoolMapper.toIsoDate(selectedDate);
    if (isoDate.isEmpty) return null;

    final start = DateTime.tryParse(isoDate);
    if (start == null) return null;

    final end = DateTime(start.year, start.month + 1, 0, 23, 59, 59);
    return '${end.year.toString().padLeft(4, '0')}-'
        '${end.month.toString().padLeft(2, '0')}-'
        '${end.day.toString().padLeft(2, '0')}T23:59:59Z';
  }

  static Map<String, dynamic> buildCreateBody({
    required String title,
    required String notes,
    required Map<String, dynamic> pickupData,
    required Map<String, dynamic> dropoffData,
    required String pickup,
    required String dropoff,
    required String selectedArrivalTime,
    required String selectedSchedule,
    required String selectedStartTime,
    required String selectedDate,
    required Set<String> selectedDays,
    required Set<String> selectedChildren,
    required List<InvitedParentItem> invitedParents,
    required String timezone,
  }) {
    final trimmedNotes = notes.trim();
    final frequency = CreateCarpoolMapper.scheduleToApi(selectedSchedule);
    final endDate = _defaultEndDate(selectedDate);

    final repeatRule = <String, dynamic>{
      'frequency': frequency,
      if (frequency == 'CUSTOM' && selectedDays.isNotEmpty)
        'weekdays': selectedDays.toList(),
      if (endDate != null) 'endDate': endDate,
    };

    final memberIds = invitedParents
        .map((p) => p.userId)
        .where((id) => id != null)
        .map((id) => int.tryParse(id.toString()) ?? id)
        .toList();

    return {
      'title': title.trim(),
      if (trimmedNotes.isNotEmpty) 'notes': trimmedNotes,
      'pickupAddress': buildLocationBody(
        data: pickupData,
        addressLine1: pickup,
      ),
      'dropoffAddress': buildLocationBody(
        data: dropoffData,
        addressLine1: dropoff,
      ),
      'date': CreateCarpoolMapper.toIsoDateTime(
        selectedDate,
        selectedStartTime,
      ),
      if (selectedArrivalTime.isNotEmpty)
        'estimatedArrivalTime':
        CreateCarpoolMapper.formatTimeForApi(selectedArrivalTime),
      'repeatRule': repeatRule,
      'timezone': timezone,
      'selectedChildrenIds': selectedChildren.toList(),
      if (memberIds.isNotEmpty) 'memberIds': memberIds,
    };
  }

  static Map<String, dynamic> buildUpdateBody({
    required String title,
    required String notes,
    required Map<String, dynamic> pickupData,
    required Map<String, dynamic> dropoffData,
    required String pickupAddress,
    required String dropoffAddress,
    List<int>? newMemberIds,
  }) {
    final trimmedNotes = notes.trim();

    final body = <String, dynamic>{
      'title': title.trim(),
      if (trimmedNotes.isNotEmpty) 'notes': trimmedNotes,
      'pickupAddress': buildLocationBody(
        data: pickupData,
        addressLine1: pickupAddress,
        stripServerFields: true,
      ),
      'dropoffAddress': buildLocationBody(
        data: dropoffData,
        addressLine1: dropoffAddress,
        stripServerFields: true,
      ),
    };

    if (newMemberIds != null && newMemberIds.isNotEmpty) {
      body['memberIds'] = newMemberIds;
    }

    return body;
  }
}