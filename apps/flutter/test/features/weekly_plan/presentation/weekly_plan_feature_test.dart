import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/weekly_plan/domain/weekly_plan.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_follow_ups_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_notification_service.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-016 acceptance tests. "Now" is Sunday 7 March 2027, 18:00 local: the
/// plan is for the week of Monday 8 March.
void main() {
  late FakePeopleRepository people;
  late FakeInteractionsRepository interactions;
  late FakeDatesRepository dates;
  late FakeFollowUpsRepository followUps;
  late FakeSettingsRepository settings;
  late FakeNotificationService notifications;
  final now = DateTime(2027, 3, 7, 18);
  DateTime day(int d) => DateTime.utc(2027, 3, d);

  setUp(() {
    people = FakePeopleRepository()..now = DateTime.utc(2027, 3, 6);
    interactions = FakeInteractionsRepository();
    dates = FakeDatesRepository(people);
    followUps = FakeFollowUpsRepository(people);
    // The app default (the fake turns it off for other features' tests).
    settings = FakeSettingsRepository()
      ..weeklyPlan = const WeeklyPlanSettings();
    notifications = FakeNotificationService(permitted: true);
  });

  /// A favorite with no goal (Acquaintances), added in January and never
  /// contacted: a quiet favorite (BR-PLAN-02).
  Person quietFavorite(String name) {
    final added = people.now;
    people.now = DateTime.utc(2027);
    final p = people.seed(name, circleId: 'acquaintances', favorite: true);
    people.now = added;
    return p;
  }

  Future<void> pump(WidgetTester tester, {String? at, DateTime? nowAt}) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      people: people,
      interactions: interactions,
      dates: dates,
      followUps: followUps,
      settings: settings,
      notifications: notifications,
      now: nowAt ?? now,
      initialLocation: at ?? RoutePaths.reachOut,
    );
    await settleAsync(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  Future<void> openPlan(WidgetTester tester) async {
    await tapKey(tester, 'btn-plan-nudge-open');
    expect(find.byKey(const Key('screen-weekly-plan')), findsOneWidget);
  }

  Future<FollowUp> planned(
    String personId,
    DateTime due, {
    DayTime? time,
    String? topics,
  }) => followUps.create(
    personId,
    FollowUpDraft(
      dueDate: due,
      dueTime: time,
      topics: topics,
      origin: FollowUpOrigin.weeklyPlan,
    ),
  );

  group('AC3 BR-PLAN-05 / BR-UP-04 the planning-day nudge', () {
    testWidgets('F-021: other days, Reach out has no plan link, nudge or '
        'This week; Upcoming has "Plan your week"', (tester) async {
      people.seed('Maria');
      await pump(tester, nowAt: DateTime(2027, 3, 10, 12)); // a Wednesday
      expect(find.byKey(const Key('reach-out-plan-nudge')), findsNothing);
      expect(find.byKey(const Key('btn-reach-out-plan')), findsNothing);
      expect(find.byKey(const Key('section-thisWeek')), findsNothing);
      await tapKey(tester, 'tab-upcoming');
      await tapKey(tester, 'btn-upcoming-plan');
      expect(find.byKey(const Key('screen-weekly-plan')), findsOneWidget);
    });

    testWidgets('shows on a fresh install and opens the planning flow', (
      tester,
    ) async {
      await pump(tester);
      expect(find.byKey(const Key('reach-out-plan-nudge')), findsOneWidget);
      await openPlan(tester);
    });

    testWidgets('✕ hides it until the next plan week', (tester) async {
      await pump(tester);
      await tapKey(tester, 'btn-plan-nudge-dismiss');
      expect(find.byKey(const Key('reach-out-plan-nudge')), findsNothing);
      expect(settings.weeklyPlan.cardDismissedWeek, day(8));
    });

    testWidgets('hidden once this week is planned, and when planning is off', (
      tester,
    ) async {
      settings.weeklyPlan = WeeklyPlanSettings(lastSavedWeek: day(8));
      await pump(tester);
      expect(find.byKey(const Key('reach-out-plan-nudge')), findsNothing);
      await settings.saveWeeklyPlanSettings(
        const WeeklyPlanSettings(enabled: false),
      );
      await settleAsync(tester);
      expect(find.byKey(const Key('reach-out-plan-nudge')), findsNothing);
    });
  });

  testWidgets('AC5 AC12 plan Maria for Tuesday 19:00 with a note → a timed '
      'follow-up, shown on Upcoming as Planned (F-021)', (tester) async {
    final maria = quietFavorite('Maria');
    await pump(tester);
    await openPlan(tester);

    // A quiet favorite (added before the plan window) is suggested.
    await tapKey(tester, 'plan-suggestion-${maria.id}');
    expect(find.byKey(Key('plan-choice-${maria.id}')), findsOneWidget);
    // Default day: the first day after today (Monday).
    await tapKey(tester, 'plan-day-${maria.id}-${DateTime.tuesday}');
    await tapKey(tester, 'plan-time-${maria.id}');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(Key('field-plan-note-${maria.id}')),
      'ask about the move',
    );
    await tapKey(tester, 'btn-save-weekly-plan');

    final f = followUps.all.single;
    expect(f.personId, maria.id);
    expect(f.origin, FollowUpOrigin.weeklyPlan);
    expect(f.dueDate, day(9));
    expect(f.dueTime, const DayTime(19, 0));
    expect(f.topics, 'ask about the move');
    expect(settings.weeklyPlan.lastSavedWeek, day(8));

    // Back on Upcoming (planning lives there); Maria is planned for Tuesday.
    expect(find.text('Your week is planned'), findsOneWidget);
    expect(find.byKey(const Key('screen-upcoming')), findsOneWidget);
    await tapKey(tester, 'btn-upcoming-view');
    expect(find.byKey(Key('upcoming-follow-up-${f.id}')), findsOneWidget);
    expect(find.textContaining('Planned'), findsOneWidget);
    expect(find.textContaining('ask about the move'), findsOneWidget);
    // Not on Reach out until her day; the nudge is gone.
    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(const Key('reach-out-plan-nudge')), findsNothing);
    expect(find.byKey(Key('reach-out-${maria.id}')), findsNothing);
  });

  testWidgets('AC4 suggestions with their reason: a birthday this week, a '
      'quiet favorite; others not', (tester) async {
    final ann = people.seed('Ann');
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 11)),
    );
    final ed = people.seed('Ed', circleId: 'acquaintances', favorite: true);
    await interactions.create(
      ed.id,
      InteractionDraft(
        medium: Medium.call,
        occurredAt: DateTime.utc(2027, 1, 20),
      ),
    );
    final cy = people.seed('Cy');
    await pump(tester, at: '${RoutePaths.upcoming}/${RoutePaths.weeklyPlan}');

    expect(find.byKey(Key('plan-suggestion-${ann.id}')), findsOneWidget);
    expect(find.textContaining('Birthday'), findsOneWidget);
    expect(find.byKey(Key('plan-suggestion-${ed.id}')), findsOneWidget);
    expect(find.text('Last talked 6 weeks ago'), findsOneWidget);
    expect(find.byKey(Key('plan-suggestion-${cy.id}')), findsNothing);
    // The search adds anyone.
    await tester.enterText(find.byKey(const Key('field-plan-search')), 'Cy');
    await tester.pumpAndSettle();
    await tapKey(tester, 'plan-search-${cy.id}');
    expect(find.byKey(Key('plan-choice-${cy.id}')), findsOneWidget);
  });

  testWidgets('AC7 still open: Move updates the old item, Let it go '
      'dismisses; last week is collapsed, names only', (tester) async {
    final ann = people.seed('Ann');
    final bo = people.seed('Bo');
    final oldAnn = await planned(ann.id, day(3), topics: 'the exam');
    final oldBo = await planned(bo.id, day(4));
    await interactions.create(
      bo.id,
      InteractionDraft(
        medium: Medium.call,
        occurredAt: DateTime.utc(2027, 3, 2),
      ),
    );
    await pump(tester);
    await openPlan(tester);

    expect(find.byKey(Key('plan-carry-${oldAnn.id}')), findsOneWidget);
    // Collapsed by default.
    expect(find.byKey(Key('plan-connected-${bo.id}')), findsNothing);
    await tapKey(tester, 'plan-connected');
    expect(find.byKey(Key('plan-connected-${bo.id}')), findsOneWidget);

    await tapKey(tester, 'btn-plan-move-${oldAnn.id}');
    expect(find.byKey(Key('plan-carry-${oldAnn.id}')), findsNothing);
    expect(find.byKey(Key('plan-choice-${ann.id}')), findsOneWidget);
    await tapKey(tester, 'btn-plan-let-go-${oldBo.id}');
    expect(find.text('Let go'), findsOneWidget);
    await tapKey(tester, 'btn-save-weekly-plan');

    final moved = followUps.byId(oldAnn.id);
    expect(moved.status, FollowUpStatus.open);
    expect(moved.dueDate, day(8));
    expect(moved.topics, 'the exam');
    expect(followUps.byId(oldBo.id).status, FollowUpStatus.dismissed);
    expect(followUps.all, hasLength(2)); // nothing re-created
  });

  testWidgets('AC8 opening again shows the plan; removing someone dismisses '
      'their item, no duplicates', (tester) async {
    final ann = people.seed('Ann');
    final bo = people.seed('Bo');
    final a = await planned(ann.id, day(9));
    final b = await planned(bo.id, day(10));
    settings.weeklyPlan = WeeklyPlanSettings(lastSavedWeek: day(8));
    await pump(tester, at: '${RoutePaths.upcoming}/${RoutePaths.weeklyPlan}');

    expect(find.byKey(Key('plan-choice-${ann.id}')), findsOneWidget);
    expect(find.byKey(Key('plan-choice-${bo.id}')), findsOneWidget);
    await tapKey(tester, 'btn-plan-remove-${bo.id}');
    await tapKey(tester, 'plan-day-${ann.id}-${DateTime.friday}');
    await tapKey(tester, 'btn-save-weekly-plan');

    expect(followUps.all, hasLength(2));
    expect(followUps.byId(a.id).dueDate, day(12));
    expect(followUps.byId(b.id).status, FollowUpStatus.dismissed);
  });

  testWidgets('AC1 AC2 the Sunday 19:00 notification has no names and opens '
      'the planning flow', (tester) async {
    people.seed('Maria');
    await pump(tester);
    final weekly = notifications.scheduled
        .where((n) => n.payload == 'weekly-plan')
        .toList();
    expect(weekly.first.when, DateTime(2027, 3, 7, 19));
    expect(
      weekly.first.title,
      'Plan your week: who would you like to connect with?',
    );
    notifications.tap('weekly-plan');
    await settleAsync(tester);
    expect(find.byKey(const Key('screen-weekly-plan')), findsOneWidget);
  });

  testWidgets('AC1 Settings: turning weekly planning off cancels its '
      'notifications; the day can change', (tester) async {
    await pump(
      tester,
      at: '${RoutePaths.settings}/${RoutePaths.reminderSettings}',
    );
    await tapKey(tester, 'weekly-plan-day');
    await tapKey(tester, 'weekly-plan-day-6');
    expect(settings.weeklyPlan.weekday, DateTime.saturday);
    expect(notifications.scheduled.first.when, DateTime(2027, 3, 13, 19));
    await tapKey(tester, 'switch-weekly-plan');
    expect(settings.weeklyPlan.enabled, isFalse);
    expect(
      notifications.scheduled.where((n) => n.payload == 'weekly-plan'),
      isEmpty,
    );
  });

  testWidgets('AC6 AC9 timed reminder; the follow-up sheet removes the time', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await planned(ann.id, day(9), time: const DayTime(19, 30));
    settings.weeklyPlan = WeeklyPlanSettings(lastSavedWeek: day(8));
    await pump(tester);
    expect(
      notifications.scheduled.any(
        (n) => n.payload == ann.id && n.when == DateTime(2027, 3, 9, 19, 30),
      ),
      isTrue,
    );
    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'btn-upcoming-view');
    await tapKey(tester, 'upcoming-menu-${ann.id}-2027-03-09');
    await tapKey(tester, 'upcoming-edit-${followUps.all.single.id}');
    await tapKey(tester, 'follow-up-time-clear');
    await tapKey(tester, 'btn-save-follow-up');
    expect(followUps.all.single.dueTime, isNull);
    expect(followUps.all.single.origin, FollowUpOrigin.weeklyPlan);
    expect(
      notifications.scheduled.any(
        (n) => n.payload == ann.id && n.when == DateTime(2027, 3, 9, 9),
      ),
      isTrue,
    );
  });

  testWidgets('AC11 planning screen and card meet the a11y guidelines', (
    tester,
  ) async {
    final maria = quietFavorite('Maria');
    await pump(tester);
    await expectMeetsA11yGuidelines(tester);
    await openPlan(tester);
    await tapKey(tester, 'plan-suggestion-${maria.id}');
    await expectMeetsA11yGuidelines(tester);
  });

  testWidgets('AC11 200% text in Greek: no overflow', (tester) async {
    final maria = quietFavorite('Μαρία');
    settings.language = 'el';
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester);
    await openPlan(tester);
    await tapKey(tester, 'plan-suggestion-${maria.id}');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ISSUE-016: day chips show "Tue 9" but read "Tuesday, March 9"', (
    tester,
  ) async {
    final maria = quietFavorite('Maria');
    await pump(tester);
    await openPlan(tester);
    await tapKey(tester, 'plan-suggestion-${maria.id}');
    expect(find.text('Tue 9'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Tuesday, March 9')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Tue 9')), findsNothing);
  });
}
