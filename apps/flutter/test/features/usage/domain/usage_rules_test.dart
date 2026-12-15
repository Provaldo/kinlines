import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_rules.dart';

void main() {
  final since = DateTime.utc(2026, 12, 7);
  DateTime day(int n) => since.add(Duration(days: n));
  UsageCount c(int d, UsageKey k, [int n = 1]) =>
      UsageCount(day: day(d), key: k, count: n);

  group('BR-USAGE-01 the fixed list', () {
    test('stored keys are unique', () {
      final keys = UsageKey.values.map((k) => k.key).toList();
      expect(keys.toSet(), hasLength(keys.length));
    });

    test('fromKey reads every key back; an unknown one is null', () {
      for (final k in UsageKey.values) {
        expect(UsageKey.fromKey(k.key), k);
      }
      expect(UsageKey.fromKey('future.thing'), isNull);
    });
  });

  group('BR-USAGE-02 days used per week', () {
    test('weeks from since, newest first; the current week is partial', () {
      final weeks = weeksUsed(
        [
          c(0, UsageKey.appOpened, 3),
          c(2, UsageKey.appOpened),
          c(3, UsageKey.tabPeople), // not an open: not a day used
          c(8, UsageKey.appOpened),
        ],
        since: since,
        today: day(9),
      );
      expect(weeks, const [
        WeekUse(number: 2, daysUsed: 1, days: 3),
        WeekUse(number: 1, daysUsed: 2, days: 7),
      ]);
    });

    test('since today: one week of one day', () {
      expect(
        weeksUsed([c(0, UsageKey.appOpened)], since: since, today: since),
        const [WeekUse(number: 1, daysUsed: 1, days: 1)],
      );
    });
  });

  test('most used: totals per group, most first, ties in list order', () {
    expect(
      mostUsed([
        c(0, UsageKey.tabUpcoming, 2),
        c(1, UsageKey.tabPeople, 3),
        c(2, UsageKey.tabReachOut, 5),
        c(3, UsageKey.tabUpcoming),
        c(3, UsageKey.interactionLogged, 9),
      ], UsageGroup.tab),
      [
        (UsageKey.tabReachOut, 5),
        (UsageKey.tabPeople, 3),
        (UsageKey.tabUpcoming, 3),
      ],
    );
  });

  group('BR-USAGE-06 the invitation', () {
    final on = UsageState(since: since);
    test('from day 60 after since, not before', () {
      expect(showUsageInvite(on, day(59)), isFalse);
      expect(showUsageInvite(on, day(60)), isTrue);
    });

    test("never while off, after Don't ask again, or with nothing counted", () {
      expect(showUsageInvite(on.copyWith(enabled: false), day(90)), isFalse);
      expect(showUsageInvite(on.copyWith(inviteNever: true), day(90)), isFalse);
      expect(showUsageInvite(const UsageState(), day(90)), isFalse);
    });

    test('Not now hides it for 30 days', () {
      final later = on.copyWith(inviteLater: day(61));
      expect(showUsageInvite(later, day(90)), isFalse);
      expect(showUsageInvite(later, day(91)), isTrue);
    });
  });
}
