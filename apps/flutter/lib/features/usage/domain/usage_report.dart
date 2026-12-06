import 'dart:convert';

import 'package:circles/features/usage/domain/usage.dart';
import 'package:circles/features/usage/domain/usage_rules.dart';

/// Version of the report's JSON (docs/engineering/usage-report-format.md).
/// Bump it with any change to the shape, and update the doc.
const usageReportFormat = 1;

/// The email subject: always the same, in English, so mail rules can pick
/// reports out (owner, 2026-12-06).
const usageReportSubject = '[Circles usage] v$usageReportFormat';

/// Lines around the JSON, so a script can find it in any message.
const usageReportBegin = '----- BEGIN CIRCLES USAGE -----';
const usageReportEnd = '----- END CIRCLES USAGE -----';

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// BR-USAGE-03: the report, built only from counts, sizes, the version and
/// the user's own answers. Keys are the stored [UsageKey.key]s and enum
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
  final trimmed = comment.trim();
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
    'feedback': {
      for (final part in FeedbackPart.values)
        if (feedback[part] case final rating?) part.name: rating.name,
    },
    if (trimmed.isNotEmpty) 'comment': trimmed,
  };
}

/// What is sent (email body or share sheet): the JSON between the markers.
String usageReportBody(Map<String, Object?> report) => [
  usageReportBegin,
  const JsonEncoder.withIndent('  ').convert(report),
  usageReportEnd,
].join('\n');
