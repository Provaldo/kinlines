import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_follow_ups_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-006 acceptance tests; "now" is pinned (10 March 2027, 12:00 local).
void main() {
  late FakePeopleRepository people;
  late FakeFollowUpsRepository followUps;
  late FakeInteractionsRepository interactions;
  late FakeDatesRepository dates;
  final now = DateTime(2027, 3, 10, 12);
  DateTime day(int d) => DateTime.utc(2027, 3, d);

  setUp(() {
    people = FakePeopleRepository();
    followUps = FakeFollowUpsRepository(people);
    interactions = FakeInteractionsRepository();
    dates = FakeDatesRepository(people);
  });

  Future<void> pump(WidgetTester tester) => pumpCirclesApp(
    tester,
    people: people,
    followUps: followUps,
    interactions: interactions,
    dates: dates,
    now: now,
  );

  Finder field(String id) => find.descendant(
    of: find.byKey(Key(id)),
    matching: find.byType(EditableText),
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
  }

  Future<void> saveInteraction(WidgetTester tester) async {
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);
  }

  Future<FollowUp> seed(String personId, DateTime due, {String? topics}) =>
      followUps.create(personId, FollowUpDraft(dueDate: due, topics: topics));

  testWidgets('AC1 a follow-up "in a week" with topics shows on the profile '
      'and in Upcoming', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-follow-up');
    await tapKey(tester, 'follow-up-day-inAWeek');
    await tester.enterText(
      field('field-follow-up-topics'),
      'Ask about the exam',
    );
    await tapKey(tester, 'btn-save-follow-up');

    final f = followUps.openOf(ann.id).single;
    expect(f.dueDate, day(17));
    expect(f.notify, isTrue, reason: 'Yes by default');
    expect(find.text('Ask about the exam'), findsOneWidget);

    await pageBack(tester);
    await tester.pumpAndSettle();
    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'btn-upcoming-view'); // the list (F-021)
    expect(find.byKey(Key('upcoming-follow-up-${f.id}')), findsOneWidget);
    expect(find.textContaining('Ask about the exam'), findsOneWidget);
  });

  testWidgets('phone check: swiping away a follow-up with topics asks '
      'first; Discard closes it and saves nothing', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-follow-up');
    await tester.enterText(field('field-follow-up-topics'), 'the exam');
    await tester.pump();
    await tester.fling(
      find.byKey(const Key('sheet-drag-handle')),
      const Offset(0, 600),
      2000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tapKey(tester, 'btn-discard');
    expect(find.byKey(const Key('btn-save-follow-up')), findsNothing);
    expect(followUps.openOf(ann.id), isEmpty);
  });

  testWidgets('F-021 AC7: "+" on Upcoming → pick someone → a reconnect on '
      'the day picked on the calendar', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(const Key('btn-reach-out-add')), findsNothing);
    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'day-2027-03-19');
    await tapKey(tester, 'btn-upcoming-add');
    await tapKey(tester, 'add-reconnect'); // F-021 change 1
    await tapKey(tester, 'picker-${ann.id}');
    await tapKey(tester, 'btn-save-follow-up');
    expect(followUps.openOf(ann.id).single.dueDate, day(19));
    expect(find.text('Reconnect added'), findsOneWidget);
    expect(find.byKey(const Key('screen-upcoming')), findsOneWidget);
  });

  testWidgets('polish #25 #27: Remind me is Yes (with when) / No, Yes by '
      'default', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-follow-up');
    expect(find.byKey(const Key('follow-up-remind-circle')), findsNothing);
    expect(find.text('Yes, at 9:00 AM'), findsOneWidget);
    expect(find.text('No reminder'), findsOneWidget);
    expect(find.byKey(const Key('follow-up-remind-help')), findsOneWidget);
    expect(
      find.textContaining('daily reminder time (9:00 AM)'),
      findsOneWidget,
    );
  });

  testWidgets('AC2 the date picker offers no past days; topics optional', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-follow-up');
    await tapKey(tester, 'follow-up-day-pick');
    await tester.tap(find.text('5'), warnIfMissed: false); // past: disabled
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-save-follow-up');

    final f = followUps.openOf(ann.id).single;
    expect(f.dueDate.isBefore(day(10)), isFalse);
    expect(f.topics, isNull);
  });

  testWidgets('AC3 waiting: icon + "Waiting · N days" on the profile and '
      'on Reach out; not on Upcoming (F-021)', (tester) async {
    final ann = people.seed('Ann');
    final overdue = await seed(ann.id, day(7));
    await pump(tester);

    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(Key('reach-out-${ann.id}')), findsOneWidget);
    await tapKey(tester, 'tab-upcoming');
    expect(find.byKey(Key('upcoming-follow-up-${overdue.id}')), findsNothing);
    await tapKey(tester, 'btn-upcoming-view');
    expect(find.byKey(Key('upcoming-follow-up-${overdue.id}')), findsNothing);

    await tapKey(tester, 'tab-people');
    await tapKey(tester, 'person-${ann.id}');
    expect(find.text('Waiting · 3 days'), findsOneWidget);
    expect(find.byIcon(Icons.running_with_errors_rounded), findsOneWidget);
  });

  testWidgets('AC4 Done and Dismiss remove it, with Undo', (tester) async {
    final ann = people.seed('Ann');
    final a = await seed(ann.id, day(12), topics: 'Gift');
    final b = await seed(ann.id, day(14), topics: 'Trip');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    await tapKey(tester, 'btn-follow-up-done-${a.id}');
    expect(find.text('Gift'), findsNothing);
    expect(followUps.byId(a.id).status, FollowUpStatus.done);
    await tapKey(tester, 'btn-undo');
    expect(find.text('Gift'), findsOneWidget);

    await tapKey(tester, 'follow-up-menu-${b.id}');
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(followUps.byId(b.id).status, FollowUpStatus.dismissed);
    expect(find.text('Trip'), findsNothing);
  });

  testWidgets('AC5 logging offers to complete due follow-ups (not later '
      'ones) and links the interaction', (tester) async {
    final ann = people.seed('Ann');
    final overdue = await seed(ann.id, day(8));
    final dueToday = await seed(ann.id, day(10));
    final later = await seed(ann.id, day(20));
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-call');
    await saveInteraction(tester);
    expect(find.text('Mark 2 reconnects as done?'), findsOneWidget);
    await tapKey(tester, 'btn-complete-yes');

    final logged = interactions.of(ann.id).single;
    for (final f in [overdue, dueToday]) {
      final now = followUps.byId(f.id);
      expect(now.status, FollowUpStatus.done);
      expect(now.completedByInteractionId, logged.id);
    }
    expect(followUps.byId(later.id).isOpen, isTrue);
  });

  testWidgets('AC5 "Not now" leaves them open', (tester) async {
    final ann = people.seed('Ann');
    final f = await seed(ann.id, day(9));
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-message');
    await saveInteraction(tester);
    await tapKey(tester, 'btn-complete-no');
    expect(followUps.byId(f.id).isOpen, isTrue);
  });

  testWidgets('AC6 after logging, one tap adds a follow-up', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-call');
    await saveInteraction(tester);

    await tapKey(tester, 'btn-snack-add-follow-up');
    await tapKey(tester, 'follow-up-day-tomorrow');
    await tapKey(tester, 'btn-save-follow-up');
    expect(followUps.openOf(ann.id).single.dueDate, day(11));
  });

  testWidgets('AC7 + menu → Add follow-up → pick a person', (tester) async {
    final ann = people.seed('Ann');
    people.seed('Bob');
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-add-follow-up');
    expect(find.text('Reconnect with…'), findsOneWidget);
    await tapKey(tester, 'picker-${ann.id}');
    await tapKey(tester, 'follow-up-day-today');
    await tapKey(tester, 'btn-save-follow-up');

    expect(followUps.openOf(ann.id).single.dueDate, day(10));
    expect(find.text('Reconnect added'), findsOneWidget);
    expect(interactions.of(ann.id), isEmpty);
  });

  testWidgets('AC8 Upcoming order: same day follow-ups before dates; '
      'archived people excluded', (tester) async {
    final ann = people.seed('Ann');
    final zoe = people.seed('Zoe');
    final old = people.seed('Old', archived: true);
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 12)),
    );
    final f = await seed(zoe.id, day(12));
    await seed(old.id, day(11));
    await pump(tester);
    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'btn-upcoming-view');

    final birthday = dates.of(ann.id).single;
    expect(
      tester.getTopLeft(find.byKey(Key('upcoming-follow-up-${f.id}'))).dy,
      lessThan(
        tester.getTopLeft(find.byKey(Key('upcoming-${birthday.id}'))).dy,
      ),
    );
    expect(find.text('Old'), findsNothing);
  });

  group('BR-FU-06 reschedule', () {
    testWidgets('AC11 profile menu → This weekend moves it, keeps topics, '
        'time and Remind me; Undo puts it back', (tester) async {
      final ann = people.seed('Ann');
      final f = await followUps.create(
        ann.id,
        FollowUpDraft(
          dueDate: day(7),
          topics: 'the exam',
          notify: false,
          dueTime: const DayTime(19, 30),
        ),
      );
      await pump(tester);
      await tapKey(tester, 'person-${ann.id}');
      expect(find.text('Waiting · 3 days · 7:30 PM'), findsOneWidget);

      await tapKey(tester, 'follow-up-menu-${f.id}');
      await tapKey(tester, 'follow-up-reschedule-${f.id}');
      expect(find.byKey(const Key('sheet-reschedule')), findsOneWidget);
      // Wed 10 March: Tomorrow (Thu 11), This weekend (Sat 13), Next week
      // (Mon 15).
      expect(find.text('Sat, Mar 13'), findsOneWidget);
      await tapKey(tester, 'reschedule-weekend');

      final moved = followUps.byId(f.id);
      expect(moved.dueDate, day(13));
      expect(moved.topics, 'the exam');
      expect(moved.notify, isFalse);
      expect(moved.dueTime, const DayTime(19, 30));
      expect(find.textContaining('Moved to Sat, Mar 13'), findsOneWidget);
      expect(find.text('Waiting · 3 days · 7:30 PM'), findsNothing);
      expect(find.text('Sat, Mar 13 · 7:30 PM'), findsOneWidget);

      await tapKey(tester, 'btn-undo');
      expect(followUps.byId(f.id).dueDate, day(7));
    });

    testWidgets('AC12 Pick a day → a day, then Skip keeps no time', (
      tester,
    ) async {
      final ann = people.seed('Ann');
      final f = await seed(ann.id, day(7));
      await pump(tester);
      await tapKey(tester, 'person-${ann.id}');
      await tapKey(tester, 'follow-up-menu-${f.id}');
      await tapKey(tester, 'follow-up-reschedule-${f.id}');
      await tapKey(tester, 'reschedule-pick');
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Add a time? (optional)'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(followUps.byId(f.id).dueDate, day(20));
      expect(followUps.byId(f.id).dueTime, isNull);
    });

    testWidgets('AC12 Pick a day → a day and a time saves both', (
      tester,
    ) async {
      final ann = people.seed('Ann');
      final f = await seed(ann.id, day(7));
      await pump(tester);
      await tapKey(tester, 'person-${ann.id}');
      await tapKey(tester, 'follow-up-menu-${f.id}');
      await tapKey(tester, 'follow-up-reschedule-${f.id}');
      await tapKey(tester, 'reschedule-pick');
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK')); // the time picker's 7:00 PM
      await tester.pumpAndSettle();
      expect(followUps.byId(f.id).dueDate, day(20));
      expect(followUps.byId(f.id).dueTime, const DayTime(19, 0));
    });

    testWidgets('AC13 from a Reach out card and an Upcoming row', (
      tester,
    ) async {
      final ann = people.seed('Ann');
      final f = await seed(ann.id, day(7));
      await pumpCirclesApp(
        tester,
        people: people,
        followUps: followUps,
        interactions: interactions,
        dates: dates,
        now: now,
        initialLocation: RoutePaths.reachOut,
      );
      await tapKey(tester, 'reach-out-menu-${ann.id}');
      await tapKey(tester, 'btn-reach-out-reschedule-${ann.id}');
      await tapKey(tester, 'reschedule-tomorrow');
      expect(followUps.byId(f.id).dueDate, day(11));

      await tapKey(tester, 'tab-upcoming');
      await tapKey(tester, 'btn-upcoming-view');
      await tapKey(tester, 'upcoming-menu-${ann.id}-2027-03-11');
      await tapKey(tester, 'upcoming-reschedule-${f.id}');
      await tapKey(tester, 'reschedule-next-week');
      expect(followUps.byId(f.id).dueDate, day(15));
    });
  });

  for (final dark in [false, true]) {
    testWidgets('AC10 profile block, sheet and Upcoming meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = people.seed('Ελένη');
      await seed(ann.id, day(7), topics: 'Ρώτα για τις εξετάσεις');
      final f = await seed(ann.id, day(15));
      await pump(tester);
      await tapKey(tester, 'tab-upcoming');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'tab-people');
      await tapKey(tester, 'person-${ann.id}');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-add-follow-up');
      await expectMeetsA11yGuidelines(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapKey(tester, 'tab-upcoming');
      await tapKey(tester, 'btn-upcoming-view');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'upcoming-menu-${ann.id}-2027-03-15');
      await tapKey(tester, 'upcoming-reschedule-${f.id}');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC10 200% text: block, sheet and Upcoming do not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed('Αλεξάνδρα');
    final f = await seed(ann.id, day(7), topics: 'Μεγάλο θέμα συζήτησης ' * 6);
    await pump(tester);
    await tapKey(tester, 'tab-upcoming');
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'tab-people');
    await tapKey(tester, 'person-${ann.id}');
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-add-follow-up');
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapKey(tester, 'follow-up-menu-${f.id}');
    await tapKey(tester, 'follow-up-reschedule-${f.id}');
    expect(tester.takeException(), isNull);
  });
}
