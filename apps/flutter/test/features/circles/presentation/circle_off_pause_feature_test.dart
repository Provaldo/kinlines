import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_circles_repository.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_goals_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_notification_service.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-020 acceptance tests; "now" is Wednesday 10 March 2027, 12:00.
void main() {
  late FakePeopleRepository people;
  late FakeCirclesRepository circles;
  late FakeInteractionsRepository interactions;
  late FakeDatesRepository dates;
  late FakeGoalsRepository goals;
  late FakeSettingsRepository settings;
  late FakeNotificationService notifications;
  final now = DateTime(2027, 3, 10, 12);
  const circlesPage = '${RoutePaths.settings}/${RoutePaths.circles}';

  setUp(() {
    // Added long ago: nobody is due just for being new.
    people = FakePeopleRepository()..now = DateTime.utc(2027, 3, 9);
    circles = FakeCirclesRepository();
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
      circles: circles,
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

  Future<void> birthday(String personId, int day) => dates.create(
    personId,
    DateDraft(kind: DateKind.birthday, date: StoredDate(3, day)),
  );

  bool remindsAbout(String personId) =>
      notifications.scheduled.any((n) => n.payload == personId);

  Future<void> menu(WidgetTester tester, String circleId, String item) async {
    await tapKey(tester, 'circle-menu-$circleId');
    await tapKey(tester, '$item-$circleId');
  }

  testWidgets('AC1 AC2 turning Friends off hides it, its people show "No '
      'circle", its goal stops, reminders keep working; on brings it all '
      'back', (tester) async {
    final ann = people.seed('Ann'); // Friends
    await contacted(ann.id, 100); // overdue on Friends' goal
    await birthday(ann.id, 12);
    await pump(tester);
    expect(find.byKey(Key('reach-out-${ann.id}')), findsOneWidget);
    expect(remindsAbout(ann.id), isTrue);

    await pump(tester, at: circlesPage);
    await menu(tester, 'friends', 'circle-off');
    expect(find.text('Turn off Friends?'), findsOneWidget);
    await tapKey(tester, 'btn-circle-off-confirm');
    expect(find.byKey(const Key('section-circles-off')), findsOneWidget);
    expect(find.text('Friends turned off'), findsOneWidget);

    await tapKey(tester, 'tab-people');
    expect(find.byKey(const Key('circle-filter-friends')), findsNothing);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.byKey(const Key('person-no-circle')), findsOneWidget);
    await pageBack(tester);
    await tester.pumpAndSettle();

    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(Key('reach-out-${ann.id}')), findsNothing);
    expect(remindsAbout(ann.id), isTrue, reason: 'reminders keep working');

    await tapKey(tester, 'tab-settings');
    await pump(tester, at: circlesPage);
    await menu(tester, 'friends', 'circle-on');
    expect(find.byKey(const Key('section-circles-off')), findsNothing);
    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(Key('reach-out-${ann.id}')), findsOneWidget);
  });

  testWidgets('BR-CIRCLE-08 the circle selected on People is turned off: '
      'People goes back to All, no crash', (tester) async {
    people.seed('Ann'); // Friends; Professional has nobody
    await pump(tester, at: RoutePaths.people);
    await tapKey(tester, 'circle-filter-business');
    expect(find.byKey(const Key('empty-circle')), findsOneWidget);

    await circles.setOff('business', off: true);
    await settleAsync(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('circle-filter-business')), findsNothing);
    expect(find.text('Ann'), findsOneWidget);
  });

  testWidgets('AC3 the last circle that is on cannot be turned off', (
    tester,
  ) async {
    for (final c in circles.active.skip(1)) {
      await circles.setOff(c.id, off: true);
    }
    final last = circles.active.first.id;
    await pump(tester, at: circlesPage);
    await tapKey(tester, 'circle-menu-$last');
    expect(find.text('At least one circle stays on'), findsOneWidget);
    await tester.tap(find.byKey(Key('circle-off-$last')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn-circle-off-confirm')), findsNothing);
    expect(circles.active.first.isOff, isFalse);
  });

  testWidgets('AC4 AC5 pausing Friends: no goal status and no reminders for '
      'its people; a birthday today still shows; resume brings it back', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await contacted(ann.id, 1);
    await birthday(ann.id, 10); // today
    final bo = people.seed('Bo');
    await contacted(bo.id, 100); // overdue
    final cy = people.seed('Cy');
    await contacted(cy.id, 1);
    await birthday(cy.id, 12);
    await pump(tester);
    expect(find.byKey(Key('reach-out-${bo.id}')), findsOneWidget);
    expect(remindsAbout(cy.id), isTrue);

    await pump(tester, at: circlesPage);
    await menu(tester, 'friends', 'circle-pause');
    expect(find.byKey(const Key('circle-paused-friends')), findsOneWidget);
    expect(find.textContaining('Friends paused'), findsOneWidget);

    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(Key('reach-out-${ann.id}')), findsOneWidget);
    expect(find.byKey(Key('reach-out-${bo.id}')), findsNothing);
    expect(remindsAbout(cy.id), isFalse);
    expect(remindsAbout(ann.id), isFalse);

    await tapKey(tester, 'tab-people');
    // BR-PERSON-08: with its count, e.g. "Friends (2) · paused".
    expect(
      find.textContaining(RegExp(r'^Friends \(\d+\) · paused$')),
      findsOneWidget,
    );
    await tapKey(tester, 'person-${bo.id}');
    expect(find.text('Paused: the Friends circle is paused'), findsOneWidget);
    await pageBack(tester);
    await tester.pumpAndSettle();

    await tapKey(tester, 'tab-settings');
    await pump(tester, at: circlesPage);
    await menu(tester, 'friends', 'circle-resume');
    await tapKey(tester, 'tab-reach-out');
    expect(find.byKey(Key('reach-out-${bo.id}')), findsOneWidget);
    expect(remindsAbout(cy.id), isTrue);
  });

  for (final dark in [false, true]) {
    testWidgets('AC7 Settings → Circles with a paused and an off circle meets '
        'a11y guidelines (${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await circles.setPaused('friends', paused: true);
      await circles.setOff('business', off: true);
      await pump(tester, at: circlesPage);
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC7 200% text in Greek: no overflow', (tester) async {
    settings.language = 'el';
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await circles.setPaused('friends', paused: true);
    await circles.setOff('business', off: true);
    final ann = people.seed('Αλεξάνδρα', circleId: 'business');
    await pump(tester, at: circlesPage);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'circle-menu-friends');
    expect(tester.takeException(), isNull);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await pump(tester, at: '${RoutePaths.people}/${ann.id}');
    expect(tester.takeException(), isNull);
  });
}
