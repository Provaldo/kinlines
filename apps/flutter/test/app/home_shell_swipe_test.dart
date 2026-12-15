import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_people_repository.dart';
import '../helpers/fake_usage_repository.dart';
import '../helpers/pump_circles_app.dart';

/// F-024 acceptance tests: swipe between tabs (ADR-0027).
void main() {
  late FakePeopleRepository people;
  late FakeUsageRepository usage;

  setUp(() {
    people = FakePeopleRepository();
    usage = FakeUsageRepository();
  });

  Future<void> pump(
    WidgetTester tester, {
    String at = RoutePaths.reachOut,
  }) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      people: people,
      usage: usage,
      initialLocation: at,
      now: DateTime(2026, 12, 15, 10),
    );
  }

  int tab(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  Finder key(String id) => find.byKey(Key(id));

  /// A quick flick on [on]: negative dx = swipe left (to the next tab).
  Future<void> flick(WidgetTester tester, Finder on, double dx) async {
    await tester.fling(on, Offset(dx, 0), 1500);
    await tester.pumpAndSettle();
  }

  // The middle of the page body, away from inner sideways scrollers.
  Finder body(String screen) => key(screen);

  testWidgets('AC1 AC2 swipe left goes to the next tab, right comes back', (
    tester,
  ) async {
    await pump(tester);
    expect(tab(tester), 0);

    await flick(tester, body('screen-reach-out'), -300);
    expect(tab(tester), 1);
    expect(key('screen-people'), findsOneWidget);
    expect(key('screen-reach-out'), findsNothing);

    await flick(tester, body('screen-people'), 300);
    expect(tab(tester), 0);
    expect(key('screen-reach-out'), findsOneWidget);
  });

  testWidgets('AC1 the page follows the finger: mid-drag both tabs show', (
    tester,
  ) async {
    await pump(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(body('screen-reach-out')),
    );
    await gesture.moveBy(const Offset(-40, 0));
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(key('screen-reach-out'), findsOneWidget);
    expect(key('screen-people'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('AC3 a short, slow drag snaps back', (tester) async {
    await pump(tester);
    await tester.timedDrag(
      body('screen-reach-out'),
      const Offset(-80, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(tab(tester), 0);
    expect(key('screen-reach-out'), findsOneWidget);
    expect(key('screen-people'), findsNothing);
    expect(usage.total(UsageKey.tabSwiped), 0);
  });

  testWidgets('AC4 no wrap-around at the first and last tab', (tester) async {
    await pump(tester);
    await flick(tester, body('screen-reach-out'), 300);
    expect(tab(tester), 0);

    await tester.tap(key('tab-settings'));
    await tester.pumpAndSettle();
    await flick(tester, body('screen-settings'), -300);
    expect(tab(tester), 3);
    expect(key('screen-settings'), findsOneWidget);
  });

  testWidgets('AC5 an opened page (a profile) does not swipe', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester, at: RoutePaths.people);
    await tester.tap(key('person-${ann.id}'));
    await tester.pumpAndSettle();
    final profile = key('screen-person-${ann.id}');
    expect(profile, findsOneWidget);

    await flick(tester, profile, -300);
    expect(tab(tester), 1);
    expect(profile, findsOneWidget);
    await flick(tester, profile, 300);
    expect(tab(tester), 1);
    expect(profile, findsOneWidget);

    // Back on People's main page, swiping works again.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await flick(tester, body('screen-people'), -300);
    expect(tab(tester), 2);
  });

  testWidgets('AC6 the month grid keeps its swipe; the rest switches tabs', (
    tester,
  ) async {
    await pump(tester, at: RoutePaths.upcoming);
    expect(key('day-2026-12-15'), findsOneWidget);

    await flick(tester, key('day-2026-12-15'), -300);
    expect(tab(tester), 2);
    expect(key('day-2027-01-15'), findsOneWidget); // next month

    await flick(tester, key('upcoming-legend'), 300);
    expect(tab(tester), 1);
  });

  testWidgets('AC7 the filter chips row scrolls instead of switching', (
    tester,
  ) async {
    await pump(tester, at: RoutePaths.people);
    final chip = key('filter-all');
    final before = tester.getTopLeft(chip).dx;
    await flick(tester, chip, -300);
    expect(tab(tester), 1);
    expect(tester.getTopLeft(chip).dx, lessThan(before));
  });

  testWidgets('AC8 a tab keeps its search after swiping away and back', (
    tester,
  ) async {
    people
      ..seed('Ann')
      ..seed('Bob');
    await pump(tester, at: RoutePaths.people);
    await tester.enterText(
      find.descendant(
        of: key('field-people-search'),
        matching: find.byType(EditableText),
      ),
      'bo',
    );
    await tester.pumpAndSettle();
    expect(find.text('Ann'), findsNothing);

    await flick(tester, body('screen-people'), -300);
    expect(tab(tester), 2);
    await flick(tester, body('screen-upcoming'), 300);
    expect(tab(tester), 1);
    expect(find.text('bo'), findsOneWidget);
    expect(find.text('Ann'), findsNothing);
  });

  testWidgets('AC9 a snackbar from the tab you left goes away', (tester) async {
    await pump(tester);
    ScaffoldMessenger.of(tester.element(body('screen-reach-out')))
        .showSnackBar(const SnackBar(content: Text('Saved')));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);

    await flick(tester, body('screen-reach-out'), -300);
    expect(tab(tester), 1);
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('AC10 the keyboard closes on a swipe', (tester) async {
    await pump(tester, at: RoutePaths.people);
    await tester.tap(key('field-people-search'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);

    await flick(tester, body('screen-people'), -300);
    expect(tab(tester), 2);
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('AC11 tapping a tab still switches at once', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tester.tap(key('tab-settings'));
    await tester.pump(); // one frame, no sliding through People, Upcoming
    expect(key('screen-settings'), findsOneWidget);
    expect(key('screen-reach-out'), findsNothing);
    expect(key('screen-people'), findsNothing);
    expect(key('screen-upcoming'), findsNothing);
    await tester.pumpAndSettle();

    // Tapping the current tab returns it to its main page.
    await tester.tap(key('tab-people'));
    await tester.pumpAndSettle();
    await tester.tap(key('person-${ann.id}'));
    await tester.pumpAndSettle();
    await tester.tap(key('tab-people'));
    await tester.pumpAndSettle();
    expect(key('screen-people'), findsOneWidget);
    expect(key('screen-person-${ann.id}'), findsNothing);
    expect(usage.total(UsageKey.tabSwiped), 0); // taps are not swipes
  });

  testWidgets('AC12 only the shown tab is in the accessibility tree', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsIdentifier('screen-reach-out'), findsOneWidget);

    await flick(tester, body('screen-reach-out'), -300);
    expect(find.bySemanticsIdentifier('screen-people'), findsOneWidget);
    expect(find.bySemanticsIdentifier('screen-reach-out'), findsNothing);
    expect(find.bySemanticsIdentifier('screen-upcoming'), findsNothing);
    await expectMeetsA11yGuidelines(tester);
    handle.dispose();
  });

  testWidgets('AC13 a swipe counts the tab and once as tab.swipe', (
    tester,
  ) async {
    await pump(tester);
    expect(usage.total(UsageKey.tabPeople), 0);
    expect(usage.total(UsageKey.tabUpcoming), 0);

    await flick(tester, body('screen-reach-out'), -300);
    expect(usage.total(UsageKey.tabPeople), 1);
    expect(usage.total(UsageKey.tabSwiped), 1);
    // Preloaded tabs are not counted until shown.
    expect(usage.total(UsageKey.tabUpcoming), 0);
    expect(usage.total(UsageKey.tabSettings), 0);

    await flick(tester, body('screen-people'), -300);
    expect(usage.total(UsageKey.tabUpcoming), 1);
    expect(usage.total(UsageKey.tabSwiped), 2);
  });

  testWidgets('revealing a widget (ensureVisible, caret, screen reader) '
      'never moves the pager', (tester) async {
    await pump(tester, at: RoutePaths.upcoming);
    final pager = tester.getTopLeft(key('swipe-tabs'));
    final screen = tester.getTopLeft(key('screen-upcoming'));

    // Alignment 0 asks every scrollable above it, the pager too, to put
    // the widget at its left edge.
    await tester.ensureVisible(key('btn-upcoming-view'));
    await tester.pumpAndSettle();
    expect(tab(tester), 2);
    expect(tester.getTopLeft(key('screen-upcoming')), screen);
    expect(tester.getTopLeft(key('swipe-tabs')), pager);
    expect(usage.total(UsageKey.tabSwiped), 0);

    // Swiping still works afterwards.
    await flick(tester, key('upcoming-legend'), 300);
    expect(tab(tester), 1);
  });

  testWidgets('AC1 the bar changes as soon as the finger lifts, while the '
      'page still slides', (tester) async {
    await pump(tester);
    await tester.fling(body('screen-reach-out'), const Offset(-300, 0), 1500);
    await tester.pump(); // the release frame
    await tester.pump(const Duration(milliseconds: 16));
    expect(tab(tester), 1);
    expect(usage.total(UsageKey.tabPeople), 1);
    expect(usage.total(UsageKey.tabSwiped), 1);
    // Still sliding: both pages on screen.
    expect(key('screen-reach-out'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(key('screen-people'), findsOneWidget);
    expect(key('screen-reach-out'), findsNothing);
  });

  testWidgets('AC1 chained swipes: a new swipe while the page still slides '
      'carries on to the next tab', (tester) async {
    await pump(tester);
    final start = tester.getCenter(key('swipe-tabs'));
    await tester.flingFrom(start, const Offset(-300, 0), 1500);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tab(tester), 1);

    // Catch the sliding page and swipe again.
    await tester.flingFrom(start, const Offset(-300, 0), 1500);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tab(tester), 2);
    await tester.pumpAndSettle();

    expect(tab(tester), 2);
    expect(key('screen-upcoming'), findsOneWidget);
    expect(usage.total(UsageKey.tabSwiped), 2);
    expect(usage.total(UsageKey.tabPeople), 1);
    expect(usage.total(UsageKey.tabUpcoming), 1);
  });

  testWidgets('AC3 a drag released back toward its tab does not switch', (
    tester,
  ) async {
    await pump(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(key('swipe-tabs')),
    );
    // Past halfway, then a flick back.
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tab(tester), 0);
    expect(key('screen-reach-out'), findsOneWidget);
    expect(usage.total(UsageKey.tabSwiped), 0);
  });

  testWidgets('AC14 opened on another tab, swiping works from there', (
    tester,
  ) async {
    await pump(tester, at: RoutePaths.upcoming);
    expect(tab(tester), 2);
    expect(key('screen-upcoming'), findsOneWidget);

    await flick(tester, key('upcoming-legend'), -300);
    expect(tab(tester), 3);
    expect(key('screen-settings'), findsOneWidget);
  });
}
