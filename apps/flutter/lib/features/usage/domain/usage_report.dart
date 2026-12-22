import 'dart:convert';

import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_rules.dart';

/// Version of the report's JSON (docs/engineering/usage-report-format.md).
/// Bump it with any change to the shape, and update the doc.
/// 2: `prefs` (F-026).
const usageReportFormat = 2;

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// BR-USAGE-03: the report, built only from counts, sizes, the version,
/// the chosen appearance and colour theme (BR-THEME-03) and the user's own
/// answers. Keys are the stored [UsageKey.key]s and enum
/// names: stable and in English whatever the app language. Only what was
/// used is listed; "never used" follows from the fixed list of keys.
Map<String, Object?> usageReport({
  required UsageState state,
  required DateTime today,
  required String reportId,
  required String? appVersion,
  required String platform,
  required String language,
  required ({int people, int circles, int followUps}) sizes,
  required Map<FeedbackPart, FeedbackRating> feedback,
  required String comment,

  /// F-026: `system` / `light` / `dark` and the colour theme's token key.
  required ({String appearance, String colors}) prefs,
}) {
  final since = state.since;
  final weeks = <Map<String, Object?>>[];
  final settings = <String, int>{};
  if (since != null) {
    final perWeek = <int, Map<String, int>>{};
    for (final c in state.counts) {
      if (c.count <= 0 || c.key == UsageKey.appOpened) continue;
      if (c.key.group == UsageGroup.setting) {
        settings[c.key.key] = (settings[c.key.key] ?? 0) + c.count;
        continue;
      }
      final week = c.day.difference(since).inDays ~/ 7 + 1;
      final counts = perWeek.putIfAbsent(week, () => {});
      counts[c.key.key] = (counts[c.key.key] ?? 0) + c.count;
    }
    for (final w in weeksUsed(
      state.counts,
      since: since,
      today: today,
    ).reversed) {
      final counts = perWeek[w.number] ?? const {};
      weeks.add({
        'w': w.number,
        'days': w.daysUsed,
        'of': w.days,
        'counts': {for (final k in UsageKey.values) k.key: ?counts[k.key]},
      });
    }
  }
  // The server's limit is in code points; the text field's is in
  // characters, so an emoji-heavy comment is cut here (and the preview shows
  // exactly what goes).
  final trimmed = String.fromCharCodes(
    comment.trim().runes.take(usageCommentMaxLength),
  ).trim();
  return {
    'format': usageReportFormat,
    'report': reportId,
    'app': appVersion,
    'platform': platform,
    'lang': language,
    'since': since == null ? null : _day(since),
    'until': _day(today),
    'sizes': {
      'people': sizes.people,
      'circles': sizes.circles,
      'openReconnects': sizes.followUps,
    },
    'weeks': weeks,
    'settings': {for (final k in UsageKey.values) k.key: ?settings[k.key]},
    'prefs': {'appearance': prefs.appearance, 'colors': prefs.colors},
    'feedback': {
      for (final part in FeedbackPart.values)
        if (feedback[part] case final rating?) part.name: rating.name,
    },
    if (trimmed.isNotEmpty) 'comment': trimmed,
  };
}

/// What is sent and shown under "Show the exact data": the report's JSON,
/// indented so it reads well (F-017 change 7). Sent as these exact bytes.
String usageReportJson(Map<String, Object?> report) =>
    const JsonEncoder.withIndent('  ').convert(report);
