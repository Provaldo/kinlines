import 'package:intl/intl.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/dates/domain/date_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:material_ui/material_ui.dart';

extension DateKindUi on DateKind {
  IconData get icon => switch (this) {
    DateKind.birthday => Icons.cake_outlined,
    DateKind.anniversary => Icons.favorite_border_rounded,
    DateKind.nameDay => Icons.celebration_outlined,
    DateKind.custom => Icons.event_outlined,
  };
}

/// Localized texts for dates (ADR-0014: formats follow the app language).
extension DateTextsX on BuildContext {
  String get _locale => Localizations.localeOf(this).toLanguageTag();

  /// "Birthday", "Anniversary", or the custom label.
  String dateTitle(ImportantDate d) => switch (d.kind) {
    DateKind.birthday => l10n.dateKind_birthday,
    DateKind.anniversary => l10n.dateKind_anniversary,
    DateKind.nameDay => l10n.dateKind_nameDay,
    DateKind.custom => d.label ?? l10n.dateKind_custom,
  };

  String dateKindLabel(DateKind k) => switch (k) {
    DateKind.birthday => l10n.dateKind_birthday,
    DateKind.anniversary => l10n.dateKind_anniversary,
    DateKind.nameDay => l10n.dateKind_nameDay,
    DateKind.custom => l10n.dateKind_custom,
  };

  /// "14 Mar 1996" or "14 Mar" (no year known).
  String storedDateText(StoredDate d) {
    final day = DateTime.utc(d.year ?? 2000, d.month, d.day);
    return d.year == null
        ? DateFormat.MMMd(_locale).format(day)
        : DateFormat.yMMMd(_locale).format(day);
  }

  /// "Mar 14" for an occurrence.
  String occurrenceText(DateTime occurrence) =>
      DateFormat.MMMd(_locale).format(occurrence);

  String monthName(int month) =>
      DateFormat.MMMM(_locale).format(DateTime.utc(2000, month));

  /// "Today", "Tomorrow", "In 12 days".
  String countdown(int daysUntil) =>
      daysUntil == 0 ? l10n.date_today : l10n.date_inDays(daysUntil);

  /// "turns 30" (birthday) / "5 years" (others), or null.
  String? yearsText(ImportantDate d, int? years) => switch (years) {
    null => null,
    final y when d.kind == DateKind.birthday => l10n.date_turns(y),
    final y => l10n.date_years(y),
  };

  /// "Birthday · In 12 days · turns 30" for the profile highlight.
  String nextDateSummary(ImportantDate d, DateTime today) {
    final next = nextOccurrence(d, today);
    if (next == null) return '${dateTitle(d)} · ${l10n.date_past}';
    final days = next.difference(today).inDays;
    return [
      dateTitle(d),
      countdown(days),
      ?yearsText(d, yearsOn(d, next)),
    ].join(' · ');
  }
}
