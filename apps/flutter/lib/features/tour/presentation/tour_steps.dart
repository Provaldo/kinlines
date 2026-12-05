import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/tour/data/tour_sample.dart';

/// One stop of the tour: a page and the element on it (by test id) that the
/// spotlight circles (AC2).
class TourStep {
  const new({
    required this.location,
    required this.target,
    required this.title,
    required this.body,
  });

  final String location;
  final String target;
  final String title;
  final String body;
}

/// The tour, in order (F-014 Scope). The last step is Done.
List<TourStep> tourSteps(AppLocalizations l10n, TourSample s) {
  final person = '${RoutePaths.people}/${s.featuredPersonId}';
  const goals = '${RoutePaths.settings}/${RoutePaths.contactGoals}';
  return [
    TourStep(
      location: RoutePaths.reachOut,
      target: 'reach-out-${s.featuredPersonId}',
      title: l10n.tour_reachOutTitle,
      body: l10n.tour_reachOutBody,
    ),
    TourStep(
      location: RoutePaths.reachOut,
      target: 'btn-reach-out-log-${s.featuredPersonId}',
      title: l10n.tour_logTitle,
      body: l10n.tour_logBody,
    ),
    TourStep(
      location: RoutePaths.people,
      target: 'field-people-search',
      title: l10n.tour_searchTitle,
      body: l10n.tour_searchBody,
    ),
    TourStep(
      location: RoutePaths.people,
      target: 'circle-filter-${s.goalCircleId}',
      title: l10n.tour_circlesTitle,
      body: l10n.tour_circlesBody,
    ),
    TourStep(
      location: RoutePaths.people,
      target: 'btn-add-person',
      title: l10n.tour_addTitle,
      body: l10n.tour_addBody,
    ),
    TourStep(
      location: person,
      target: 'person-goal',
      title: l10n.tour_personGoalTitle,
      body: l10n.tour_personGoalBody,
    ),
    TourStep(
      location: person,
      target: 'fact-${s.featuredFactId}',
      title: l10n.tour_factsTitle,
      body: l10n.tour_factsBody,
    ),
    TourStep(
      location: RoutePaths.upcoming,
      target: 'upcoming-content', // F-021: calendar or list
      title: l10n.tour_upcomingTitle,
      body: l10n.tour_upcomingBody,
    ),
    TourStep(
      location: RoutePaths.settings,
      target: 'settings-goals',
      title: l10n.tour_goalsRowTitle,
      body: l10n.tour_goalsRowBody,
    ),
    TourStep(
      location: goals,
      target: 'goal-circle-${s.goalCircleId}',
      title: l10n.tour_goalsTitle,
      body: l10n.tour_goalsBody,
    ),
    TourStep(
      location: RoutePaths.settings,
      target: 'settings-reminders',
      title: l10n.tour_remindersTitle,
      body: l10n.tour_remindersBody,
    ),
    TourStep(
      location: RoutePaths.settings,
      target: 'settings-tour',
      title: l10n.tour_doneTitle,
      body: l10n.tour_doneBody,
    ),
  ];
}
