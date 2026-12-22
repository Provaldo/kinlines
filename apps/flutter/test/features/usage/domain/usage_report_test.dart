import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_report.dart';

/// The report format (docs/engineering/usage-report-format.md): a contract
/// with the scripts that read reports.
void main() {
  final since = DateTime.utc(2026, 12, 7);
  DateTime day(int n) => since.add(Duration(days: n));
  UsageCount c(int d, UsageKey k, [int n = 1]) =>
      UsageCount(day: day(d), key: k, count: n);

  Map<String, Object?> report({
    List<UsageCount> counts = const [],
    Map<FeedbackPart, FeedbackRating> feedback = const {},
    String comment = '',
    DateTime? sinceDay,
  }) => usageReport(
    state: UsageState(since: sinceDay ?? since, counts: counts),
    today: day(9),
    reportId: 'r-1',
    appVersion: '0.1.0 (1)',
    platform: 'android',
    language: 'el',
    sizes: (people: 45, circles: 7, followUps: 6),
    feedback: feedback,
    comment: comment,
    prefs: (appearance: 'dark', colors: 'sand'),
  );

  test('format 2: every field, stable English keys (F-026: prefs)', () {
    final r = report(
      counts: [
        c(0, UsageKey.appOpened, 3),
        c(0, UsageKey.tabPeople, 2),
        c(1, UsageKey.giftIdeaAdded),
        c(8, UsageKey.appOpened),
        c(8, UsageKey.tabPeople),
        c(8, UsageKey.settingLanguage),
      ],
      feedback: {
        FeedbackPart.reachOut: FeedbackRating.useful,
        FeedbackPart.giftIdeas: FeedbackRating.notTried,
      },
      comment: '  More reminders  ',
    );
    expect(r, {
      'format': 2,
      'report': 'r-1',
      'app': '0.1.0 (1)',
      'platform': 'android',
      'lang': 'el',
      'since': '2026-12-07',
      'until': '2026-12-16',
      'sizes': {'people': 45, 'circles': 7, 'openReconnects': 6},
      'weeks': [
        {
          'w': 1,
          'days': 1,
          'of': 7,
          'counts': {'tab.people': 2, 'gift_idea.add': 1},
        },
        {
          'w': 2,
          'days': 1,
          'of': 3,
          'counts': {'tab.people': 1},
        },
      ],
      'settings': {'setting.language': 1},
      // BR-THEME-03: the two current choices, no other setting value.
      'prefs': {'appearance': 'dark', 'colors': 'sand'},
      'feedback': {'reachOut': 'useful', 'giftIdeas': 'notTried'},
      'comment': 'More reminders',
    });
  });

  test('only what was used: no zeros, no empty comment', () {
    final r = report(counts: [c(0, UsageKey.tabPeople, 0)]);
    expect(
      (r['weeks']! as List).every((w) => (w as Map)['counts'] is Map),
      isTrue,
    );
    expect(jsonEncode(r), isNot(contains('tab.people')));
    expect(r.containsKey('comment'), isFalse);
    expect(r['settings'], isEmpty);
    expect(r['feedback'], isEmpty);
  });

  test('the JSON: what is shown is what is sent', () {
    final json = usageReportJson(report());
    expect(jsonDecode(json), report());
    expect(json, startsWith('{\n  "format": 2,'));
  });

  test('the comment is cut at 2000 code points, emoji counted as one each', () {
    final long = usageReport(
      state: UsageState(since: DateTime.utc(2026, 12, 7)),
      today: DateTime.utc(2026, 12, 16),
      reportId: 'r',
      appVersion: null,
      platform: 'android',
      language: 'en',
      sizes: (people: 0, circles: 0, followUps: 0),
      feedback: const {},
      comment: '😀' * 2100,
      prefs: (appearance: 'system', colors: 'periwinkle'),
    );
    expect((long['comment']! as String).runes, hasLength(2000));
  });
}
