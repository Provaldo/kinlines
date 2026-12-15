import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_people_repository.dart';
import '../../helpers/fake_tour.dart';
import '../../helpers/fake_usage_repository.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// F-014 acceptance tests (tour v2, change 1); "now" is pinned (10 March
/// 2027, 12:00 local).
void main() {
  late FakeTourRepository tour;
  late FakeTourData tourData;
  late FakePeopleRepository people;
  late FakeUsageRepository usage;
  final now = DateTime(2027, 3, 10, 12);

  /// Parts A + B; null = a centred card (no spotlight).
  const intro = [
    ('Welcome to Kinlines', false),
    ('Reach out', true),
    ('People', true),
    ('Upcoming', true),
    ('Settings', true),
    ("That's the map", false),
  ];
  const partTitles = {
    TourPart.reachOut: ["Why they're here", 'Talked to them?', 'More'],
    TourPart.people: ['Find anyone', 'Your circles', 'Add people'],
    TourPart.person: [
      'How often',
      'Remember the details',
      'Plan the next time',
    ],
    TourPart.upcoming: ['Your month', 'Plan ahead', 'Add a reconnect'],
    TourPart.settings: [
      'Circles',
      'Contact goals',
      'Reminders',
      'Keep it private',
      'Keep a copy',
      'Any time',
    ],
  };
  final whole = [
    ...intro,
    for (final titles in partTitles.values)
      for (final t in titles) (t, true),
  ];

  setUp(() {
    tour = FakeTourRepository(completed: false);
    tourData = FakeTourData();
    people = FakePeopleRepository()..now = DateTime.utc(2027);
    usage = FakeUsageRepository();
  });

  Future<void> pump(WidgetTester tester, {String? at}) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      people: people,
      tour: tour,
      tourData: tourData,
      usage: usage,
      now: now,
      initialLocation: at ?? RoutePaths.reachOut,
    );
    await settleAsync(tester);
  }

  final tip = find.byKey(const Key('tour-tip'));
  final arrow = find.byKey(const Key('tour-arrow'));
  Finder inTip(String text) =>
      find.descendant(of: tip, matching: find.text(text));

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  /// Walks [steps] with Next / Done, checking each tip and its spotlight.
  Future<void> walk(WidgetTester tester, List<(String, bool)> steps) async {
    for (final (i, (title, spotlight)) in steps.indexed) {
      expect(inTip(title), findsOneWidget, reason: 'step ${i + 1}');
      expect(inTip('${i + 1} of ${steps.length}'), findsOneWidget);
      // The spotlight found its element (the tip points at it).
      expect(
        arrow,
        spotlight ? findsOneWidget : findsNothing,
        reason: 'target of "$title"',
      );
      await tester.ensureVisible(find.byKey(const Key('btn-tour-next')));
      await tapKey(tester, 'btn-tour-next');
    }
    expect(tip, findsNothing);
  }

  Future<void> replay(WidgetTester tester, String part) async {
    await tester.ensureVisible(find.byKey(const Key('settings-tour')));
    await tapKey(tester, 'settings-tour');
    await tapKey(tester, 'tour-part-$part');
  }

  testWidgets('AC8: first launch shows Welcome + the map, nothing else', (
    tester,
  ) async {
    await pump(tester);

    await walk(tester, intro);
    expect(tour.marked, [
      {TourPart.welcome, TourPart.map},
    ]);
    expect(tourData.closed, 1);
    // Still on Reach out: its part waits for the next visit.
    await tester.pumpAndSettle();
    await settleAsync(tester);
    expect(tip, findsNothing);
    expect(find.byKey(const Key('screen-reach-out')), findsOneWidget);
    expect(find.text('Anna Berg'), findsNothing);
  });

  testWidgets('AC9: People starts its part the first time, then never', (
    tester,
  ) async {
    tour.seenParts = {...introParts, TourPart.reachOut};
    await pump(tester);
    expect(tip, findsNothing);

    await tapKey(tester, 'tab-people');
    await walk(tester, [
      for (final t in partTitles[TourPart.people]!) (t, true),
    ]);
    expect(tour.marked.last, {TourPart.people});

    await tapKey(tester, 'tab-reach-out');
    await tapKey(tester, 'tab-people');
    expect(tip, findsNothing);
    expect(find.byKey(const Key('screen-people')), findsOneWidget);
  });

  testWidgets("BR-TOUR-01: a page's part starts at the next app start", (
    tester,
  ) async {
    tour.seenParts = introParts.toSet();
    await pump(tester, at: RoutePaths.upcoming);
    expect(inTip('Your month'), findsOneWidget);
    expect(inTip('1 of 3'), findsOneWidget);
  });

  testWidgets("BR-TOUR-01: a person's page starts its part", (tester) async {
    tour.seenParts = {...introParts, TourPart.people};
    final real = people.seed('Real', lastName: 'Person', circleId: 'family');
    await pump(tester, at: RoutePaths.people);
    expect(tip, findsNothing);

    await tester.tap(find.text('Real Person'));
    await tester.pumpAndSettle();
    await settleAsync(tester);
    // The part shows the sample person, not the real one.
    expect(inTip('How often'), findsOneWidget);
    expect(find.text('Anna Berg'), findsWidgets);

    await tapKey(tester, 'btn-tour-skip');
    await tapKey(tester, 'btn-tour-skip-confirm');
    expect(tour.marked.last, {TourPart.person});
    expect(find.byKey(Key('screen-person-${real.id}')), findsOneWidget);
  });

  testWidgets('AC10: Settings → Take the tour → People replays only it', (
    tester,
  ) async {
    await pump(tester, at: RoutePaths.settings);
    tour.marked.clear();
    // Fresh install: the intro first.
    await walk(tester, intro);

    await replay(tester, 'people');
    expect(inTip('Find anyone'), findsOneWidget);
    expect(inTip('1 of 3'), findsOneWidget);
    expect(find.byKey(const Key('screen-people')), findsOneWidget);
  });

  testWidgets('AC2 AC4 AC5: the whole tour spotlights every element on '
      'sample data; the real data comes back', (tester) async {
    tour.seenParts = TourPart.values.toSet();
    people.seed('Real', lastName: 'Person', circleId: 'family');
    await pump(tester, at: RoutePaths.settings);

    await replay(tester, 'whole');
    await walk(tester, whole);

    // The real data is back, and nothing of the tour was written to it.
    expect(people.all.map((p) => p.firstName), ['Real']);
    // F-017 AC9: the sample pages counted into the sandbox, not the user's
    // counts; only the replay itself is counted.
    expect(usage.total(UsageKey.tourReplayed), 1);
    for (final k in [
      UsageKey.tabPeople,
      UsageKey.tabUpcoming,
      UsageKey.personOpened,
    ]) {
      expect(usage.total(k), 0, reason: k.key);
    }
    expect(tourData.sandboxUsage.total(UsageKey.tabUpcoming), greaterThan(0));
    await tapKey(tester, 'tab-people');
    expect(find.text('Real Person'), findsOneWidget);
    expect(find.text('Anna Berg'), findsNothing);
  });

  testWidgets('AC11: a finished v1 tour shows no tour anywhere', (
    tester,
  ) async {
    tour = FakeTourRepository(); // all seen
    await pump(tester);
    for (final tab in ['tab-people', 'tab-upcoming', 'tab-settings']) {
      await tapKey(tester, tab);
      expect(tip, findsNothing, reason: tab);
    }
    expect(tourData.sandboxes, isEmpty);
  });

  testWidgets('AC2: only Next and Skip respond', (tester) async {
    tour.seenParts = introParts.toSet();
    await pump(tester, at: RoutePaths.people);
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
    expect(inTip('Reach out'), findsOneWidget);
    expect(tour.marks, 0);

    await tapKey(tester, 'btn-tour-skip');
    await tapKey(tester, 'btn-tour-skip-confirm');
    expect(tip, findsNothing);
    // Skip marks the running parts only.
    expect(tour.marked, [
      {TourPart.welcome, TourPart.map},
    ]);
  });

  testWidgets('BR-TOUR-03: back = Skip, back again = Continue', (tester) async {
    await pump(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Skip the tour?'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Skip the tour?'), findsNothing);
    expect(inTip('Welcome to Kinlines'), findsOneWidget);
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
    expect(inTip('Welcome to Kinlines'), findsOneWidget);
    expect(handlesBack.last, isTrue);

    for (var i = 0; i < 4; i++) {
      await tapKey(tester, 'btn-tour-next');
      expect(handlesBack.last, isTrue, reason: 'step ${i + 2}');
    }

    await tapKey(tester, 'btn-tour-skip');
    await tapKey(tester, 'btn-tour-skip-confirm');
    // Back on Reach out (a tab root): back leaves the app again.
    expect(handlesBack.last, isFalse);
  });

  testWidgets('AC7: 200% text, dark theme: every step fits', (tester) async {
    tester.platformDispatcher
      ..textScaleFactorTestValue = 2
      ..platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    tour.seenParts = TourPart.values.toSet();
    await pump(tester, at: RoutePaths.settings);

    await replay(tester, 'whole');
    await walk(tester, whole);
  });

  testWidgets('AC7: the tip and the replay sheet meet the a11y guidelines', (
    tester,
  ) async {
    await pump(tester);
    await expectMeetsA11yGuidelines(tester);
    await walk(tester, intro);

    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'btn-tour-skip'); // the Settings part
    await tapKey(tester, 'btn-tour-skip-confirm');
    await tester.ensureVisible(find.byKey(const Key('settings-tour')));
    await tapKey(tester, 'settings-tour');
    expect(find.byKey(const Key('sheet-tour-replay')), findsOneWidget);
    await expectMeetsA11yGuidelines(tester);
  });
}
