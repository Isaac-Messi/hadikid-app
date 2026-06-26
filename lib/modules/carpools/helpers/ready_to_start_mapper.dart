abstract final class ReadyToStartMapper {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  static List<Map<String, dynamic>> childrenFromPassedData(dynamic passed) {
    if (passed is! List || passed.isEmpty) return [];

    return passed.whereType<Map>().map((item) {
      final child = Map<String, dynamic>.from(item);
      final pickedUp = child['pickedUp'] == true;
      return {
        'childId': child['childId']?.toString() ?? '',
        'name': child['name']?.toString() ?? 'Child',
        'status': pickedUp ? 'Ready' : 'Waiting',
        'pickedUp': pickedUp,
        'droppedOff': child['droppedOff'] == true,
      };
    }).toList();
  }

  static Map<String, dynamic> buildFallbackView(Map<String, dynamic> source) {
    final pickup = source['pickup'] as Map<String, dynamic>?;
    final dropoff = source['dropoff'] as Map<String, dynamic>?;

    return {
      'id': source['id']?.toString() ?? source['carpoolId']?.toString() ?? '',
      'carpoolId':
          source['carpoolId']?.toString() ?? source['id']?.toString() ?? '',
      'roundId': source['roundId']?.toString() ?? '',
      'title': source['title']?.toString() ?? '',
      'date': source['date']?.toString() ?? '',
      'from': source['from']?.toString() ?? formatAddress(pickup) ?? '',
      'to': source['to']?.toString() ?? formatAddress(dropoff) ?? '',
      'driver': source['driver']?.toString() ?? '',
      'driver_avatar': source['driver_avatar']?.toString(),
      'driver_user_id': source['driver_user_id'],
      'conversationId': source['conversationId']?.toString(),
      'pickup': pickup ?? <String, dynamic>{},
      'dropoff': dropoff ?? <String, dynamic>{},
    };
  }

  static Map<String, dynamic> buildCarpoolView({
    required Map<String, dynamic> raw,
    required List<dynamic> members,
    required Map<String, dynamic> fallback,
  }) {
    final pickup = raw['pickup'] as Map<String, dynamic>? ??
        raw['pickupAddress'] as Map<String, dynamic>? ??
        fallback['pickup'] as Map<String, dynamic>? ??
        {};
    final dropoff = raw['dropoff'] as Map<String, dynamic>? ??
        raw['dropoffAddress'] as Map<String, dynamic>? ??
        fallback['dropoff'] as Map<String, dynamic>? ??
        {};

    final driverInfo = findDriverInfo(raw, members);
    final roundId = extractRoundId(raw, fallbackRoundId: fallback['roundId']);
    final scheduleHeader = formatScheduleHeader(raw);

    return {
      'id': raw['id']?.toString() ?? fallback['id']?.toString() ?? '',
      'carpoolId':
          raw['id']?.toString() ?? fallback['carpoolId']?.toString() ?? '',
      'roundId': roundId,
      'title': raw['title']?.toString() ?? fallback['title']?.toString() ?? '',
      'date': scheduleHeader.isNotEmpty && scheduleHeader != 'No Date'
          ? scheduleHeader
          : fallback['date']?.toString() ?? 'Date & Time TBD',
      'from': formatAddress(pickup) ??
          fallback['from']?.toString() ??
          'No pickup address',
      'to': formatAddress(dropoff) ??
          fallback['to']?.toString() ??
          'No destination address',
      'notes': raw['notes']?.toString() ?? fallback['notes']?.toString() ?? '',
      'driver': driverInfo['name'] ?? fallback['driver']?.toString() ?? '',
      'driver_avatar':
          driverInfo['avatar'] ?? fallback['driver_avatar']?.toString(),
      'driver_user_id': driverInfo['userId'] ?? fallback['driver_user_id'],
      'conversationId': raw['conversationId']?.toString() ??
          fallback['conversationId']?.toString(),
      'pickup': pickup,
      'dropoff': dropoff,
    };
  }

  static Map<String, dynamic> findDriverInfo(
    Map<String, dynamic> raw,
    List<dynamic> members,
  ) {
    final driverId = raw['driverId']?.toString();

    for (final member in members) {
      if (member is! Map<String, dynamic>) continue;

      final user = member['user'] as Map<String, dynamic>? ?? {};
      final userId =
          member['userId']?.toString() ?? user['id']?.toString() ?? '';
      final role = member['role']?.toString().toUpperCase() ?? '';

      if (driverId != null && userId == driverId) {
        return {
          'userId': userId,
          'name': user['name']?.toString() ?? 'Driver',
          'avatar': extractAvatarUrl(user),
        };
      }

      if (role == 'DRIVER') {
        return {
          'userId': userId,
          'name': user['name']?.toString() ?? 'Driver',
          'avatar': extractAvatarUrl(user),
        };
      }
    }

    final driverObj = raw['driver'];
    if (driverObj is Map<String, dynamic>) {
      return {
        'userId': driverObj['id']?.toString(),
        'name': driverObj['name']?.toString() ?? 'Driver',
        'avatar': extractAvatarUrl(driverObj),
      };
    }

    return {};
  }

  static String? extractAvatarUrl(Map<String, dynamic> source) {
    final profilePicture = source['profilePicture'];
    if (profilePicture is Map<String, dynamic>) {
      return profilePicture['url']?.toString();
    }
    if (profilePicture is String && profilePicture.isNotEmpty) {
      return profilePicture;
    }
    return source['avatar']?.toString() ?? source['image']?.toString();
  }

  static String extractRoundId(
    Map<String, dynamic> raw, {
    dynamic fallbackRoundId,
  }) {
    final fallback = fallbackRoundId?.toString() ?? '';
    if (fallback.isNotEmpty) return fallback;

    final activeRound = raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;

    if (activeRound != null) {
      final id = activeRound['id']?.toString();
      if (id != null && id.isNotEmpty) return id;
    }

    final rounds = raw['rounds'] as List<dynamic>?;
    if (rounds != null && rounds.isNotEmpty) {
      for (final item in rounds.reversed) {
        if (item is Map<String, dynamic>) {
          final id = item['id']?.toString();
          if (id != null && id.isNotEmpty) return id;
        }
      }
    }

    return raw['roundId']?.toString() ?? '';
  }

  static List<Map<String, dynamic>> extractChildrenFromMembers(
    List<dynamic> members, {
    List<Map<String, dynamic>> pickupChecklist = const [],
  }) {
    final checklistByChildId = <String, String>{};
    for (final item in pickupChecklist) {
      final childId = item['childId']?.toString() ?? '';
      if (childId.isEmpty) continue;
      checklistByChildId[childId] =
          item['status']?.toString().toUpperCase() ?? 'PENDING';
    }

    final children = <Map<String, dynamic>>[];

    for (final member in members) {
      if (member is! Map<String, dynamic>) continue;

      final memberChildren = member['children'] as List<dynamic>? ?? [];
      for (final child in memberChildren) {
        if (child is! Map<String, dynamic>) continue;

        final name = child['name']?.toString().trim() ?? '';
        if (name.isEmpty) continue;

        final childId = child['id']?.toString() ?? '';
        final apiStatus = checklistByChildId[childId];

        children.add({
          'childId': childId,
          'name': name,
          'status': mapChildStatus(apiStatus),
          'pickedUp': apiStatus == 'PRESENT',
          'droppedOff': false,
        });
      }
    }

    return children;
  }

  static String mapChildStatus(String? apiStatus) {
    switch (apiStatus?.toUpperCase()) {
      case 'PRESENT':
        return 'Ready';
      case 'ABSENT':
        return 'Absent';
      case 'PENDING':
      default:
        return 'Waiting';
    }
  }

  static String? formatAddress(Map<String, dynamic>? address) {
    if (address == null || address.isEmpty) return null;

    final parts = <String>[
      address['addressLine1']?.toString() ?? '',
      address['addressLine2']?.toString() ?? '',
      address['city']?.toString() ?? '',
      address['state']?.toString() ?? '',
      address['postalCode']?.toString() ?? address['zipCode']?.toString() ?? '',
    ]
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return null;
    return parts.join(', ');
  }

  static String formatScheduleHeader(Map<String, dynamic> raw) {
    final repeatRule = raw['repeatRule'] as Map<String, dynamic>? ?? {};
    var startDateRaw = repeatRule['startDate']?.toString() ?? '';

    if (startDateRaw.isEmpty) {
      startDateRaw = raw['date']?.toString() ?? '';
    }

    var startTime = _formatTime12h(repeatRule['timeOfDay']?.toString());
    if (startTime.isEmpty && startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        startTime = _formatTime12h(
          '${parsed.hour.toString().padLeft(2, '0')}:'
          '${parsed.minute.toString().padLeft(2, '0')}',
        );
      }
    }

    final endTime = _formatTime12h(
      raw['estimatedArrivalTime']?.toString() ??
          raw['arrivalTime']?.toString(),
    );

    String datePart = 'No Date';
    if (startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        datePart =
            '${_months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
      }
    }

    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      return '$datePart • $startTime - $endTime';
    }
    if (startTime.isNotEmpty) return '$datePart • $startTime';
    return datePart;
  }

  static Map<String, dynamic> tripCarpoolPayload({
    required Map<String, dynamic> sourceCarpool,
    required Map<String, dynamic> carpoolView,
    required List<Map<String, dynamic>> children,
  }) {
    return {
      ...sourceCarpool,
      ...carpoolView,
      'tripChildren': children.map((child) {
        final pickedUp = child['pickedUp'] == true;
        final isAbsent = child['status']?.toString().toLowerCase() == 'absent';

        return {
          'childId': child['childId']?.toString() ?? '',
          'name': child['name']?.toString() ?? 'Child',
          'status': pickedUp ? 'On board' : 'Waiting for pickup',
          'pickedUp': pickedUp,
          'droppedOff': child['droppedOff'] == true,
          if (isAbsent) 'unattended': true,
        };
      }).toList(),
    };
  }

  static String _formatTime12h(String? time) {
    if (time == null || time.isEmpty) return '';
    final parts = time.split(':');
    if (parts.length < 2) return time;

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minStr $period';
  }
}
