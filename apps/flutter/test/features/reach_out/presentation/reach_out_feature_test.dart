import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_goals_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_notification_service.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-009 acceptance tests; "now" is pinned (10 March 2027, 12:00 local).
void main() {
  late FakePeopleRepository people;
  late FakeInteractionsRepository interactions;
  late FakeDatesRepository dates;
  late FakeGoalsRepository goals;
  late FakeSettingsRepository settings;
  late FakeNotificationService notifications;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() {
    // Added long ago: nobody is due just for being new.
    people = FakePeopleRepository()..now = DateTime.utc(2027, 3, 9);
    interactions = FakeInteractionsRepository();
    dates = FakeDatesRepository(people);
    goals = FakeGoalsRepository();
    settings = FakeSettingsRepository();
    notifications = FakeNotificationService(permitted: true);
  });

  Future<void> pump(WidgetTester tester, {String? at}) async {
    await pumpCirclesApp(
      tester,
      people: people,
      interactions: interactions,
      dates: dates,
      goals: goals,
      settings: settings,
      notifications: notifications,
      now: now,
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

  Future<void> contacted(String personId, int daysAgo) => interactions.create(
    personId,
    InteractionDraft(
      medium: Medium.call,
      occurredAt: now.subtract(Duration(days: daysAgo)).toUtc(),
    ),
  );

  testWidgets('AC2 sections in order; Overdue by how late relative to the '
      'goal', (tester) async {
    final ann = people.seed('Ann'); // Friends; birthday today
    await contacted(ann.id, 1);
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 10)),
    );
    final bo = people.seed('Bo', circleId: 'business');
    await contacted(bo.id, 100); // 9 days over 1/quarter
    final cy = people.seed('Cy', circleId: 'close_friends');
    await contacted(cy.id, 10); // 3 days over 1/week
    final di = people.seed('Di', circleId: 'close_friends');
    await contacted(di.id, 7); // due today
    final ed = people.seed('Ed', circleId: 'close_friends');
    await contacted(ed.id, 6); // due tomorrow
    final fy = people.seed('Fy', circleId: 'close_friends');
    await contacted(fy.id, 2); // on track
    // A tall screen so every card is laid out at once.
    tester.view.physicalSize = const Size(1080, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pump(tester);

    expect(find.byKey(const Key('screen-reach-out')), findsOneWidget);
    final order = [
      'section-today',
      'reach-out-${ann.id}',
      'section-overdue',
      'reach-out-${cy.id}',
      'reach-out-${bo.id}',
      'section-dueToday',
      'reach-out-${di.id}',
      'section-comingUp',
      'reach-out-${ed.id}',
    ];
    double y(String k) => tester.getTopLeft(find.byKey(Key(k))).dy;
    final ys = [for (final k in order) y(k)];
    expect(ys, orderedEquals([...ys]..sort()));
    expect(find.byKey(Key('reach-out-${fy.id}')), findsNothing);
  });

  testWidgets('AC3 a birthday today + overdue: one card under Today with both '
      'reasons', (tester) async {
    final cy = people.seed('Cy', circleId: 'close_friends');
    await contacted(cy.id, 10);
    await dates.create(
      cy.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 10)),
    );
    await pump(tester);
    expect(find.byKey(Key('reach-out-${cy.id}')), findsOneWidget);
    expect(find.byKey(const Key('section-overdue')), findsNothing);
    final card = find.byKey(Key('reach-out-${cy.id}'));
    expect(
      find.descendant(of: card, matching: find.text('Birthday today')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('for 3 days')),
      findsOneWidget,
    );
    // The badge says Waiting; the text doesn't repeat it (polish).
    expect(
      find.descendant(of: card, matching: find.textContaining('Waiting')),
      findsOneWidget,
    );
  });

  testWidgets('AC4 logging from a card removes the person', (tester) async {
    final cy = people.seed('Cy', circleId: 'close_friends');
    await contacted(cy.id, 10);
    await pump(tester);
    await tapKey(tester, 'btn-reach-out-log-${cy.id}');
    await tapKey(tester, 'medium-call');
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);
    expect(find.byKey(Key('reach-out-${cy.id}')), findsNothing);
    expect(find.byKey(const Key('empty-reach-out')), findsOneWidget);
  });

  testWidgets('a person opened from Reach out: Back returns to Reach out', (
    tester,
  ) async {
    final cy = people.seed('Cy', circleId: 'close_friends');
    await contacted(cy.id, 10);
    await pump(tester);
    await tapKey(tester, 'reach-out-${cy.id}-avatar');
    expect(find.byKey(Key('screen-person-${cy.id}')), findsOneWidget);
    await pageBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(Key('reach-out-${cy.id}')), findsOneWidget);
  });

  testWidgets('the Log button keeps its test id and says who it is for '
      '(emulator finding)', (tester) async {
    final cy = people.seed('Cy', circleId: 'close_friends');
    await contacted(cy.id, 10);
    await pump(tester);
    final id = find.bySemanticsIdentifier('btn-reach-out-log-${cy.id}');
    expect(id, findsOneWidget);
    expect(find.bySemanticsLabel('Log an interaction with Cy'), findsOneWidget);
  });

  testWidgets('AC5 archived people never appear', (tester) async {
    final cy = people.seed('Cy', circleId: 'close_friends', archived: true);
    await contacted(cy.id, 30);
    await pump(tester);
    expect(find.byKey(Key('reach-out-${cy.id}')), findsNothing);
  });

  testWidgets('AC6 empty: "All caught up"; without goals, a link to Contact '
      'goals', (tester) async {
    await pump(tester);
    expect(find.text('All caught up'), findsOneWidget);
    expect(find.byKey(const Key('btn-set-goals')), findsNothing);
  });

  testWidgets('AC6 no goals at all → Set contact goals', (tester) async {
    goals = FakeGoalsRepository(seedDefaults: false);
    await pump(tester);
    await tapKey(tester, 'btn-set-goals');
    expect(find.byKey(const Key('screen-contact-goals')), findsOneWidget);
  });

  testWidgets('AC7 the daily summary: count per day, no names, own switch', (
    tester,
  ) async {
    final cy = people.seed('Cy', circleId: 'close_friends');
    await contacted(cy.id, 10); // overdue every day of the week
    final di = people.seed('Di', circleId: 'close_friends');
    await contacted(di.id, 4); // due on the 13th
    await pump(tester);

    final summaries = [
      for (final n in notifications.scheduled)
        if (n.payload == 'reach-out') (n.when, n.title),
    ];
    // Today 09:00 is past; the next 6 days at 09:00.
    expect(summaries, [
      (DateTime(2027, 3, 11, 9), '1 person to reach out to'),
      (DateTime(2027, 3, 12, 9), '1 person to reach out to'),
      (DateTime(2027, 3, 13, 9), '2 people to reach out to'),
      (DateTime(2027, 3, 14, 9), '2 people to reach out to'),
      (DateTime(2027, 3, 15, 9), '2 people to reach out to'),
      (DateTime(2027, 3, 16, 9), '2 people to reach out to'),
    ]);

    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-reminders');
    await tapKey(tester, 'switch-reach-out-summary');
    expect(settings.settings.reachOutSummary, isFalse);
    expect(
      notifications.scheduled.where((n) => n.payload == 'reach-out'),
      isEmpty,
    );
  });

  testWidgets('AC8 tapping the summary opens Reach out', (tester) async {
    await pump(tester, at: RoutePaths.people);
    expect(find.byKey(const Key('screen-people')), findsOneWidget);
    notifications.tap('reach-out');
    await settleAsync(tester);
    expect(find.byKey(const Key('screen-reach-out')), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC9 Reach out meets a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final cy = people.seed('Cy', circleId: 'close_friends');
      await contacted(cy.id, 10);
      await goals.setCircleGoal(
        'close_friends',
        const CommunicationGoal(
          count: 1,
          period: CadencePeriod.week,
          preferredMedia: [Medium.call, Medium.message],
        ),
      );
      await pump(tester);
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC9 200% text: cards do not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final cy = people.seed('Αλεξάνδρα', circleId: 'close_friends');
    await contacted(cy.id, 10);
    await dates.create(
      cy.id,
      const DateDraft(kind: DateKind.nameDay, date: StoredDate(3, 10)),
    );
    await pump(tester);
    expect(tester.takeException(), isNull);
  });
}
