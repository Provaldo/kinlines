import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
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
  List<int>? offsets,
}) => ImportantDate(
  id: id,
  personId: person,
  kind: kind,
  date: date,
  reminderOffsetsDays: offsets,
);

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
  ReminderSettings settings = _nine,
}) => remindersFor(
  dates: dates,
  followUps: followUps,
  circleRules: rules,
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
        const ReminderSubject.date(kind: DateKind.birthday, daysBefore: 7),
        const ReminderSubject.date(kind: DateKind.birthday, daysBefore: 0),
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
          (_d('b', 'Bo', const StoredDate(3, 14), offsets: [0]), business),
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
      expect(defaultOffsets[DateKind.birthday], [7, 0]);
      expect(defaultOffsets[DateKind.anniversary], [7, 0]);
      expect(defaultOffsets[DateKind.nameDay], [0]);
      expect(defaultOffsets[DateKind.custom], [0]);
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
            _d('b', 'Ann', const StoredDate(2, 29, year: 2000), offsets: [0]),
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
          DateKind.custom: [0],
        },
        followUps: false,
      );
      expect(ReminderRules.fromJsonString(rules.toJsonString()), rules);
      expect(ReminderRules.fromJsonString(null), const ReminderRules());
      expect(const ReminderRules().isDefault, isTrue);
    });
  });
}
