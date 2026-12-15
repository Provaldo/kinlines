import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/domain/goal_rules.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';

const CommunicationGoal weekly = CommunicationGoal(
  count: 1,
  period: CadencePeriod.week,
);

void main() {
  final today = DateTime.utc(2027, 3, 10);
  DateTime daysAgo(int n) => today.subtract(Duration(days: n));

  group('BR-GOAL-01 interval and due offset', () {
    test('period / count, rounded half up, at least 1 day', () {
      int offset(int n, CadencePeriod p) =>
          dueOffsetDays(CommunicationGoal(count: n, period: p));
      expect(offset(1, CadencePeriod.week), 7);
      expect(offset(2, CadencePeriod.week), 4); // 3.5
      expect(offset(2, CadencePeriod.month), 15);
      expect(offset(1, CadencePeriod.quarter), 91);
      expect(offset(1, CadencePeriod.year), 365);
      expect(offset(10, CadencePeriod.week), 1); // 0.7
    });

    test('summary interval in days (for "About every …")', () {
      expect(
        targetIntervalDays(
          const CommunicationGoal(count: 2, period: CadencePeriod.month),
        ),
        15,
      );
    });
  });

  group('BR-GOAL-02 effective goal', () {
    const custom = CommunicationGoal(count: 2, period: CadencePeriod.month);
    const off = CommunicationGoal(
      count: 1,
      period: CadencePeriod.week,
      enabled: false,
    );

    test('person custom wins; disabled person goal = no goal', () {
      expect(effectiveGoal(person: custom, circle: weekly), custom);
      expect(effectiveGoal(person: off, circle: weekly), isNull);
    });

    test('no person goal → circle goal if enabled', () {
      expect(effectiveGoal(person: null, circle: weekly), weekly);
      expect(effectiveGoal(person: null, circle: off), isNull);
      expect(effectiveGoal(person: null, circle: null), isNull);
    });
  });

  group('BR-GOAL-03/04 status (AC3, AC4)', () {
    ContactStatus status({DateTime? last, DateTime? added}) => contactStatus(
      goal: weekly,
      lastContactDay: last,
      addedDay: added ?? daysAgo(100),
      today: today,
    );

    test('AC3 1/week table', () {
      expect(status(last: daysAgo(3)), const ContactStatus.onTrack(dueIn: 4));
      expect(status(last: daysAgo(5)), const ContactStatus.onTrack(dueIn: 2));
      expect(status(last: daysAgo(6)), const ContactStatus.dueSoon(dueIn: 1));
      expect(status(last: daysAgo(7)), const ContactStatus.dueToday());
      expect(status(last: daysAgo(10)), const ContactStatus.overdue(days: 3));
    });

    test('due soon window is 20% of the interval, at least 1 day', () {
      const monthly = CommunicationGoal(count: 1, period: CadencePeriod.month);
      ContactStatus m(int ago) => contactStatus(
        goal: monthly,
        lastContactDay: daysAgo(ago),
        addedDay: daysAgo(100),
        today: today,
      );
      expect(m(23), const ContactStatus.onTrack(dueIn: 7));
      expect(m(24), const ContactStatus.dueSoon(dueIn: 6));
    });

    test('AC4 never contacted → due one interval after added', () {
      expect(status(added: today), const ContactStatus.onTrack(dueIn: 7));
      expect(status(added: daysAgo(7)), const ContactStatus.dueToday());
      expect(status(added: daysAgo(9)), const ContactStatus.overdue(days: 2));
    });

    test('no goal → NoGoal', () {
      expect(
        contactStatus(
          goal: null,
          lastContactDay: daysAgo(400),
          addedDay: daysAgo(400),
          today: today,
        ),
        const ContactStatus.noGoal(),
      );
    });

    test('overdue ratio orders by interval (Reach out)', () {
      // 3 days overdue on a weekly goal beats 10 days on a quarterly one.
      expect(
        overdueRatio(weekly, 3),
        greaterThan(
          overdueRatio(
            const CommunicationGoal(count: 1, period: CadencePeriod.quarter),
            10,
          ),
        ),
      );
    });
  });

  group('BR-GOAL-07 defaults', () {
    test('owner decisions 2026-11-23 and 2026-12-06', () {
      CommunicationGoal? g(DefaultCircle c) => defaultGoals[c];
      for (final c in [DefaultCircle.closeFriends, DefaultCircle.flirts]) {
        expect(g(c), weekly, reason: c.key);
      }
      expect(
        g(DefaultCircle.friends),
        const CommunicationGoal(count: 2, period: CadencePeriod.month),
      );
      expect(
        g(DefaultCircle.business),
        const CommunicationGoal(count: 1, period: CadencePeriod.quarter),
      );
      // Family and Romantic: usually in touch anyway, so no goal by default.
      for (final c in [
        DefaultCircle.family,
        DefaultCircle.romantic,
        DefaultCircle.acquaintances,
      ]) {
        expect(g(c), isNull, reason: c.key);
      }
    });
  });

  group('validation and JSON', () {
    test('count is clamped to 1–10', () {
      expect(
        const CommunicationGoal(count: 0, period: CadencePeriod.week).valid,
        isFalse,
      );
      expect(
        const CommunicationGoal(count: 10, period: CadencePeriod.week).valid,
        isTrue,
      );
      expect(
        const CommunicationGoal(count: 11, period: CadencePeriod.week).valid,
        isFalse,
      );
    });

    test('preferred media round-trip as keys', () {
      const media = [Medium.call, Medium.inPerson];
      expect(decodeMedia(encodeMedia(media)), media);
      expect(encodeMedia(media), '["call","in_person"]');
    });
  });
}
