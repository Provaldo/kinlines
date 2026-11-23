import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/follow_ups/domain/follow_up_rules.dart';
import 'package:circles/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

extension FollowUpTextsX on BuildContext {
  /// "Overdue · 3 days", "Today", "Tomorrow", "Fri, Mar 14".
  String followUpDayText(DateTime day, DateTime today) {
    final diff = day.difference(today).inDays;
    if (diff < 0) return l10n.followUp_overdue(-diff);
    if (diff == 0) return l10n.followUp_today;
    if (diff == 1) return l10n.followUp_tomorrow;
    return DateFormat.MMMEd(Localizations.localeOf(this).toLanguageTag())
        .format(day);
  }

  /// Overdue is shown with an icon + text, never color alone (ADR-0013).
  IconData followUpIcon(FollowUp f, DateTime today) => overdueDays(f, today) > 0
      ? Icons.running_with_errors_rounded
      : Icons.event_repeat_rounded;
}

/// "Interaction logged" (or another [message]) with an "Add follow-up"
/// action (F-006 AC6). Works after the calling page is gone.
void showLoggedWithFollowUpAction(
  ScaffoldMessengerState messenger,
  WidgetRef ref, {
  required String personId,
  required String message,
  required String actionLabel,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: SnackBarAction(
          key: const Key('btn-snack-add-follow-up'),
          label: actionLabel,
          onPressed: () => FollowUpSheet.showFromRoot(ref, personId: personId),
        ),
      ),
    );
}
