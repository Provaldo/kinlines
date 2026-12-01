import 'package:circles/core/utils/day_time.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/domain/reminder_offset.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/weekly_plan/domain/weekly_plan.dart';
import 'package:flutter_test/flutter_test.dart';

Person _p(String name, {String circle = 'friends'}) => Person(
  id: name,
  circleId: circle,
  firstName: name,
  createdAt: DateTime.utc(2026),
);

ImportantDate _d(
  String id,
  String person,
  StoredDate date, {
  DateKind kind = DateKind.birthday,
  List<ReminderOffset>? offsets,
}) => ImportantDate(
  id: id,
  personId: person,
  kind: kind,
  date: date,
  reminders: offsets,
);

const ReminderOffset _d0 = ReminderOffset.onTheDay;
const ReminderOffset _w1 = ReminderOffset.oneWeek;

FollowUp _f(String id, String person, DateTime day, {bool? notify}) => FollowUp(
  id: id,
  personId: person,
  dueDate: day,
  notify: notify,
  createdAt: DateTime.utc(2026),
);

const _nine = ReminderSettings();

List<PlannedReminder> plan({
  required DateTime now,
  List<(ImportantDate, Person)> dates = const [],
  List<(FollowUp, Person)> followUps = const [],
  Map<String, ReminderRules> rules = const {},
  Map<DateTime, int> summary = const {},
  ReminderSettings settings = _nine,
}) => remindersFor(
  dates: dates,
  followUps: followUps,
  circleRules: rules,
  summary: summary,
  settings: settings,
  now: now,
);

