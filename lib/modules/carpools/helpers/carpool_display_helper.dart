import 'package:carpooling/core/l10n_extension.dart';

import 'carpool_l10n_helper.dart';

class CarpoolDisplayStatus {
  final String label;
  final bool isActive;

  const CarpoolDisplayStatus({
    required this.label,
    required this.isActive,
  });
}

class CarpoolDisplayHelper {
  static Map<String, dynamic>? resolvePrimaryRound(Map<String, dynamic> raw) {
    final activeRound = raw['activeRound'];
    if (activeRound is Map<String, dynamic>) {
      return activeRound;
    }

    final rounds = raw['rounds'] as List<dynamic>? ?? [];

    for (final item in rounds) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if (map['status']?.toString().toUpperCase() == 'IN_PROGRESS') {
        return map;
      }
    }

    for (final item in rounds) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if (map['status']?.toString().toUpperCase() == 'SCHEDULED') {
        return map;
      }
    }

    if (rounds.isNotEmpty && rounds.last is Map) {
      return Map<String, dynamic>.from(rounds.last as Map);
    }

    return null;
  }

  static String? resolveScheduledAt(Map<String, dynamic> raw) {
    final round = resolvePrimaryRound(raw);
    final scheduled = round?['scheduledAt']?.toString();
    if (scheduled != null && scheduled.isNotEmpty) return scheduled;
    return null;
  }

  static CarpoolDisplayStatus resolveDisplayStatus(Map<String, dynamic> raw) {
    final round = resolvePrimaryRound(raw);
    if (round != null) {
      switch (round['status']?.toString().toUpperCase()) {
        case 'IN_PROGRESS':
          return const CarpoolDisplayStatus(label: 'Active', isActive: true);
        case 'COMPLETED':
          return const CarpoolDisplayStatus(label: 'Completed', isActive: false);
        case 'CANCELLED':
          return const CarpoolDisplayStatus(label: 'Cancelled', isActive: false);
        case 'SCHEDULED':
          return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
      }
    }

    final normalized = raw['status']?.toString().toUpperCase();
    final repeatRule = raw['repeatRule'] as Map<String, dynamic>? ?? {};

    if (normalized == 'COMPLETED') {
      return const CarpoolDisplayStatus(label: 'Completed', isActive: false);
    }
    if (normalized == 'CANCELLED') {
      return const CarpoolDisplayStatus(label: 'Cancelled', isActive: false);
    }
    if (normalized == 'IN_PROGRESS') {
      return const CarpoolDisplayStatus(label: 'Active', isActive: true);
    }
    if (normalized == 'PENDING') {
      return const CarpoolDisplayStatus(label: 'Pending', isActive: false);
    }
    if (normalized == 'ACTIVE') {
      return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
    }

    final scheduledAt = resolveScheduledAt(raw);
    if (scheduledAt != null) {
      final parsed = DateTime.tryParse(scheduledAt)?.toLocal();
      if (parsed != null) {
        final now = DateTime.now();
        final tripDate = DateTime(parsed.year, parsed.month, parsed.day);
        final today = DateTime(now.year, now.month, now.day);

        if (tripDate.isAfter(today)) {
          return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
        }
        if (tripDate.isAtSameMomentAs(today)) {
          return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
        }
      }
    }

    final startDateRaw = repeatRule['startDate']?.toString() ?? '';
    final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
    if (parsed != null) {
      final now = DateTime.now();
      final tripDate = DateTime(parsed.year, parsed.month, parsed.day);
      final today = DateTime(now.year, now.month, now.day);

      if (tripDate.isAfter(today)) {
        return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
      }
      if (tripDate.isAtSameMomentAs(today)) {
        return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
      }
    }

    if (normalized == 'SCHEDULED') {
      return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
    }

    return const CarpoolDisplayStatus(label: 'Upcoming', isActive: false);
  }

  static String formatTime12h(String? time) {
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

  static String formatDateTime(DateTime value) {
    final hour = value.hour;
    final minute = value.minute;
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '$hour12:${minute.toString().padLeft(2, '0')} $period';
  }

  static String formatScheduledAt(String scheduledAt, AppLocalizations l10n) {
    final parsed = DateTime.tryParse(scheduledAt)?.toLocal();
    if (parsed == null) return l10n.dateTbd;

    final dateLabel = CarpoolL10nHelper.formatDateLabel(l10n, parsed);
    final timeLabel = formatDateTime(parsed);
    return '$dateLabel • $timeLabel';
  }

  static String formatScheduleLine(
    Map<String, dynamic> raw,
    AppLocalizations l10n, {
    String? fallback,
  }) {
    final scheduledAt = resolveScheduledAt(raw);
    if (scheduledAt != null && scheduledAt.isNotEmpty) {
      return formatScheduledAt(scheduledAt, l10n);
    }

    final repeatRule = raw['repeatRule'] as Map<String, dynamic>? ?? {};
    final timeOfDay = repeatRule['timeOfDay']?.toString() ?? '';
    final startDateRaw = repeatRule['startDate']?.toString() ?? '';
    final formattedTime = formatTime12h(timeOfDay);

    if (startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        final dateLabel = CarpoolL10nHelper.formatDateLabel(l10n, parsed);
        return formattedTime.isNotEmpty
            ? '$dateLabel • $formattedTime'
            : dateLabel;
      }
    }

    if (fallback != null && fallback.trim().isNotEmpty) {
      return _formatFallbackDate(fallback, formattedTime, l10n);
    }

    if (formattedTime.isNotEmpty) return formattedTime;
    return l10n.dateTbd;
  }

  static String formatScheduleHeader(
    Map<String, dynamic> raw,
    AppLocalizations l10n,
  ) {
    final scheduledAt = resolveScheduledAt(raw);
    if (scheduledAt != null && scheduledAt.isNotEmpty) {
      final parsed = DateTime.tryParse(scheduledAt)?.toLocal();
      if (parsed != null) {
        final months = CarpoolL10nHelper.monthNamesFull(l10n);
        final datePart =
            '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
        final startTime = formatDateTime(parsed);
        final endTime = formatTime12h(
          raw['estimatedArrivalTime']?.toString() ??
              raw['arrivalTime']?.toString(),
        );

        if (endTime.isNotEmpty) {
          return '$datePart • $startTime - $endTime';
        }
        return '$datePart • $startTime';
      }
    }

    final repeatRule = raw['repeatRule'] as Map<String, dynamic>? ?? {};
    var startDateRaw = repeatRule['startDate']?.toString() ?? '';
    if (startDateRaw.isEmpty) {
      startDateRaw = raw['date']?.toString() ?? '';
    }

    var startTime = formatTime12h(repeatRule['timeOfDay']?.toString());
    if (startTime.isEmpty && startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        startTime = formatTime12h(
          '${parsed.hour.toString().padLeft(2, '0')}:'
          '${parsed.minute.toString().padLeft(2, '0')}',
        );
      }
    }

    final endTime = formatTime12h(
      raw['estimatedArrivalTime']?.toString() ??
          raw['arrivalTime']?.toString(),
    );

    String datePart = l10n.noDate;
    if (startDateRaw.isNotEmpty) {
      final parsed = DateTime.tryParse(startDateRaw)?.toLocal();
      if (parsed != null) {
        final months = CarpoolL10nHelper.monthNamesFull(l10n);
        datePart = '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
      }
    }

    if (startTime.isNotEmpty && endTime.isNotEmpty) {
      return '$datePart • $startTime - $endTime';
    }
    if (startTime.isNotEmpty) return '$datePart • $startTime';
    return datePart;
  }

  static String _formatFallbackDate(
    String raw,
    String formattedTime,
    AppLocalizations l10n,
  ) {
    final parts = raw.split('•').map((e) => e.trim()).toList();

    if (parts.isNotEmpty) {
      final parsed = DateTime.tryParse(parts.first)?.toLocal();
      if (parsed != null) {
        final dateLabel = CarpoolL10nHelper.formatDateLabel(l10n, parsed);
        final time = formattedTime.isNotEmpty
            ? formattedTime
            : (parts.length > 1 ? formatTime12h(parts[1]) : '');
        return time.isNotEmpty ? '$dateLabel • $time' : dateLabel;
      }
    }

    return raw;
  }
}
