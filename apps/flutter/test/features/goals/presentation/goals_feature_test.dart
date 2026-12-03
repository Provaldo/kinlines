import 'package:circles/features/goals/domain/goal.dart';
import 'package:circles/features/interactions/domain/interaction.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_goals_repository.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-008 acceptance tests; "now" is pinned (10 March 2027, 12:00 local).
void main() {
  late FakePeopleRepository people;
  late FakeInteractionsRepository interactions;
  late FakeGoalsRepository goals;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() {
    people = FakePeopleRepository()..now = DateTime.utc(2027);
    interactions = FakeInteractionsRepository();
    goals = FakeGoalsRepository();
  });

  Future<void> pump(WidgetTester tester) async {
    await pumpCirclesApp(
      tester,
      people: people,
      interactions: interactions,
      goals: goals,
      now: now,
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

  Finder goalLine(String text) => find.descendant(
    of: find.byKey(const Key('person-goal')),
    matching: find.textContaining(text),
  );

  testWidgets('AC1 Settings → Contact goals lists every circle with its goal', (
    tester,
  ) async {
    await pump(tester);
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-goals');
    expect(find.byKey(const Key('screen-contact-goals')), findsOneWidget);
    expect(find.textContaining('Each circle has its own goal'), findsOneWidget);
    expect(find.text('1 per week'), findsWidgets);
    expect(find.text('2 per month'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('goal-circle-acquaintances')),
      200,
    );
    expect(find.text('1 per quarter'), findsOneWidget); // Business
    expect(find.text('Off'), findsOneWidget); // Acquaintances
  });

  testWidgets("AC2 editing a circle goal changes its people's status", (
    tester,
  ) async {
    final ann = people.seed('Ann'); // Friends, 2 per month
    await contacted(ann.id, 10);
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    expect(goalLine('Due in 5 days'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-goals');
    await tapKey(tester, 'goal-circle-friends');
    await tapKey(tester, 'goal-period-week'); // 2 per week → every 4 days
    await tapKey(tester, 'goal-medium-call');
    expect(find.textContaining('About every 4 days'), findsOneWidget);
    await tapKey(tester, 'btn-save-goal');
    expect(
      goals.circles['friends'],
      const CommunicationGoal(
        count: 2,
        period: CadencePeriod.week,
        preferredMedia: [Medium.call],
      ),
    );

    await tapKey(tester, 'tab-people');
    expect(
      find.descendant(
        of: find.byKey(Key('person-${ann.id}')),
        matching: find.byKey(const Key('status-overdue')),
      ),
      findsOneWidget,
    );

    // Off: no status at all.
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'goal-switch-friends');
    expect(goals.circles['friends']!.enabled, isFalse);
    await tapKey(tester, 'tab-people');
    expect(find.byKey(const Key('status-overdue')), findsNothing);
  });

  testWidgets('AC3 AC5 status from the last contact (1/week)', (tester) async {
    final ben = people.seed('Ben', circleId: 'close_friends');
    await contacted(ben.id, 10);
    await pump(tester);
    await tapKey(tester, 'person-${ben.id}');
    expect(goalLine('Follows Close Friends · 1 per week'), findsOneWidget);
    expect(goalLine('Waiting · 3 days'), findsOneWidget);

    await contacted(ben.id, 0); // any medium counts (BR-GOAL-05)
    await settleAsync(tester);
    expect(goalLine('Due in 7 days'), findsOneWidget);
  });

  testWidgets('AC4 never contacted: due one interval after being added', (
    tester,
  ) async {
    people.now = DateTime.utc(2027, 3, 7);
    final cy = people.seed('Cy', circleId: 'family');
    await pump(tester);
    await tapKey(tester, 'person-${cy.id}');
    expect(goalLine('Due in 4 days'), findsOneWidget);
  });

  testWidgets('AC6 custom override, No goal, back to the circle', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await contacted(ann.id, 10);
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    await tapKey(tester, 'person-goal');
    await tapKey(tester, 'goal-choice-custom');
    await tapKey(tester, 'goal-period-week');
    await tapKey(tester, 'btn-goal-fewer'); // 2 → 1 per week
    await tapKey(tester, 'btn-save-person-goal');
    expect(
      goals.people[ann.id],
      const CommunicationGoal(count: 1, period: CadencePeriod.week),
    );
    expect(goalLine('Custom · 1 per week'), findsOneWidget);
    expect(goalLine('Waiting · 3 days'), findsOneWidget);

    await tapKey(tester, 'person-goal');
    await tapKey(tester, 'goal-choice-none');
    await tapKey(tester, 'btn-save-person-goal');
    expect(goals.people[ann.id]!.enabled, isFalse);
    expect(goalLine('No contact goal'), findsOneWidget);
    expect(find.byKey(const Key('status-overdue')), findsNothing);

    await tapKey(tester, 'person-goal');
    await tapKey(tester, 'goal-choice-circle');
    await tapKey(tester, 'btn-save-person-goal');
    expect(goals.people.containsKey(ann.id), isFalse);
    expect(goalLine('Follows Friends · 2 per month'), findsOneWidget);
  });

  testWidgets('AC7 moving a person to another circle uses its goal', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await contacted(ann.id, 10);
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    expect(goalLine('Due in 5 days'), findsOneWidget);

    final p = people.all.single;
    await people.update(
      p.id,
      PersonDraft.fromPerson(p).copyWith(circleId: 'close_friends'),
    );
    await settleAsync(tester);
    expect(goalLine('Waiting · 3 days'), findsOneWidget);
  });

  testWidgets('AC8 list badges: Overdue / Due today; archived people none', (
    tester,
  ) async {
    final ann = people.seed('Ann', circleId: 'close_friends');
    final bo = people.seed('Bo', circleId: 'close_friends');
    final cy = people.seed('Cy', circleId: 'close_friends', archived: true);
    await contacted(ann.id, 10);
    await contacted(bo.id, 7);
    await contacted(cy.id, 30);
    await pump(tester);

    Finder badge(String personId, String kind) => find.descendant(
      of: find.byKey(Key('person-$personId')),
      matching: find.byKey(Key('status-$kind')),
    );
    expect(badge(ann.id, 'overdue'), findsOneWidget);
    expect(badge(bo.id, 'due'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);

    await tapKey(tester, 'filter-archived');
    expect(find.byKey(Key('person-${cy.id}')), findsOneWidget);
    expect(badge(cy.id, 'overdue'), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('AC10 Contact goals, editor and person row meet a11y '
        'guidelines (${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = people.seed('Ann', circleId: 'close_friends');
      await contacted(ann.id, 10);
      await pump(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'person-${ann.id}');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'person-goal');
      await tapKey(tester, 'goal-choice-custom');
      await expectMeetsA11yGuidelines(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      // Changed: closing asks first.
      await tapKey(tester, 'btn-discard');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapKey(tester, 'tab-settings');
      await tapKey(tester, 'settings-goals');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'goal-circle-friends');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC10 200% text: goals screen, editor and person row', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed('Αλεξάνδρα', circleId: 'close_friends');
    await contacted(ann.id, 10);
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'person-goal');
    await tapKey(tester, 'goal-choice-custom');
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    // Changed: closing asks first.
    await tapKey(tester, 'btn-discard');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-goals');
    await tapKey(tester, 'goal-circle-close_friends');
    expect(tester.takeException(), isNull);
  });
}
