import 'package:carpooling/core/l10n_extension.dart';

class CarpoolL10nHelper {
  static String displayStatus(AppLocalizations l10n, String status) {
    switch (status) {
      case 'Completed':
        return l10n.completed;
      case 'Cancelled':
        return l10n.cancelled;
      case 'Active':
        return l10n.active;
      case 'Pending':
        return l10n.pending;
      case 'Upcoming':
        return l10n.upcoming;
      case 'Ready':
        return l10n.ready;
      case 'Waiting':
        return l10n.waiting;
      case 'Absent':
        return l10n.absent;
      default:
        return status;
    }
  }

  static String displayDriver(AppLocalizations l10n, String driver) {
    switch (driver) {
      case 'No Driver':
        return l10n.noDriver;
      case 'You':
        return l10n.you;
      case 'Driver':
        return l10n.driver;
      default:
        return driver;
    }
  }

  static String displayChildStatus(AppLocalizations l10n, String status) {
    switch (status) {
      case 'On board':
        return l10n.onBoard;
      case 'On Board':
        return l10n.onBoardCapitalized;
      case 'Waiting for pickup':
        return l10n.waitingForPickup;
      case 'Dropped Off':
        return l10n.droppedOff;
      case 'Ready':
        return l10n.ready;
      case 'Waiting':
        return l10n.waiting;
      case 'Absent':
        return l10n.absent;
      default:
        return status;
    }
  }

  static String scheduleLabel(AppLocalizations l10n, String schedule) {
    switch (schedule) {
      case 'Once':
        return l10n.scheduleOnce;
      case 'Daily':
        return l10n.scheduleDaily;
      case 'Custom':
        return l10n.scheduleCustom;
      default:
        return schedule;
    }
  }

  static String dayLabel(AppLocalizations l10n, String day) {
    switch (day) {
      case 'Monday':
        return l10n.dayMonday;
      case 'Tuesday':
        return l10n.dayTuesday;
      case 'Wednesday':
        return l10n.dayWednesday;
      case 'Thursday':
        return l10n.dayThursday;
      case 'Friday':
        return l10n.dayFriday;
      case 'Saturday':
        return l10n.daySaturday;
      case 'Sunday':
        return l10n.daySunday;
      default:
        return day;
    }
  }

  static String feedbackLabel(AppLocalizations l10n, String feedback) {
    switch (feedback) {
      case 'Punctual':
        return l10n.feedbackPunctual;
      case 'Safe Driver':
        return l10n.feedbackSafeDriver;
      case 'Friendly':
        return l10n.feedbackFriendly;
      case 'Clean Vehicle':
        return l10n.feedbackCleanVehicle;
      case 'Good with Kids':
        return l10n.feedbackGoodWithKids;
      case 'Professional':
        return l10n.feedbackProfessional;
      default:
        return feedback;
    }
  }

  static String formatChildrenLabel(AppLocalizations l10n, int count) {
    return l10n.childCountLabel(count);
  }

  static List<String> monthNamesFull(AppLocalizations l10n) => [
        l10n.monthJanuary,
        l10n.monthFebruary,
        l10n.monthMarch,
        l10n.monthApril,
        l10n.monthMay,
        l10n.monthJune,
        l10n.monthJuly,
        l10n.monthAugust,
        l10n.monthSeptember,
        l10n.monthOctober,
        l10n.monthNovember,
        l10n.monthDecember,
      ];

  static List<String> monthNamesShort(AppLocalizations l10n) => [
        l10n.monthJan,
        l10n.monthFeb,
        l10n.monthMar,
        l10n.monthApr,
        l10n.monthMayShort,
        l10n.monthJun,
        l10n.monthJul,
        l10n.monthAug,
        l10n.monthSep,
        l10n.monthOct,
        l10n.monthNov,
        l10n.monthDec,
      ];

  static String formatDateLabel(AppLocalizations l10n, DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tripDate = DateTime(date.year, date.month, date.day);
    final diff = tripDate.difference(today).inDays;

    if (diff == 0) return l10n.today;
    if (diff == 1) return l10n.tomorrow;
    if (diff == -1) return l10n.yesterday;

    final months = monthNamesShort(l10n);
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
