import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/tour/data/tour_sample.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';

/// One stop of the tour: a page and the element on it (by test id) that the
/// spotlight circles (AC2), or no element: a centred card (welcome, the end
/// of the map).
class TourStep {
  const new({
    required this.location,
    required this.target,
    required this.title,
    required this.body,
  });

  final String location;
  final String? target;
  final String title;
  final String body;
}

/// The steps of [parts], in order (F-014 change 1). The last step is Done.
List<TourStep> tourSteps(
  AppLocalizations l10n,
  TourSample s,
  List<TourPart> parts,
) => [for (final p in parts) ...tourPartSteps(l10n, s, p)];

/// One part's steps (spec: "Steps" table of change 1).
List<TourStep> tourPartSteps(
  AppLocalizations l10n,
  TourSample s,
  TourPart part,
) {
  final person = '${RoutePaths.people}/${s.featuredPersonId}';
  TourStep step(String location, String? target, String title, String body) =>
      TourStep(location: location, target: target, title: title, body: body);
  return switch (part) {
    TourPart.welcome => [
      step(
        RoutePaths.reachOut,
        null,
        l10n.tour_welcomeTitle,
        l10n.tour_welcomeBody,
      ),
    ],
    TourPart.map => [
      step(
        RoutePaths.reachOut,
        'tab-reach-out',
        l10n.nav_reachOut,
        l10n.tour_mapReachOutBody,
      ),
      step(
        RoutePaths.reachOut,
        'tab-people',
        l10n.nav_people,
        l10n.tour_mapPeopleBody,
      ),
      step(
        RoutePaths.reachOut,
        'tab-upcoming',
        l10n.nav_upcoming,
        l10n.tour_mapUpcomingBody,
      ),
      step(
        RoutePaths.reachOut,
        'tab-settings',
        l10n.nav_settings,
        l10n.tour_mapSettingsBody,
      ),
      step(
        RoutePaths.reachOut,
        null,
        l10n.tour_mapDoneTitle,
        l10n.tour_mapDoneBody,
      ),
    ],
    TourPart.reachOut => [
      step(
        RoutePaths.reachOut,
        'reach-out-${s.featuredPersonId}',
        l10n.tour_reachOutWhyTitle,
        l10n.tour_reachOutWhyBody,
      ),
      step(
        RoutePaths.reachOut,
        'btn-reach-out-log-${s.featuredPersonId}',
        l10n.tour_reachOutLogTitle,
        l10n.tour_reachOutLogBody,
      ),
      step(
        RoutePaths.reachOut,
        'reach-out-menu-${s.featuredPersonId}',
        l10n.tour_reachOutMoreTitle,
        l10n.tour_reachOutMoreBody,
      ),
    ],
    TourPart.people => [
      step(
        RoutePaths.people,
        'field-people-search',
        l10n.tour_peopleSearchTitle,
        l10n.tour_peopleSearchBody,
      ),
      step(
        RoutePaths.people,
        'circle-filter-${s.goalCircleId}',
        l10n.tour_peopleCirclesTitle,
        l10n.tour_peopleCirclesBody,
      ),
      step(
        RoutePaths.people,
        'btn-add-person',
        l10n.tour_peopleAddTitle,
        l10n.tour_peopleAddBody,
      ),
    ],
    TourPart.person => [
      step(
        person,
        'person-goal',
        l10n.tour_personGoalTitle,
        l10n.tour_personGoalBody,
      ),
      step(
        person,
        'fact-${s.featuredFactId}',
        l10n.tour_personFactsTitle,
        l10n.tour_personFactsBody,
      ),
      step(
        person,
        'btn-add-follow-up',
        l10n.tour_personReconnectTitle,
        l10n.tour_personReconnectBody,
      ),
    ],
    TourPart.upcoming => [
      step(
        RoutePaths.upcoming,
        'upcoming-calendar',
        l10n.tour_upcomingCalendarTitle,
        l10n.tour_upcomingCalendarBody,
      ),
      step(
        RoutePaths.upcoming,
        'btn-upcoming-plan',
        l10n.tour_upcomingPlanTitle,
        l10n.tour_upcomingPlanBody,
      ),
      step(
        RoutePaths.upcoming,
        'btn-upcoming-add',
        l10n.tour_upcomingAddTitle,
        l10n.tour_upcomingAddBody,
      ),
    ],
    TourPart.settings => [
      step(
        RoutePaths.settings,
        'settings-circles',
        l10n.tour_settingsCirclesTitle,
        l10n.tour_settingsCirclesBody,
      ),
      step(
        RoutePaths.settings,
        'settings-goals',
        l10n.tour_settingsGoalsTitle,
        l10n.tour_settingsGoalsBody,
      ),
      step(
        RoutePaths.settings,
        'settings-reminders',
        l10n.tour_settingsRemindersTitle,
        l10n.tour_settingsRemindersBody,
      ),
      step(
        RoutePaths.settings,
        'settings-security',
        l10n.tour_settingsSecurityTitle,
        l10n.tour_settingsSecurityBody,
      ),
      step(
        RoutePaths.settings,
        'settings-backup',
        l10n.tour_settingsBackupTitle,
        l10n.tour_settingsBackupBody,
      ),
      step(
        RoutePaths.settings,
        'settings-tour',
        l10n.tour_settingsTourTitle,
        l10n.tour_settingsTourBody,
      ),
    ],
  };
}
