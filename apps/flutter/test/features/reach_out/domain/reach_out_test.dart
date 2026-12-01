import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/goals/domain/goal.dart';
import 'package:circles/features/goals/domain/goal_rules.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/reach_out/domain/reach_out.dart';
import 'package:flutter_test/flutter_test.dart';

Person _p(String name) => Person(
  id: name,
  circleId: 'friends',
  firstName: name,
  createdAt: DateTime.utc(2026),
);

const CommunicationGoal _weekly = CommunicationGoal(
  count: 1,
  period: CadencePeriod.week,
);
const CommunicationGoal _quarterly = CommunicationGoal(
  count: 1,
  period: CadencePeriod.quarter,
);

void main() {
  final today = DateTime.utc(2027, 3, 10);

  List<ReachOutEntry> run({
    List<Person> people = const [],
    Map<String, (CommunicationGoal?, ContactStatus)> statuses = const {},
    List<(ImportantDate, Person)> dates = const [],
    List<(FollowUp, Person)> followUps = const [],
    List<(FollowUp, Person)> planned = const [],
  }) => reachOut(
    people: people,
    statuses: statuses,
    dates: dates,
    followUps: followUps,
    today: today,
    planned: planned,
  );

  group('BR-REACH-01 sections and order', () {
    test('AC2 Today → Overdue (by ratio) → Due today → Coming up', () {
      final ann = _p('Ann');
      final bo = _p('Bo');
      final cy = _p('Cy');
      final di = _p('Di');
      final ed = _p('Ed');
      final fy = _p('Fy');
      final r = run(
        people: [ann, bo, cy, di, ed, fy],
        statuses: {
          // 10 days over a quarterly goal (ratio 0.11) …
          'Bo': (_quarterly, const ContactStatus.overdue(days: 10)),
          // … ranks below 3 days over a weekly one (ratio 0.43).
          'Cy': (_weekly, const ContactStatus.overdue(days: 3)),
          'Di': (_weekly, const ContactStatus.dueToday()),
          'Ed': (_weekly, const ContactStatus.dueSoon(dueIn: 1)),
          'Fy': (_weekly, const ContactStatus.onTrack(dueIn: 5)),
        },
        dates: [
          (
            const ImportantDate(
              id: 'd',
              personId: 'Ann',
              kind: DateKind.birthday,
              date: StoredDate(3, 10),
            ),
            ann,
          ),
        ],
      );
      expect(r.map((e) => (e.person.id, e.section)), [
        ('Ann', ReachOutSection.today),
        ('Cy', ReachOutSection.overdue),
        ('Bo', ReachOutSection.overdue),
        ('Di', ReachOutSection.dueToday),
        ('Ed', ReachOutSection.comingUp),
      ]);
    });

    test('follow-ups due today or earlier go to Today; later ones do not', () {
      final ann = _p('Ann');
      final bo = _p('Bo');
      FollowUp f(String id, String person, int day) => FollowUp(
        id: id,
        personId: person,
        dueDate: DateTime.utc(2027, 3, day),
        topics: 'the exam',
        createdAt: DateTime.utc(2026),
      );
      final r = run(
        people: [ann, bo],
        followUps: [(f('f1', 'Ann', 8), ann), (f('f2', 'Bo', 11), bo)],
      );
      expect(r.single.person.id, 'Ann');
      expect(r.single.section, ReachOutSection.today);
      expect(
        r.single.reasons.single,
        isA<FollowUpReason>().having((x) => x.followUp.id, 'id', 'f1'),
      );
    });

    test('ties are sorted by name', () {
      final r = run(
        people: [_p('Zoe'), _p('Ana')],
        statuses: {
          'Zoe': (_weekly, const ContactStatus.dueToday()),
          'Ana': (_weekly, const ContactStatus.dueToday()),
        },
      );
      expect(r.map((e) => e.person.id), ['Ana', 'Zoe']);
    });
  });

  group('BR-REACH-02 once per person, every reason', () {
    test('AC3 birthday today + overdue → once, under Today, both reasons', () {
      final ann = _p('Ann');
      final r = run(
        people: [ann],
        statuses: {'Ann': (_weekly, const ContactStatus.overdue(days: 5))},
        dates: [
          (
            const ImportantDate(
              id: 'd',
              personId: 'Ann',
              kind: DateKind.birthday,
              date: StoredDate(3, 10),
            ),
            ann,
          ),
        ],
      );
      expect(r, hasLength(1));
      expect(r.single.section, ReachOutSection.today);
      expect(r.single.reasons, [
        isA<DateReason>(),
        isA<GoalReason>().having(
          (g) => g.status,
          'status',
          const ContactStatus.overdue(days: 5),
        ),
      ]);
    });

    test('a date that is not today is not a reason; nobody else appears', () {
      final ann = _p('Ann');
      final r = run(
        people: [ann],
        statuses: {'Ann': (_weekly, const ContactStatus.onTrack(dueIn: 3))},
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
      );
      expect(r, isEmpty);
    });
  });

  group('BR-REM-07 daily summary counts', () {
    test('Overdue or Due today per day for the next 7 days', () {
      final counts = summaryCountsFor(
        goals: [
          // due on day 0 (today), stays overdue after
          (goal: _weekly, startDay: today.subtract(const Duration(days: 7))),
          // due in 3 days
          (goal: _weekly, startDay: today.subtract(const Duration(days: 4))),
          // never due within the week
          (goal: _quarterly, startDay: today),
        ],
        today: today,
      );
      expect(counts, hasLength(7));
      expect(counts.values.toList(), [1, 1, 1, 2, 2, 2, 2]);
      expect(counts.keys.first, today);
    });
  });

  group('BR-REACH-03 This week', () {
    FollowUp planned(String id, String person, DateTime day) => FollowUp(
      id: id,
      personId: person,
      dueDate: day,
      origin: FollowUpOrigin.weeklyPlan,
      createdAt: DateTime.utc(2026),
    );

    test('AC12 after Today, in plan order; planned people leave the goal '
        'sections', () {
      final ann = _p('Ann');
      final bo = _p('Bo');
      final cy = _p('Cy');
      final bf = planned('b', 'Bo', DateTime.utc(2027, 3, 11));
      final cf = planned('c', 'Cy', DateTime.utc(2027, 3, 12));
      final r = run(
        people: [ann, bo, cy],
        statuses: {
          'Ann': (_weekly, const ContactStatus.overdue(days: 3)),
          'Cy': (_weekly, const ContactStatus.overdue(days: 9)),
        },
        followUps: [
          (
            FollowUp(
              id: 'a',
              personId: 'Ann',
              dueDate: today,
              createdAt: DateTime.utc(2026),
            ),
            ann,
          ),
        ],
        planned: [(bf, bo), (cf, cy)],
      );
      expect(r.map((e) => (e.person.id, e.section)), [
        ('Ann', ReachOutSection.today),
        ('Bo', ReachOutSection.thisWeek),
        ('Cy', ReachOutSection.thisWeek),
      ]);
      expect(r[2].reasons, [ReachOutReason.planned(cf)]);
    });

    test('someone with something today stays in Today only', () {
      final ann = _p('Ann');
      final r = run(
        people: [ann],
        followUps: [
          (
            FollowUp(
              id: 'a',
              personId: 'Ann',
              dueDate: today,
              createdAt: DateTime.utc(2026),
            ),
            ann,
          ),
        ],
        planned: [(planned('p', 'Ann', DateTime.utc(2027, 3, 12)), ann)],
      );
      expect(r.single.section, ReachOutSection.today);
    });
  });
}
