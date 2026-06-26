abstract final class TripChildMapper {
  static List<Map<String, dynamic>> initChildrenFromCarpool(
    Map<String, dynamic> carpool,
  ) {
    final passed = carpool['tripChildren'];
    if (passed is! List || passed.isEmpty) return [];

    return passed.whereType<Map>().map((item) {
      final child = Map<String, dynamic>.from(item);
      final pickedUp = child['pickedUp'] == true;
      final droppedOff = child['droppedOff'] == true;

      return {
        'childId': child['childId']?.toString() ?? '',
        'name': child['name']?.toString() ?? 'Child',
        'status': child['status']?.toString() ??
            (pickedUp ? 'On board' : 'Waiting for pickup'),
        'pickedUp': pickedUp,
        'droppedOff': droppedOff,
        'absent': child['absent'] == true || child['unattended'] == true,
        if (child['unattended'] == true) 'unattended': true,
      };
    }).toList();
  }

  static List<Map<String, dynamic>> extractChecklist(
    Map<String, dynamic> raw, {
    required bool isPickup,
  }) {
    final activeRound = raw['activeRound'] as Map<String, dynamic>? ??
        raw['round'] as Map<String, dynamic>? ??
        raw['currentRound'] as Map<String, dynamic>?;

    final checklist = isPickup
        ? (activeRound?['pickupChecklist'] as List<dynamic>? ??
            activeRound?['pickup_checklist'] as List<dynamic>? ??
            raw['pickupChecklist'] as List<dynamic>?)
        : (activeRound?['dropoffChecklist'] as List<dynamic>? ??
            activeRound?['dropoff_checklist'] as List<dynamic>? ??
            raw['dropoffChecklist'] as List<dynamic>?);

    return (checklist ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static List<Map<String, dynamic>> buildChildrenFromApi(
    List<dynamic> members, {
    required List<Map<String, dynamic>> pickupChecklist,
    required List<Map<String, dynamic>> dropoffChecklist,
  }) {
    final pickupByChildId = <String, String>{};
    final dropoffByChildId = <String, String>{};

    for (final item in pickupChecklist) {
      final childId = item['childId']?.toString() ?? '';
      if (childId.isEmpty) continue;
      pickupByChildId[childId] =
          item['status']?.toString().toUpperCase() ?? 'PENDING';
    }

    for (final item in dropoffChecklist) {
      final childId = item['childId']?.toString() ?? '';
      if (childId.isEmpty) continue;
      dropoffByChildId[childId] =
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
        final pickupStatus = pickupByChildId[childId] ?? 'PENDING';
        final dropoffStatus = dropoffByChildId[childId] ?? 'PENDING';
        final isAbsent = pickupStatus == 'ABSENT';
        final pickedUp = pickupStatus == 'PRESENT';
        final droppedOff = dropoffStatus == 'PRESENT';

        children.add({
          'childId': childId,
          'name': name,
          'status': pickedUp ? 'On board' : 'Waiting for pickup',
          'pickedUp': pickedUp,
          'droppedOff': droppedOff,
          'absent': isAbsent,
          if (isAbsent) 'unattended': true,
        });
      }
    }

    return children;
  }

  static bool isPickupPhase(List<Map<String, dynamic>> children) {
    if (children.isEmpty) return true;

    final allPickedUp = children.every(
      (c) => c['pickedUp'] == true || c['absent'] == true,
    );
    return !allPickedUp;
  }

  static int pickedUpCount(List<Map<String, dynamic>> children) =>
      children.where((c) => c['pickedUp'] == true).length;

  static int droppedOffCount(List<Map<String, dynamic>> children) =>
      children.where((c) => c['droppedOff'] == true).length;

  static bool allDroppedOff(List<Map<String, dynamic>> children) {
    if (children.isEmpty) return false;
    return children.every(
      (c) => c['droppedOff'] == true || c['absent'] == true,
    );
  }
}
