import 'package:circles/core/router/route_names.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_people_repository.dart';
import '../../helpers/fake_tour.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// F-014 acceptance tests; "now" is pinned (10 March 2027, 12:00 local).
void main() {
  late FakeTourRepository tour;
  late FakeTourData tourData;
  late FakePeopleRepository people;
  final now = DateTime(2027, 3, 10, 12);

  const titles = [
    'Who to reach out to',
    'Talked to them?',
    'Find anyone',
    'Your circles',
    'Add people',
    'Contact goal',
    'Remember the little things',
    "What's coming up",
    'Contact goals',
    'One goal per circle',
    'Reminders',
    "You're all set",
  ];

  setUp(() {
    tour = FakeTourRepository(completed: false);
    tourData = FakeTourData();
    people = FakePeopleRepository()..now = DateTime.utc(2027);
  });

  Future<void> pump(WidgetTester tester, {String? at}) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      people: people,
      tour: tour,
      tourData: tourData,
      now: now,
      initialLocation: at ?? RoutePaths.reachOut,
    );
    await settleAsync(tester);
  }

  final tip = find.byKey(const Key('tour-tip'));
  Finder inTip(String text) =>
      find.descendant(of: tip, matching: find.text(text));

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  testWidgets('AC1 AC2 AC6: first launch walks every step, Done ends it', (
    tester,
  ) async {
    await pump(tester);

    for (final (i, title) in titles.indexed) {
      expect(inTip(title), findsOneWidget, reason: 'step ${i + 1}');
      expect(inTip('${i + 1} of ${titles.length}'), findsOneWidget);
      // The spotlight found its element (the tip points at it).
      expect(
        find.byKey(const Key('tour-arrow')),
        findsOneWidget,
        reason: 'target of step ${i + 1}',
      );
      if (title == 'One goal per circle') {
        // AC6: per-circle goals, on/off and how often.
        expect(
          inTip(
            'Each circle has its own goal. Turn it on or off with the switch, '
            'or tap the circle to choose how often, for example once a week.',
          ),
          findsOneWidget,
        );
      }
      await tapKey(tester, 'btn-tour-next');
    }

    expect(tip, findsNothing);
    expect(tour.marks, 1);
    expect(tourData.closed, 1);
    // The real app is back: no sample people in it.
    expect(find.byKey(const Key('screen-reach-out')), findsOneWidget);
    expect(find.text('Anna Berg'), findsNothing);
  });

  testWidgets('AC2: the tour pages are real pages with sample data', (
    tester,
  ) async {
    await pump(tester);
    final anna = tourData.sandboxes.single.byName('Anna')!;
    // Step 1 spotlights Anna's Reach out card.
    expect(find.byKey(Key('reach-out-${anna.id}')), findsOneWidget);

    await tapKey(tester, 'btn-tour-next');
    await tapKey(tester, 'btn-tour-next');
    expect(find.byKey(const Key('screen-people')), findsOneWidget);
    expect(find.text('Anna Berg'), findsWidgets);
  });

  testWidgets('AC2: only Next and Skip respond', (tester) async {
    await pump(tester);
    await tapKey(tester, 'btn-tour-next');
    await tapKey(tester, 'btn-tour-next'); // People: "Find anyone"
    expect(inTip('Find anyone'), findsOneWidget);

    // A tap where the + button is does nothing.
    await tester.tapAt(
      tester.getCenter(find.byKey(const Key('btn-add-person'))),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('menu-add-person')), findsNothing);
    expect(inTip('Find anyone'), findsOneWidget);
  });

  testWidgets('AC3: Skip asks; Continue returns to the same step', (
    tester,
  ) async {
    await pump(tester);
    await tapKey(tester, 'btn-tour-next');
    await tapKey(tester, 'btn-tour-skip');
    expect(find.text('Skip the tour?'), findsOneWidget);
    expect(find.text('You can take it again from Settings.'), findsOneWidget);

    await tapKey(tester, 'btn-tour-continue');
    expect(find.text('Skip the tour?'), findsNothing);
    expect(inTip('Talked to them?'), findsOneWidget);
    expect(tour.marks, 0);

    await tapKey(tester, 'btn-tour-skip');
    await tapKey(tester, 'btn-tour-skip-confirm');
    expect(tip, findsNothing);
    expect(tour.marks, 1);
  });

  testWidgets('BR-TOUR-03: back = Skip, back again = Continue', (tester) async {
    await pump(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Skip the tour?'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Skip the tour?'), findsNothing);
    expect(inTip('Who to reach out to'), findsOneWidget);
  });

  testWidgets('BR-TOUR-03: Android is told the app handles back during the '
      'tour (predictive back would close the app otherwise)', (tester) async {
    final handlesBack = <bool>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          handlesBack.add(call.arguments as bool);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pump(tester);
    expect(inTip('Who to reach out to'), findsOneWidget);
    expect(handlesBack.last, isTrue);

    // Moving between the tour's pages never takes it away.
    for (var i = 0; i < 4; i++) {
      await tapKey(tester, 'btn-tour-next');
      expect(handlesBack.last, isTrue, reason: 'step ${i + 2}');
    }

    await tapKey(tester, 'btn-tour-skip');
    await tapKey(tester, 'btn-tour-skip-confirm');
    // Back on Reach out (a tab root): back leaves the app again.
    expect(handlesBack.last, isFalse);
  });

  testWidgets('AC1: a seen tour does not start again', (tester) async {
    tour.completed = true;
    await pump(tester);
    expect(tip, findsNothing);
    expect(tourData.sandboxes, isEmpty);
  });

  testWidgets('AC4 AC5: replayed from Settings on sample data only', (
    tester,
  ) async {
    tour.completed = true;
    people.seed('Real', lastName: 'Person', circleId: 'family');
    await pump(tester, at: RoutePaths.settings);

    await tester.ensureVisible(find.byKey(const Key('settings-tour')));
    await tapKey(tester, 'settings-tour');
    expect(inTip('Who to reach out to'), findsOneWidget);

    await tapKey(tester, 'btn-tour-next');
    await tapKey(tester, 'btn-tour-next'); // People
    expect(find.text('Anna Berg'), findsWidgets);
    expect(find.text('Real Person'), findsNothing);

    await tapKey(tester, 'btn-tour-skip');
    await tapKey(tester, 'btn-tour-skip-confirm');

    // The real data is back, and nothing of the tour was written to it.
    expect(people.all.map((p) => p.firstName), ['Real']);
    await tapKey(tester, 'tab-people');
    expect(find.text('Real Person'), findsOneWidget);
    expect(find.text('Anna Berg'), findsNothing);
  });

  testWidgets('AC7: 200% text, dark theme: every step fits', (tester) async {
    tester.platformDispatcher
      ..textScaleFactorTestValue = 2
      ..platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pump(tester);

    for (final title in titles) {
      expect(inTip(title), findsOneWidget);
      expect(
        find.byKey(const Key('tour-arrow')),
        findsOneWidget,
        reason: title,
      );
      await tester.ensureVisible(find.byKey(const Key('btn-tour-next')));
      await tapKey(tester, 'btn-tour-next');
    }
    expect(tip, findsNothing);
  });

  testWidgets('AC7: the tip meets the a11y guidelines', (tester) async {
    await pump(tester);
    await expectMeetsA11yGuidelines(tester);
  });
}
