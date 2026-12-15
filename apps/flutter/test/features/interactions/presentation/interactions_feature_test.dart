import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_interactions_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-005 acceptance tests; "now" is pinned with the injected clock.
void main() {
  late FakePeopleRepository people;
  late FakeInteractionsRepository interactions;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() {
    people = FakePeopleRepository();
    interactions = FakeInteractionsRepository();
  });

  Future<void> pump(WidgetTester tester) => pumpCirclesApp(
    tester,
    people: people,
    interactions: interactions,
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

  Future<Interaction> log(
    String personId,
    DateTime localTime, {
    Medium medium = Medium.call,
    Initiator who = Initiator.unknown,
    String? notes,
  }) => interactions.create(
    personId,
    InteractionDraft(
      medium: medium,
      occurredAt: localTime.toUtc(),
      initiatedBy: who,
      notes: notes,
    ),
  );

  List<String> listedNames(WidgetTester tester) => tester
      .widgetList<PersonTile>(find.byType(PersonTile))
      .map((t) => t.name)
      .toList();

  testWidgets('AC1 AC13 "call, now" is logged in 3 taps from the profile', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    // 1 open · 2 medium · 3 save
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-call');
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);

    final logged = interactions.of(ann.id).single;
    expect(logged.medium, Medium.call);
    expect(logged.occurredAt, now.toUtc());
    expect(logged.initiatedBy, Initiator.unknown);
    expect(find.byKey(Key('interaction-${logged.id}')), findsOneWidget);
  });

  testWidgets('phone check: closing a log with changes (swipe or back) asks '
      'first; an untouched one closes at once', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    await tapKey(tester, 'btn-log-interaction');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn-save-interaction')), findsNothing);

    // An untouched sheet swipes away without asking.
    await tapKey(tester, 'btn-log-interaction');
    await tester.fling(
      find.byKey(const Key('sheet-drag-handle')),
      const Offset(0, 600),
      2000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byKey(const Key('btn-save-interaction')), findsNothing);

    await tapKey(tester, 'btn-log-interaction');
    await tester.enterText(field('field-interaction-notes'), 'Talked about');
    await tester.pump();
    // Swipe down: asks first, and Keep editing leaves it open.
    await tester.fling(
      find.byKey(const Key('sheet-drag-handle')),
      const Offset(0, 600),
      2000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tapKey(tester, 'btn-keep-editing');
    expect(find.byKey(const Key('btn-save-interaction')), findsOneWidget);
    // Back asks too.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tapKey(tester, 'btn-keep-editing');
    expect(find.byKey(const Key('btn-save-interaction')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-discard');
    expect(find.byKey(const Key('btn-save-interaction')), findsNothing);
    expect(interactions.of(ann.id), isEmpty);
  });

  testWidgets('AC2 an earlier time can be picked; the future cannot', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-message');

    await tapKey(tester, 'log-when');
    await tester.tap(find.text('5'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK')); // time picker: keep 12:00
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);

    expect(
      interactions.of(ann.id).single.occurredAt,
      DateTime(2027, 3, 5, 12).toUtc(),
    );

    // Tomorrow is not selectable in the date picker.
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'log-when');
    final tomorrow = find.text('11');
    await tester.tap(tomorrow, warnIfMissed: false);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Mar 11'), findsNothing);
  });

  testWidgets('AC3 + menu: Log interaction via the person picker; Add person '
      'still works', (tester) async {
    final ann = people.seed('Ann');
    people.seed('Bob');
    await pump(tester);

    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-log-interaction');
    await tester.enterText(field('field-picker-search'), 'an');
    await tester.pumpAndSettle();
    await tapKey(tester, 'picker-${ann.id}');
    await tapKey(tester, 'medium-inPerson');
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);

    expect(interactions.of(ann.id).single.medium, Medium.inPerson);
    expect(find.byKey(const Key('screen-people')), findsOneWidget);

    // The "Interaction logged" snackbar must not cover the + button.
    expect(find.byType(SnackBar), findsOneWidget);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-add-person');
    expect(find.byKey(const Key('screen-person-form')), findsOneWidget);
  });

  testWidgets('F-021 change 3: the picker filters by circle, no Archived '
      'chip; it has the A–Z bar', (tester) async {
    final ann = people.seed('Ann', circleId: 'family');
    final bob = people.seed('Bob');
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-log-interaction');
    expect(find.byKey(const Key('picker-filter-all')), findsOneWidget);
    expect(find.byKey(const Key('picker-filter-archived')), findsNothing);

    await tapKey(tester, 'picker-circle-filter-family');
    expect(find.byKey(Key('picker-${ann.id}')), findsOneWidget);
    expect(find.byKey(Key('picker-${bob.id}')), findsNothing);
    await tapKey(tester, 'picker-filter-all');
    expect(find.byKey(Key('picker-${bob.id}')), findsOneWidget);
    // Ann and Bob: two letters, so the A–Z bar is there (BR-PERSON-09).
    expect(
      find.descendant(
        of: find.byKey(const Key('screen-person-picker')),
        matching: find.byKey(const Key('letter-bar')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('AC4 picker: A–Z whatever the last contact, no archived', (
    tester,
  ) async {
    final zed = people.seed('Zed');
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    people.seed('Old', archived: true);
    await log(ann.id, DateTime(2027));
    await log(bob.id, DateTime(2027, 3));
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-log-interaction');

    double y(String id) => tester.getTopLeft(find.byKey(Key('picker-$id'))).dy;
    expect(y(ann.id), lessThan(y(bob.id)));
    expect(y(bob.id), lessThan(y(zed.id)));
    expect(find.text('Old'), findsNothing);
  });

  testWidgets('AC5 timeline: newest first, month separators, me on the right '
      'with a label', (tester) async {
    final ann = people.seed('Ann');
    final mine = await log(
      ann.id,
      DateTime(2027, 3, 8, 18, 40),
      who: Initiator.me,
      notes: 'Dinner plans',
    );
    final theirs = await log(
      ann.id,
      DateTime(2027, 2, 20, 9),
      who: Initiator.them,
    );
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    double y(Finder f) => tester.getTopLeft(f).dy;
    final mineF = find.byKey(Key('interaction-${mine.id}'));
    final theirsF = find.byKey(Key('interaction-${theirs.id}'));
    expect(y(find.text('March 2027')), lessThan(y(mineF)));
    expect(y(mineF), lessThan(y(find.text('February 2027'))));
    expect(y(find.text('February 2027')), lessThan(y(theirsF)));

    // Measure the bubble itself (the keyed row spans the full width).
    Finder bubble(Finder row) =>
        find.descendant(of: row, matching: find.byType(Material)).first;
    final screenMid = tester.getSize(find.byType(Scaffold).last).width / 2;
    expect(tester.getCenter(bubble(mineF)).dx, greaterThan(screenMid));
    expect(tester.getCenter(bubble(theirsF)).dx, lessThan(screenMid));
    expect(find.text('You reached out'), findsOneWidget);
    expect(find.text('They reached out'), findsOneWidget);
    expect(find.text('Dinner plans'), findsOneWidget);
  });

  testWidgets('AC6 the profile shows the latest 5; See all shows everything', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    for (var d = 1; d <= 7; d++) {
      await log(ann.id, DateTime(2027, 3, d, 10));
    }
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.byType(InteractionItem), findsNWidgets(5));

    await tapKey(tester, 'btn-see-all-interactions');
    expect(find.byKey(Key('screen-timeline-${ann.id}')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(InteractionItem).last,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      tester.widgetList(find.byType(InteractionItem)).length,
      greaterThanOrEqualTo(5),
    );
    expect(interactions.of(ann.id), hasLength(7));
  });

  testWidgets('AC7 edit and delete with Undo update the timeline and last '
      'contacted', (tester) async {
    final ann = people.seed('Ann');
    final i = await log(ann.id, DateTime(2027, 3, 9, 10));
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.text('Last contacted yesterday'), findsOneWidget);

    await tapKey(tester, 'interaction-${i.id}');
    await tapKey(tester, 'medium-email');
    await tester.enterText(field('field-interaction-notes'), 'Sent photos');
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);
    expect(find.text('Sent photos'), findsOneWidget);
    expect(interactions.of(ann.id).single.medium, Medium.email);

    await tapKey(tester, 'interaction-${i.id}');
    await tapKey(tester, 'btn-delete-interaction');
    expect(find.text('Not contacted yet'), findsOneWidget);
    expect(find.text('Interaction deleted'), findsOneWidget);
    await tapKey(tester, 'btn-undo');
    expect(find.text('Last contacted yesterday'), findsOneWidget);
  });

  testWidgets('AC8 last contacted on the profile and in list rows', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    people.seed('Bob');
    await log(ann.id, DateTime(2027, 2, 17, 10)); // 21 days before now
    await pump(tester);

    expect(find.text('Friends · 3 weeks ago'), findsOneWidget);
    expect(find.text('Friends · Not contacted yet'), findsOneWidget);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.text('Last contacted 3 weeks ago'), findsOneWidget);
  });

  testWidgets('AC10 AC11 sort by longest since contact (favorites on top)', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    people.seed('Cleo');
    final zoe = people.seed('Zoe', favorite: true);
    await log(ann.id, DateTime(2027, 3, 9));
    await log(bob.id, DateTime(2026, 12));
    await log(zoe.id, DateTime(2027, 3));
    await pump(tester);
    expect(listedNames(tester), ['Zoe', 'Ann', 'Bob', 'Cleo']);

    await tapKey(tester, 'btn-sort');
    await tester.tap(find.text('Longest since contact'));
    await tester.pumpAndSettle();
    expect(listedNames(tester), ['Zoe', 'Cleo', 'Bob', 'Ann']);

    // AC11: logging with Cleo moves her to the end.
    await tapKey(tester, 'person-${people.byName('Cleo')!.id}');
    await tapKey(tester, 'btn-log-interaction');
    await tapKey(tester, 'medium-call');
    await tapKey(tester, 'btn-save-interaction');
    await settleAsync(tester);
    await pageBack(tester);
    await tester.pumpAndSettle();
    expect(listedNames(tester), ['Zoe', 'Bob', 'Ann', 'Cleo']);
  });

  for (final dark in [false, true]) {
    testWidgets('AC14 profile timeline, log sheet and picker meet a11y '
        'guidelines (${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = people.seed('Ελένη');
      await log(
        ann.id,
        DateTime(2027, 3, 9),
        who: Initiator.me,
        notes: 'Καφές',
      );
      await log(ann.id, DateTime(2027, 3), who: Initiator.them);
      await pump(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'person-${ann.id}');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-log-interaction');
      await expectMeetsA11yGuidelines(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await pageBack(tester);
      await tester.pumpAndSettle();
      await tapKey(tester, 'btn-add-person');
      await tapKey(tester, 'menu-log-interaction');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC14 200% text: timeline, sheet and picker do not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed('Αλεξάνδρα');
    await log(
      ann.id,
      DateTime(2027, 3, 9),
      who: Initiator.me,
      notes: 'Πολύ μεγάλες σημειώσεις ' * 8,
    );
    await pump(tester);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'person-${ann.id}');
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-log-interaction');
    expect(tester.takeException(), isNull);
  });

  testWidgets('AC8 list rows say "contacted today / yesterday" (owner '
      'decision); the profile keeps "Last contacted today"', (tester) async {
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    await log(ann.id, DateTime(2027, 3, 10, 9));
    await log(bob.id, DateTime(2027, 3, 9, 9));
    await pump(tester);

    expect(find.text('Friends · contacted today'), findsOneWidget);
    expect(find.text('Friends · contacted yesterday'), findsOneWidget);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.text('Last contacted today'), findsOneWidget);
  });
}