void main() {
  final ann = _p('Ann');
  final march1 = DateTime(2027, 3, 1, 8);

  group('BR-REM-01 defaults and reminder time', () {
    test('AC1 birthday: 1 week before and on the day at 09:00', () {
      final r = plan(
        dates: [(_d('b', 'Ann', const StoredDate(3, 14)), ann)],
        now: march1,
      );
      expect(r.map((x) => x.when), [
        DateTime(2027, 3, 7, 9),
        DateTime(2027, 3, 14, 9),
      ]);
      expect(r.map((x) => x.subject), [
        const ReminderSubject.date(
          kind: DateKind.birthday,
          offset: _w1,
          daysUntil: 7,
        ),
        const ReminderSubject.date(
          kind: DateKind.birthday,
          offset: _d0,
          daysUntil: 0,
        ),
      ]);
      expect(r.first.personId, 'Ann');
      expect(r.first.personLabel, 'Ann');
    });

    test('AC2 name days and custom dates: on the day only', () {
      final r = plan(
        dates: [
          (
            _d('n', 'Ann', const StoredDate(3, 20), kind: DateKind.nameDay),
            ann,
          ),
          (
            const ImportantDate(
              id: 'c',
              personId: 'Ann',
              kind: DateKind.custom,
              label: 'Exam',
              date: StoredDate(3, 22, year: 2027),
              recurrence: Recurrence.none,
            ),
            ann,
          ),
        ],
        now: march1,
      );
      expect(r.map((x) => x.when), [
        DateTime(2027, 3, 20, 9),
        DateTime(2027, 3, 22, 9),
      ]);
      expect(
        (r.last.subject as DateReminder).label,
        'Exam',
        reason: 'custom label kept for the notification text',
      );
    });

    test('AC2 follow-ups remind on their day at the reminder time', () {
      final r = plan(
        followUps: [(_f('f', 'Ann', DateTime.utc(2027, 3, 3)), ann)],
        now: march1,
      );
      expect(r.single.when, DateTime(2027, 3, 3, 9));
      expect(r.single.subject, const ReminderSubject.followUp());
    });

    test('a different reminder time is used', () {
      final r = plan(
        followUps: [(_f('f', 'Ann', DateTime.utc(2027, 3, 3)), ann)],
        settings: const ReminderSettings(hour: 18, minute: 30),
        now: march1,
      );
      expect(r.single.when, DateTime(2027, 3, 3, 18, 30));
    });

    test('times already past today are skipped', () {
      final r = plan(
        followUps: [(_f('f', 'Ann', DateTime.utc(2027, 3)), ann)],
        now: DateTime(2027, 3, 1, 10),
      );
      expect(r, isEmpty);
    });
  });

  group('BR-REM-06 precedence: item → circle → default', () {
    final business = _p('Bo', circle: 'business');
    const businessRules = ReminderRules(
      dateOffsets: {DateKind.birthday: [], DateKind.nameDay: []},
      followUps: false,
    );
    final rules = {'business': businessRules};

    test('AC11 circle turns birthdays and name days off; others default', () {
      final r = plan(
        dates: [
          (_d('b', 'Bo', const StoredDate(3, 14)), business),
          (
            _d('n', 'Bo', const StoredDate(3, 15), kind: DateKind.nameDay),
            business,
          ),
          (
            _d('a', 'Bo', const StoredDate(3, 16), kind: DateKind.anniversary),
            business,
          ),
        ],
        rules: rules,
        now: march1,
      );
      expect(r.map((x) => x.when), [
        DateTime(2027, 3, 9, 9),
        DateTime(2027, 3, 16, 9),
      ]);
    });

    test('AC12 an explicit date setting wins over the circle', () {
      final r = plan(
        dates: [
          (_d('b', 'Bo', const StoredDate(3, 14), offsets: [_d0]), business),
        ],
        rules: rules,
        now: march1,
      );
      expect(r.single.when, DateTime(2027, 3, 14, 9));
    });

    test('an explicit "off" ([]) wins over defaults', () {
      final r = plan(
        dates: [(_d('b', 'Ann', const StoredDate(3, 14), offsets: []), ann)],
        now: march1,
      );
      expect(r, isEmpty);
    });

    test('AC14 circle follow-ups off; an explicit On still reminds', () {
      final r = plan(
        followUps: [
          (_f('silent', 'Bo', DateTime.utc(2027, 3, 3)), business),
          (_f('loud', 'Bo', DateTime.utc(2027, 3, 4), notify: true), business),
        ],
        rules: rules,
        now: march1,
      );
      expect(r.single.sourceId, 'loud');
    });

    test('effectiveOffsets falls back to the defaults', () {
      expect(defaultOffsets[DateKind.birthday], [_w1, _d0]);
      expect(defaultOffsets[DateKind.anniversary], [_w1, _d0]);
      expect(defaultOffsets[DateKind.nameDay], [_d0]);
      expect(defaultOffsets[DateKind.custom], [_d0]);
    });
  });

  group('BR-REM-05 window, cap, master switch', () {
    test('AC4 only the next 60 days', () {
      final r = plan(
        followUps: [
          (_f('in', 'Ann', DateTime.utc(2027, 4, 29)), ann), // day 59
          (_f('out', 'Ann', DateTime.utc(2027, 4, 30)), ann), // day 60
        ],
        now: march1,
      );
      expect(r.map((x) => x.sourceId), ['in']);
    });

    test('AC4 at most 60, nearest first', () {
      final r = plan(
        followUps: [
          for (var i = 0; i < 70; i++)
            (_f('f$i', 'Ann', DateTime.utc(2027, 3, 1 + (i % 50))), ann),
        ],
        now: march1,
      );
      expect(r, hasLength(60));
      for (var i = 1; i < r.length; i++) {
        expect(r[i].when.isBefore(r[i - 1].when), isFalse);
      }
    });

    test('AC8 master switch off → nothing', () {
      final r = plan(
        followUps: [(_f('f', 'Ann', DateTime.utc(2027, 3, 3)), ann)],
        settings: const ReminderSettings(enabled: false),
        now: march1,
      );
      expect(r, isEmpty);
    });

    test('AC3 done or dismissed follow-ups are not reminded', () {
      final done = _f(
        'f',
        'Ann',
        DateTime.utc(2027, 3, 3),
      ).copyWith(status: FollowUpStatus.done);
      expect(plan(followUps: [(done, ann)], now: march1), isEmpty);
    });

    test('ids are stable and unique per source + offset', () {
      final a = plan(
        dates: [(_d('b', 'Ann', const StoredDate(3, 14)), ann)],
        now: march1,
      );
      final b = plan(
        dates: [(_d('b', 'Ann', const StoredDate(3, 14)), ann)],
        now: march1,
      );
      expect(a.map((x) => x.id), b.map((x) => x.id));
      expect(a.map((x) => x.id).toSet(), hasLength(2));
      expect(a.every((x) => x.id >= 0 && x.id < 0x7fffffff), isTrue);
    });
  });

  group('BR-REM-02 29 February', () {
    test('AC9 reminds on 28 February in a non-leap year', () {
      final r = plan(
        dates: [
          (
            _d('b', 'Ann', const StoredDate(2, 29, year: 2000), offsets: [_d0]),
            ann,
          ),
        ],
        now: DateTime(2027, 2, 1, 8),
      );
      expect(r.single.when, DateTime(2027, 2, 28, 9));
    });
  });

  group('rules JSON (circles.reminder_rules)', () {
    test('round-trips; empty means defaults', () {
      const rules = ReminderRules(
        dateOffsets: {
          DateKind.birthday: [],
          DateKind.custom: [_d0, ReminderOffset(n: 2, unit: ReminderUnit.hour)],
        },
        followUps: false,
      );
      expect(ReminderRules.fromJsonString(rules.toJsonString()), rules);
      expect(ReminderRules.fromJsonString(null), const ReminderRules());
      expect(const ReminderRules().isDefault, isTrue);
    });
  });

  group('BR-REM-08 custom reminders (F-007 change 1)', () {
    // Birthday on 14 March; "now" is 1 January 2027, 08:00.
    final jan1 = DateTime(2027, 1, 1, 8);
    List<DateTime> times(List<ReminderOffset> o, {DateTime? now}) => plan(
      dates: [(_d('b', 'Ann', const StoredDate(3, 14), offsets: o), ann)],
      now: now ?? jan1,
    ).map((x) => x.when).toList();

    test('AC16 days, months and hours before', () {
      expect(
        times([
          const ReminderOffset(n: 3, unit: ReminderUnit.day),
        ], now: DateTime(2027, 2, 1, 8)),
        [DateTime(2027, 3, 11, 9)],
      );
      expect(times([const ReminderOffset(n: 2, unit: ReminderUnit.month)]), [
        DateTime(2027, 1, 14, 9),
      ]);
      expect(
        times([const ReminderOffset(n: 2, unit: ReminderUnit.hour)]),
        isEmpty,
        reason: 'outside the 60-day window from 1 January',
      );
      expect(
        plan(
          dates: [
            (
              _d(
                'b',
                'Ann',
                const StoredDate(3, 14),
                offsets: [const ReminderOffset(n: 2, unit: ReminderUnit.hour)],
              ),
              ann,
            ),
          ],
          now: march1,
        ).single.when,
        DateTime(2027, 3, 13, 22),
        reason: 'hours count back from midnight at the start of the day',
      );
    });

    test('0 hours = midnight on the day; weeks = 7 days at reminder time', () {
      final r = plan(
        dates: [
          (
            _d(
              'b',
              'Ann',
              const StoredDate(3, 14),
              offsets: const [
                ReminderOffset(n: 0, unit: ReminderUnit.hour),
                ReminderOffset(n: 2, unit: ReminderUnit.week),
              ],
            ),
            ann,
          ),
        ],
        now: DateTime(2027, 2, 1, 8),
      );
      expect(r.map((x) => x.when), [
        DateTime(2027, 2, 28, 9),
        DateTime(2027, 3, 14),
      ]);
    });

    test('months clamp to the end of the month', () {
      final fire = reminderTime(
        const ReminderOffset(n: 1, unit: ReminderUnit.month),
        DateTime.utc(2027, 5, 31),
        _nine,
      );
      expect(fire, DateTime(2027, 4, 30, 9));
    });

    test('the occurrence after this year is used when this one is past', () {
      // On 20 October, "2 months before" a 5 January birthday belongs to
      // next year's occurrence: it fires on 5 November.
      final r = plan(
        dates: [
          (
            _d(
              'b',
              'Ann',
              const StoredDate(1, 5),
              offsets: const [ReminderOffset(n: 2, unit: ReminderUnit.month)],
            ),
            ann,
          ),
        ],
        now: DateTime(2027, 10, 20, 8),
      );
      expect(r.single.when, DateTime(2027, 11, 5, 9));
      expect((r.single.subject as DateReminder).daysUntil, 61);
    });

    test('ids differ per offset', () {
      final r = plan(
        dates: [
          (
            _d(
              'b',
              'Ann',
              const StoredDate(3, 14),
              offsets: const [
                ReminderOffset(n: 1, unit: ReminderUnit.day),
                ReminderOffset(n: 1, unit: ReminderUnit.hour),
              ],
            ),
            ann,
          ),
        ],
        now: march1,
      );
      expect(r.map((x) => x.id).toSet(), hasLength(2));
    });
  });

  group('AC20 editing a reminder set', () {
    test('adds, normalizes 0 weeks/months to on the day, no duplicates', () {
      var set = addOffset(const [], _d0);
      set = addOffset(set, const ReminderOffset(n: 0, unit: ReminderUnit.week));
      expect(set, [_d0]);
      set = addOffset(set, _w1);
      expect(set, [_d0, _w1]);
    });

    test('at most 5', () {
      var set = const <ReminderOffset>[];
      for (var n = 1; n <= 7; n++) {
        set = addOffset(set, ReminderOffset(n: n, unit: ReminderUnit.day));
      }
      expect(set, hasLength(maxRemindersPerDate));
    });

    test('JSON: {n, unit} items', () {
      const set = [_w1, ReminderOffset(n: 2, unit: ReminderUnit.hour)];
      expect(
        encodeOffsets(set),
        '[{"n":1,"unit":"week"},{"n":2,"unit":"hour"}]',
      );
      expect(decodeOffsets(encodeOffsets(set)), set);
      expect(decodeOffsets(null), isNull);
      expect(decodeOffsets('[]'), isEmpty);
    });
  });

  group('BR-REM-07 daily reach-out summary (F-009)', () {
    final mar1 = DateTime.utc(2027, 3);
    final summary = {
      mar1: 2,
      mar1.add(const Duration(days: 1)): 0,
      mar1.add(const Duration(days: 2)): 3,
    };

    test('AC7 one per day with N >= 1, at the reminder time; none for 0', () {
      final r = plan(summary: summary, now: march1);
      expect(r.map((x) => (x.when, x.subject)), [
        (DateTime(2027, 3, 1, 9), const ReminderSubject.reachOut(count: 2)),
        (DateTime(2027, 3, 3, 9), const ReminderSubject.reachOut(count: 3)),
      ]);
      expect(r.first.personId, isEmpty, reason: 'opens Reach out, no person');
    });

    test('AC7 off with its switch or the master switch', () {
      expect(
        plan(
          summary: summary,
          settings: const ReminderSettings(reachOutSummary: false),
          now: march1,
        ),
        isEmpty,
      );
      expect(
        plan(
          summary: summary,
          settings: const ReminderSettings(enabled: false),
          now: march1,
        ),
        isEmpty,
      );
    });

    test('summaries give way to date and follow-up reminders at the cap', () {
      final r = plan(
        summary: summary,
        followUps: [
          for (var i = 0; i < 60; i++)
            (_f('f$i', 'Ann', DateTime.utc(2027, 3, 2 + (i % 40))), ann),
        ],
        now: march1,
      );
      expect(r, hasLength(60));
      expect(
        r.whereType<PlannedReminder>().where(
          (x) => x.subject is ReachOutSummary,
        ),
        isEmpty,
      );
    });
  });

  group('F-016 weekly planning', () {
    test('AC6 BR-PLAN-04 a timed follow-up reminds at its own time', () {
      final r = plan(
        followUps: [
          (
            _f(
              'f',
              'Ann',
              DateTime.utc(2027, 3, 3),
            ).copyWith(dueTime: const DayTime(19, 30)),
            ann,
          ),
        ],
        now: march1,
      );
      expect(r.single.when, DateTime(2027, 3, 3, 19, 30));
    });

    test('AC6 the circle follow-up rule still applies to timed ones', () {
      final r = plan(
        followUps: [
          (
            _f(
              'f',
              'Ann',
              DateTime.utc(2027, 3, 3),
            ).copyWith(dueTime: const DayTime(19, 30)),
            ann,
          ),
        ],
        rules: {'friends': const ReminderRules(followUps: false)},
        now: march1,
      );
      expect(r, isEmpty);
    });

    test('AC1 BR-PLAN-01 "Plan your week" every Sunday at 19:00, no names', () {
      final r = remindersFor(
        dates: const [],
        followUps: const [],
        circleRules: const {},
        settings: _nine,
        now: march1,
        weeklyPlan: const WeeklyPlanSettings(),
      );
      expect(r.first.when, DateTime(2027, 3, 7, 19));
      expect(r.first.subject, const ReminderSubject.weeklyPlan());
      expect(r.first.personLabel, isEmpty);
      expect(r, hasLength(8)); // Sundays 7 Mar – 25 Apr (60-day window)
    });

    test('AC1 none when the master switch is off', () {
      final r = remindersFor(
        dates: const [],
        followUps: const [],
        circleRules: const {},
        settings: _nine.copyWith(enabled: false),
        now: march1,
        weeklyPlan: const WeeklyPlanSettings(),
      );
      expect(r, isEmpty);
    });
  });
}
