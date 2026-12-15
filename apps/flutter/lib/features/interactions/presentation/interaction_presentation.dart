import 'package:intl/intl.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interaction_rules.dart';
import 'package:material_ui/material_ui.dart';

extension MediumUi on Medium {
  IconData get icon => switch (this) {
    Medium.call => Icons.call_outlined,
    Medium.videoCall => Icons.videocam_outlined,
    Medium.message => Icons.chat_bubble_outline_rounded,
    Medium.socialMedia => Icons.alternate_email_rounded,
    Medium.email => Icons.mail_outline_rounded,
    Medium.inPerson => Icons.people_outline_rounded,
    Medium.other => Icons.more_horiz_rounded,
  };
}

extension InteractionTextsX on BuildContext {
  String get _locale => Localizations.localeOf(this).toLanguageTag();

  String mediumLabel(Medium m) => switch (m) {
    Medium.call => l10n.medium_call,
    Medium.videoCall => l10n.medium_videoCall,
    Medium.message => l10n.medium_message,
    Medium.socialMedia => l10n.medium_socialMedia,
    Medium.email => l10n.medium_email,
    Medium.inPerson => l10n.medium_inPerson,
    Medium.other => l10n.medium_other,
  };

  /// "today", "3 weeks ago" (BR-INT-04).
  String relativeText(RelativeTime r) => switch (r) {
    RelativeToday() => l10n.rel_today,
    RelativeYesterday() => l10n.rel_yesterday,
    RelativeDays(:final count) => l10n.rel_days(count),
    RelativeWeeks(:final count) => l10n.rel_weeks(count),
    RelativeMonths(:final count) => l10n.rel_months(count),
    RelativeOverAYear() => l10n.rel_overYear,
  };

  /// Relative text for a UTC instant, using local calendar days.
  String sinceText(DateTime utc, DateTime today) {
    final local = utc.toLocal();
    return relativeText(
      relativeTime(DateTime.utc(local.year, local.month, local.day), today),
    );
  }

  /// For list rows (owner decision, F-005): "contacted today",
  /// "contacted yesterday", otherwise the same as [sinceText].
  String rowSinceText(DateTime utc, DateTime today) {
    final local = utc.toLocal();
    return switch (relativeTime(
      DateTime.utc(local.year, local.month, local.day),
      today,
    )) {
      RelativeToday() => l10n.row_contactedToday,
      RelativeYesterday() => l10n.row_contactedYesterday,
      final other => relativeText(other),
    };
  }

  /// "Call · 18:40" (local time).
  String bubbleTitle(Interaction i) =>
      '${mediumLabel(i.medium)} · '
      '${DateFormat.jm(_locale).format(i.occurredAt.toLocal())}';

  /// "March 2027" month separator.
  String monthTitle(DateTime month) => DateFormat.yMMMM(_locale).format(month);

  /// "Mar 9, 18:40" for the When row.
  String whenText(DateTime utc) =>
      DateFormat.MMMd(_locale).add_jm().format(utc.toLocal());

  String? initiatorText(Initiator who) => switch (who) {
    Initiator.me => l10n.who_meLabel,
    Initiator.them => l10n.who_themLabel,
    Initiator.unknown => null,
  };
}
