class CreateCarpoolMapper {
  CreateCarpoolMapper._();

  static const Map<String, String> uiDayToApi = {
    'Monday': 'MO',
    'Tuesday': 'TU',
    'Wednesday': 'WE',
    'Thursday': 'TH',
    'Friday': 'FR',
    'Saturday': 'SA',
    'Sunday': 'SU',
  };

  static const Map<String, String> apiDayToUi = {
    'MO': 'Monday',
    'TU': 'Tuesday',
    'WE': 'Wednesday',
    'TH': 'Thursday',
    'FR': 'Friday',
    'SA': 'Saturday',
    'SU': 'Sunday',
  };

  static String scheduleToApi(String schedule) {
    switch (schedule) {
      case 'Daily':
        return 'DAILY';
      case 'Custom':
        return 'CUSTOM';
      default:
        return 'ONCE';
    }
  }

  static String frequencyToUi(String? frequency) {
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

  static List<String> daysToApi(Set<String> days) {
    return days.map((day) => uiDayToApi[day]).whereType<String>().toList();
  }

  static Set<String> parseSelectedDays(dynamic byDay) {
    final selected = <String>{};

    if (byDay is List) {
      for (final day in byDay) {
        final uiDay = apiDayToUi[day.toString().toUpperCase()];
        if (uiDay != null) selected.add(uiDay);
      }
    } else if (byDay is String && byDay.isNotEmpty) {
      for (final day in byDay.split(',')) {
        final uiDay = apiDayToUi[day.trim().toUpperCase()];
        if (uiDay != null) selected.add(uiDay);
      }
    }

    return selected;
  }

  static String toIsoDateTime(String uiDate, String time) {
    final isoDate = toIsoDate(uiDate); // 2026-06-26
    if (isoDate.isEmpty) return '';

    final apiTime = formatTimeForApi(time); // 20:00:00
    if (apiTime.isEmpty) return '${isoDate}T00:00:00.000Z';

    return '${isoDate}T$apiTime.000Z';
  }


  static Set<String> parseWeekdays(dynamic weekdays) {
    final selected = <String>{};

    if (weekdays is List) {
      for (final day in weekdays) {
        final name = day.toString();
        if (uiDayToApi.containsKey(name)) {
          selected.add(name);
        }
      }
    }

    return selected;
  }


  static String toIsoDate(String uiDate) {
    final parts = uiDate.split('/');
    if (parts.length != 3) return uiDate;
    return '${parts[2]}-${parts[0].padLeft(2, '0')}-${parts[1].padLeft(2, '0')}';
  }

  static String formatIsoDateToDisplay(String? isoDate) {
    if (isoDate == null || isoDate.isEmpty) return '';
    final date = DateTime.tryParse(isoDate);
    if (date == null) return isoDate;
    return '${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  static String formatTimeForApi(String time) {
    if (time.isEmpty) return time;
    final parts = time.split(':');
    if (parts.length == 2) return '$time:00';
    return time;
  }
}