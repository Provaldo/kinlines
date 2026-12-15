import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/app/home_shell.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/tour/data/tour_sample.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/a11y.dart';
import '../helpers/fake_circles_repository.dart';
import '../helpers/fake_dates_repository.dart';
import '../helpers/fake_facts_repository.dart';
import '../helpers/fake_follow_ups_repository.dart';
import '../helpers/fake_interactions_repository.dart';
import '../helpers/fake_people_repository.dart';
import '../helpers/fake_settings_repository.dart';
import '../helpers/pump_circles_app.dart';
import '../helpers/settle.dart';

/// ADR-0013 sweep (M9): every main page, with data, in light and dark,
/// English and Greek, meets the tap-target, label and contrast guidelines.
/// Feature tests check their own screens; this catches the gaps between.
void main() {
  final now = DateTime(2027, 3, 10, 12);

  Future<TourSample> seed(
    String language,
    FakePeopleRepository people,
    TourSampleRepositories repos,
  ) {
    final t = lookupAppLocalizations(Locale(language));
    return seedTourSample(
      repos,
      texts: TourSampleTexts(
        annaFirstName: t.tour_sampleAnnaFirstName,
        annaLastName: t.tour_sampleAnnaLastName,
        annaLike: t.tour_sampleAnnaLike,
        annaJob: t.tour_sampleAnnaJob,
        annaFollowUp: t.tour_sampleAnnaFollowUp,
        mariaFirstName: t.tour_sampleMariaFirstName,
        mariaNickname: t.tour_sampleMariaNickname,
        nikosFirstName: t.tour_sampleNikosFirstName,
        leoFirstName: t.tour_sampleLeoFirstName,
        leoLastName: t.tour_sampleLeoLastName,
        leoMetWhere: t.tour_sampleLeoMetWhere,
      ),
      now: now,
    );
  }

  for (final language in ['en', 'el']) {
    for (final brightness in Brightness.values) {
      testWidgets('$language, ${brightness.name}: every page', (tester) async {
        usePhoneViewport(tester);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final people = FakePeopleRepository()..now = DateTime.utc(2027);
        final circles = FakeCirclesRepository();
        final facts = FakeFactsRepository();
        final dates = FakeDatesRepository(people);
        final interactions = FakeInteractionsRepository();
        final followUps = FakeFollowUpsRepository(people);
        final sample = await seed(
          language,
          people,
          TourSampleRepositories(
            circles: circles,
            people: people,
            facts: facts,
            dates: dates,
            interactions: interactions,
            followUps: followUps,
          ),
        );
        await pumpCirclesApp(
          tester,
          settings: FakeSettingsRepository()..language = language,
          people: people,
          circles: circles,
          facts: facts,
          dates: dates,
          interactions: interactions,
          followUps: followUps,
          now: now,
          initialLocation: RoutePaths.reachOut,
        );
        await settleAsync(tester);

        final person = '${RoutePaths.people}/${sample.featuredPersonId}';
        const s = RoutePaths.settings;
        final pages = [
          RoutePaths.reachOut,
          '${RoutePaths.upcoming}/${RoutePaths.weeklyPlan}',
          RoutePaths.people,
          person,
          '$person/${RoutePaths.personEdit}',
          '$person/${RoutePaths.personTimeline}',
          RoutePaths.upcoming,
          s,
          '$s/${RoutePaths.circles}',
          '$s/${RoutePaths.contactGoals}',
          '$s/${RoutePaths.reminderSettings}',
          '$s/${RoutePaths.myCards}',
          '$s/${RoutePaths.security}',
          '$s/${RoutePaths.backup}',
          '$s/${RoutePaths.language}',
          '$s/${RoutePaths.phoneRegion}',
        ];
        final failures = <String>[];
        for (final page in pages) {
          GoRouter.of(tester.element(find.byType(HomeShell))).go(page);
          await tester.pumpAndSettle();
          await settleAsync(tester);
          try {
            await expectMeetsA11yGuidelines(tester);
          } on TestFailure catch (e) {
            failures.add('$page: ${e.message}');
          }
        }
        expect(failures, isEmpty, reason: failures.join('\n\n'));
      });
    }
  }
}
