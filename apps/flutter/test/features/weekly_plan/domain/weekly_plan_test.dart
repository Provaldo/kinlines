import 'package:circles/core/utils/day_time.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/goals/domain/goal_rules.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/weekly_plan/domain/weekly_plan.dart';
import 'package:flutter_test/flutter_test.dart';

Person _p(String name, {bool favorite = false}) => Person(
  id: name,
  circleId: 'friends',
  firstName: name,
  isFavorite: favorite,
  createdAt: DateTime.utc(2026),
);

DateTime _d(int month, int day) => DateTime.utc(2027, month, day);

FollowUp _f(
  String id,
  String personId,
  DateTime due, {
  FollowUpOrigin origin = FollowUpOrigin.weeklyPlan,
  DayTime? time,
  FollowUpStatus status = FollowUpStatus.open,
  String? topics,
}) => FollowUp(
  id: id,
  personId: personId,
  dueDate: due,
  dueTime: time,
  origin: origin,
  status: status,
  topics: topics,
  createdAt: DateTime.utc(2026),
);

void main() {
  // 2027-03-07 is a Sunday; 2027-03-10 a Wednesday.
  final sunday = _d(3, 7);
  final wednesday = _d(3, 10);
  const s = WeeklyPlanSettings();

  group('BR-PLAN-03 weeks', () {
    test('weeks run Monday–Sunday', () {
      expect(weekStart(wednesday), _d(3, 8));
      expect(weekStart(sunday), _d(3, 1));
      expect(weekStart(_d(3, 8)), _d(3, 8));
    });

    test('planning on Sunday plans the next week', () {
      expect(planWeek(sunday, s), _d(3, 8));
      expect(planWeekEnd(sunday, s), _d(3, 14));
    });

    test('mid-week the plan is for the current week', () {
      expect(planWeek(wednesday, s), _d(3, 8));
      // Saturday after a Sunday planning day: still the current week.
      expect(planWeek(_d(3, 13), s), _d(3, 8));
    });

    test('a weekday planning day plans its own week', () {
      const wed = WeeklyPlanSettings(weekday: DateTime.wednesday);
      expect(planWeek(wednesday, wed), _d(3, 8));
      // Monday before the next Wednesday: the current week, not the past one.
      expect(planWeek(_d(3, 15), wed), _d(3, 15));
    });

    test('Saturday planning plans the next week from Saturday on', () {
      const sat = WeeklyPlanSettings(weekday: DateTime.saturday);
      expect(planWeek(_d(3, 13), sat), _d(3, 15));
      expect(planWeek(_d(3, 14), sat), _d(3, 15));
    });

    test('plan days run from today to the plan week Sunday', () {
      final days = planDays(sunday, s);
      expect(days.first, sunday);
      expect(days.last, _d(3, 14));
      expect(days, hasLength(8));
      expect(planDays(wednesday, s), hasLength(5));
    });

    test('last week range is the week before the plan week', () {
      expect(lastWeekRange(sunday, s), (_d(3, 1), _d(3, 8)));
    });
  });

  group('BR-PLAN-05 card', () {
    test('shows until the plan week is saved or dismissed', () {
      expect(showPlanCard(sunday, s), isTrue);
      expect(
        showPlanCard(sunday, s.copyWith(lastSavedWeek: _d(3, 8))),
        isFalse,
      );
      expect(
        showPlanCard(sunday, s.copyWith(cardDismissedWeek: _d(3, 8))),
        isFalse,
      );
      // The next Sunday plans a new week.
      expect(
        showPlanCard(_d(3, 14), s.copyWith(lastSavedWeek: _d(3, 8))),
        isTrue,
      );
    });

    test('only on the planning day, even if the week was never planned', () {
      expect(showPlanCard(wednesday, s), isFalse);
      expect(showPlanCard(_d(3, 8), s), isFalse);
      const wed = WeeklyPlanSettings(weekday: DateTime.wednesday);
      expect(showPlanCard(wednesday, wed), isTrue);
      expect(showPlanCard(sunday, wed), isFalse);
    });

    test('never when weekly planning is off', () {
      expect(showPlanCard(sunday, s.copyWith(enabled: false)), isFalse);
    });
  });

  group('BR-PLAN-02 suggestions', () {
    test('dates, then follow-ups, then Overdue, Due, quiet favorites', () {
      final ann = _p('Ann');
      final bo = _p('Bo');
      final cy = _p('Cy');
      final di = _p('Di');
      final ed = _p('Ed', favorite: true);
      final fy = _p('Fy', favorite: true);
      final r = planSuggestions(
        people: [ann, bo, cy, di, ed, fy],
        statuses: {
          'Cy': const ContactStatus.overdue(days: 4),
          'Di': const ContactStatus.dueSoon(dueIn: 2),
          // Ann also overdue: her date wins.
          'Ann': const ContactStatus.overdue(days: 9),
        },
        dates: [
          (
            const ImportantDate(
              id: 'd',
              personId: 'Ann',
              kind: DateKind.birthday,
              date: StoredDate(3, 11),
            ),
            ann,
          ),
        ],
        followUps: [
          (_f('f', 'Bo', _d(3, 9), origin: FollowUpOrigin.manual), bo),
        ],
        lastContacted: {
          'Ed': DateTime.utc(2027, 1, 20),
          // Fy talked to recently: not suggested.
          'Fy': DateTime.utc(2027, 3),
        },
        today: sunday,
        settings: s,
      );
      expect(r.map((e) => e.person.id), ['Ann', 'Bo', 'Cy', 'Di', 'Ed']);
      expect(
        r[0].reason,
        PlanReason.date(
          const ImportantDate(
            id: 'd',
            personId: 'Ann',
            kind: DateKind.birthday,
            date: StoredDate(3, 11),
          ),
          _d(3, 11),
        ),
      );
      expect(r[4].reason, const PlanReason.quietFavorite(46));
    });

    test('dates after the plan week and weekly-plan follow-ups are not '
        'reasons', () {
      final ann = _p('Ann');
      final bo = _p('Bo');
      final r = planSuggestions(
        people: [ann, bo],
        statuses: const {},
        dates: [
          (
            const ImportantDate(
              id: 'd',
              personId: 'Ann',
              kind: DateKind.birthday,
              date: StoredDate(3, 15),
            ),
            ann,
          ),
        ],
        followUps: [(_f('f', 'Bo', _d(3, 9)), bo)],
        lastContacted: const {},
        today: sunday,
        settings: s,
      );
      expect(r, isEmpty);
    });

    test('a favorite never contacted counts from when they were added', () {
      final ed = _p('Ed', favorite: true);
      final r = planSuggestions(
        people: [ed],
        statuses: const {},
        dates: const [],
        followUps: const [],
        lastContacted: const {},
        today: sunday,
        settings: s,
      );
      expect(r.single.reason, isA<PlanFavoriteReason>());
    });

    test('at most 10', () {
      final people = [
        for (var i = 0; i < 14; i++) _p('P${i.toString().padLeft(2, '0')}'),
      ];
      final r = planSuggestions(
        people: people,
        statuses: {
          for (final p in people) p.id: const ContactStatus.overdue(days: 1),
        },
        dates: const [],
        followUps: const [],
        lastContacted: const {},
        today: sunday,
        settings: s,
      );
      expect(r, hasLength(maxPlanSuggestions));
    });
  });

  group('BR-PLAN-03 plan and carry-over', () {
    final ann = _p('Ann');
    final bo = _p('Bo');

    test('carry-over: open planned items from before the plan week', () {
      final items = [
        (_f('old', 'Ann', _d(3, 3)), ann),
        (_f('done', 'Bo', _d(3, 4), status: FollowUpStatus.done), bo),
        (_f('manual', 'Bo', _d(3, 4), origin: FollowUpOrigin.manual), bo),
        (_f('today', 'Bo', sunday), bo),
      ];
      expect(carryOver(items, sunday, s).map((e) => e.$1.id), ['old']);
    });

    test('current plan: open planned items from today to the week end', () {
      final items = [
        (_f('a', 'Ann', _d(3, 9)), ann),
        (_f('past', 'Bo', _d(3, 3)), bo),
        (_f('next', 'Bo', _d(3, 15)), bo),
      ];
      expect(currentPlan(items, sunday, s).keys, ['Ann']);
    });

    test('diff: create new, update changed, keep same, dismiss unchosen', () {
      final existing = {
        'Ann': _f('a', 'Ann', _d(3, 9), topics: 'move'),
        'Bo': _f('b', 'Bo', _d(3, 10)),
        'Cy': _f('c', 'Cy', _d(3, 11)),
      };
      final changes = diffPlan(existing, [
        PlanChoice(personId: 'Ann', day: _d(3, 9), note: ' move '),
        PlanChoice(personId: 'Bo', day: _d(3, 12), time: const DayTime(19, 0)),
        PlanChoice(personId: 'Di', day: _d(3, 13), note: '  '),
      ]);
      expect(changes.create.single.$1, 'Di');
      expect(changes.create.single.$2.topics, isNull);
      expect(changes.create.single.$2.origin, FollowUpOrigin.weeklyPlan);
      expect(changes.update.single.$1, 'b');
      expect(changes.update.single.$2.dueTime, const DayTime(19, 0));
      expect(changes.update.single.$2.dueDate, _d(3, 12));
      expect(changes.dismiss, ['c']);
    });
  });

  group('BR-REACH-03 this week', () {
    test('from tomorrow to the week end, by day, time (untimed last), '
        'name', () {
      final ann = _p('Ann');
      final bo = _p('Bo');
      final cy = _p('Cy');
      final items = [
        (_f('1', 'Cy', _d(3, 9)), cy),
        (_f('2', 'Bo', _d(3, 9), time: const DayTime(19, 0)), bo),
        (_f('3', 'Ann', _d(3, 8)), ann),
        (_f('today', 'Ann', sunday), ann),
        (_f('later', 'Ann', _d(3, 15)), ann),
        (_f('m', 'Bo', _d(3, 8), origin: FollowUpOrigin.manual), bo),
      ];
      expect(thisWeekItems(items, sunday, s).map((e) => e.$1.id), [
        '3',
        '2',
        '1',
      ]);
    });
  });

  group('BR-PLAN-01 reminder times', () {
    test('every planning day at the time, after now, before until', () {
      final times = planReminderTimes(
        s,
        DateTime(2027, 3, 7, 20),
        DateTime(2027, 3, 29),
      );
      expect(times, [
        DateTime(2027, 3, 14, 19),
        DateTime(2027, 3, 21, 19),
        DateTime(2027, 3, 28, 19),
      ]);
      expect(
        planReminderTimes(s, DateTime(2027, 3, 7, 18), DateTime(2027, 3, 8)),
        [DateTime(2027, 3, 7, 19)],
      );
    });

    test('none when off', () {
      expect(
        planReminderTimes(
          s.copyWith(enabled: false),
          DateTime(2027, 3, 7),
          DateTime(2027, 4, 7),
        ),
        isEmpty,
      );
    });
  });

  group('DayTime', () {
    test('parse and format HH:MM', () {
      expect(DayTime.tryParse('07:05'), const DayTime(7, 5));
      expect(DayTime.tryParse('24:00'), isNull);
      expect(DayTime.tryParse(null), isNull);
      expect(const DayTime(7, 5).format(), '07:05');
    });
  });
}
