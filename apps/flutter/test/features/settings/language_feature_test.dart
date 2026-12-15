import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/app/home_shell.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/tour/data/tour_sample.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_circles_repository.dart';
import '../../helpers/fake_dates_repository.dart';
import '../../helpers/fake_facts_repository.dart';
import '../../helpers/fake_follow_ups_repository.dart';
import '../../helpers/fake_interactions_repository.dart';
import '../../helpers/fake_people_repository.dart';
import '../../helpers/fake_settings_repository.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// ADR-0014: the app in Greek, and Settings → Language.
void main() {
  late FakeSettingsRepository settings;
  late FakePeopleRepository people;
  late FakeCirclesRepository circles;
  late FakeFactsRepository facts;
  late FakeDatesRepository dates;
  late FakeInteractionsRepository interactions;
  late FakeFollowUpsRepository followUps;
  late TourSample sample;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() async {
    settings = FakeSettingsRepository();
    people = FakePeopleRepository()..now = DateTime.utc(2027);
    circles = FakeCirclesRepository();
    facts = FakeFactsRepository();
    dates = FakeDatesRepository(people);
    interactions = FakeInteractionsRepository();
    followUps = FakeFollowUpsRepository(people);
    // Greek sample people: long Greek words in every list and page.
    final el = lookupAppLocalizations(const Locale('el'));
    sample = await seedTourSample(
      TourSampleRepositories(
        circles: circles,
        people: people,
        facts: facts,
        dates: dates,
        interactions: interactions,
        followUps: followUps,
      ),
      texts: TourSampleTexts(
        annaFirstName: el.tour_sampleAnnaFirstName,
        annaLastName: el.tour_sampleAnnaLastName,
        annaLike: el.tour_sampleAnnaLike,
        annaJob: el.tour_sampleAnnaJob,
        annaFollowUp: el.tour_sampleAnnaFollowUp,
        mariaFirstName: el.tour_sampleMariaFirstName,
        mariaNickname: el.tour_sampleMariaNickname,
        nikosFirstName: el.tour_sampleNikosFirstName,
        leoFirstName: el.tour_sampleLeoFirstName,
        leoLastName: el.tour_sampleLeoLastName,
        leoMetWhere: el.tour_sampleLeoMetWhere,
      ),
      now: now,
    );
  });

  Future<void> pump(WidgetTester tester, {String? at}) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      settings: settings,
      people: people,
      circles: circles,
      facts: facts,
      dates: dates,
      interactions: interactions,
      followUps: followUps,
      now: now,
      initialLocation: at ?? RoutePaths.settings,
    );
    await settleAsync(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  testWidgets('Settings → Language switches the app to Greek and back', (
    tester,
  ) async {
    await pump(tester);
    // The test phone is English: "Phone's language (English)", under (i).
    await tapKey(tester, 'settings-language-info');
    expect(find.text("Now: Phone's language (English)"), findsOneWidget);
    await tapKey(tester, 'settings-language-info-close');

    await tapKey(tester, 'settings-language');
    await tapKey(tester, 'language-el');
    expect(settings.language, 'el');
    expect(find.text('Γλώσσα'), findsOneWidget); // the screen title
    expect(find.text('Άτομα'), findsOneWidget); // bottom navigation

    await tapKey(tester, 'language-system');
    expect(settings.language, isNull);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('People'), findsOneWidget);
  });

  testWidgets('Language screen meets the a11y guidelines', (tester) async {
    await pump(tester);
    await tapKey(tester, 'settings-language');
    await expectMeetsA11yGuidelines(tester);
  });

  // Greek words are often much longer than English ones (ADR-0014 follow-up:
  // a long-string locale). Any overflow fails the test.
  for (final scale in [1.0, 2.0]) {
    testWidgets('Greek at ${scale}x text: every main page fits', (
      tester,
    ) async {
      settings.language = 'el';
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, at: RoutePaths.reachOut);

      final pages = [
        RoutePaths.reachOut,
        RoutePaths.people,
        '${RoutePaths.people}/${sample.featuredPersonId}',
        '${RoutePaths.people}/${sample.featuredPersonId}/${RoutePaths.personEdit}',
        RoutePaths.upcoming,
        RoutePaths.settings,
        '${RoutePaths.settings}/${RoutePaths.circles}',
        '${RoutePaths.settings}/${RoutePaths.contactGoals}',
        '${RoutePaths.settings}/${RoutePaths.reminderSettings}',
        '${RoutePaths.settings}/${RoutePaths.myCards}',
        '${RoutePaths.settings}/${RoutePaths.security}',
        '${RoutePaths.settings}/${RoutePaths.backup}',
        '${RoutePaths.settings}/${RoutePaths.language}',
        '${RoutePaths.settings}/${RoutePaths.phoneRegion}',
      ];
      for (final page in pages) {
        GoRouter.of(tester.element(find.byType(HomeShell))).go(page);
        await tester.pumpAndSettle();
        await settleAsync(tester);
        expect(tester.takeException(), isNull, reason: page);
      }
      // Spot checks that it really is Greek.
      expect(find.text('Ρυθμίσεις'), findsWidgets);
    });
  }
}
