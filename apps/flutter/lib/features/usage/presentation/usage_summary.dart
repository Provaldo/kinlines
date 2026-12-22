import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/settings/domain/appearance.dart';
import 'package:kinlines/features/settings/presentation/appearance_screen.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_rules.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:kinlines/features/usage/presentation/usage_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// BR-USAGE-03: the plain text that is shared, built only from the counts,
/// the sizes (numbers), the version and the user's own answers. Shown in
/// full on the preview before anything is sent.
String usageSummaryText(
  BuildContext context, {
  required UsageState state,
  required DateTime today,
  required String? version,
  required UsageSizes sizes,
  required Map<FeedbackPart, FeedbackRating> feedback,
  required String comment,

  /// F-026: the chosen appearance and colour theme (also in the report).
  required (AppearanceMode, AppColorTheme) appearance,
}) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context);
  final counts = state.counts;
  String list(Iterable<String> items) =>
      items.isEmpty ? l10n.summary_none : items.join(' · ');
  String counted(List<(UsageKey, int)> items) =>
      list([for (final (k, n) in items) '${context.usageLabel(k)} $n']);

  final since = state.since;
  final trimmed = comment.trim();
  return [
    l10n.summary_header(version ?? '?', locale.languageCode),
    if (since != null)
      l10n.summary_since(
        DateFormat.yMMMd(locale.toLanguageTag()).format(since),
        today.difference(since).inDays + 1,
      ),
    l10n.summary_sizes(sizes.people, sizes.circles, sizes.followUps),
    if (since != null)
      l10n.summary_weeks(
        list([
          for (final w in weeksUsed(
            counts,
            since: since,
            today: today,
          ).reversed)
            l10n.summary_week(w.number, w.daysUsed, w.days),
        ]),
      ),
    l10n.summary_tabs(counted(mostUsed(counts, UsageGroup.tab))),
    l10n.summary_features(counted(mostUsed(counts, UsageGroup.feature))),
    l10n.summary_settings(counted(mostUsed(counts, UsageGroup.setting))),
    l10n.summary_appearance(
      appearanceModeName(l10n, appearance.$1),
      colorThemeName(l10n, appearance.$2),
    ),
    l10n.summary_feedback(
      list([
        for (final part in FeedbackPart.values)
          if (feedback[part] case final rating?)
            [
              context.feedbackPartLabel(part),
              context.feedbackRatingLabel(rating),
            ].join(': '),
      ]),
    ),
    if (trimmed.isNotEmpty) l10n.summary_comment(trimmed),
  ].join('\n');
}
