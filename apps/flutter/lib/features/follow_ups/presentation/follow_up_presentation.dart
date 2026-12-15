import 'dart:async';

import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:material_ui/material_ui.dart';

extension FollowUpTextsX on BuildContext {
  /// "Overdue · 3 days", "Today", "Tomorrow", "Fri, Mar 14". [spoken]: the
  /// day in full for screen readers, "Friday, March 14" (ISSUE-016).
  String followUpDayText(DateTime day, DateTime today, {bool spoken = false}) {
    final diff = day.difference(today).inDays;
    if (diff < 0) return l10n.followUp_overdue(-diff);
    if (diff == 0) return l10n.followUp_today;
    if (diff == 1) return l10n.followUp_tomorrow;
    return dayText(day, spoken: spoken);
  }

  /// "Fri, Mar 14", or "Friday, March 14" when [spoken] (ISSUE-016).
  String dayText(DateTime day, {bool spoken = false}) {
    final locale = Localizations.localeOf(this).toLanguageTag();
    return (spoken ? DateFormat.MMMMEEEEd(locale) : DateFormat.MMMEd(locale))
        .format(day);
  }

  /// A time of day in the user's 12/24-hour format.
  String dayTimeText(DayTime t) =>
      MaterialLocalizations.of(this).formatTimeOfDay(
        TimeOfDay(hour: t.hour, minute: t.minute),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(this),
      );

  /// [followUpDayText] plus the follow-up's time when it has one (F-016).
  String followUpWhenText(FollowUp f, DateTime today, {bool spoken = false}) {
    final day = followUpDayText(f.dueDate, today, spoken: spoken);
    final time = f.dueTime;
    return time == null ? day : l10n.followUp_dayAtTime(day, dayTimeText(time));
  }

  /// Overdue is shown with an icon + text, never color alone (ADR-0013).
  IconData followUpIcon(FollowUp f, DateTime today) => overdueDays(f, today) > 0
      ? Icons.running_with_errors_rounded
      : Icons.event_repeat_rounded;
}

/// "Interaction logged" (or another [message]) with an "Add follow-up"
/// action (F-006 AC6). Works after the calling page is gone.
///
/// Takes the root navigator (not a `WidgetRef`): callers read it before
/// opening the log sheet, because the widget that logged may be gone by now
/// (a Reach out card disappears once the interaction is logged).
void showLoggedWithFollowUpAction(
  ScaffoldMessengerState messenger,
  GlobalKey<NavigatorState> root, {
  required String personId,
  required String message,
  required String actionLabel,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      appSnackBar(
        message: message,
        actionLabel: actionLabel,
        actionId: 'btn-snack-add-follow-up',
        onAction: () {
          final context = root.currentContext;
          if (context != null) {
            unawaited(FollowUpSheet.show(context, personId: personId));
          }
        },
      ),
    );
}
