import 'package:go_router/go_router.dart';
import 'package:kinlines/app/home_shell.dart';
import 'package:kinlines/app/swipe_tabs.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/app_lock/presentation/security_screen.dart';
import 'package:kinlines/features/backup/presentation/backup_screen.dart';
import 'package:kinlines/features/circles/presentation/circles_screen.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/presentation/card_editor_screen.dart';
import 'package:kinlines/features/contact_exchange/presentation/card_screen.dart';
import 'package:kinlines/features/contact_exchange/presentation/my_cards_screen.dart';
import 'package:kinlines/features/contact_exchange/presentation/received_card_screen.dart';
import 'package:kinlines/features/contact_exchange/presentation/scan_card_screen.dart';
import 'package:kinlines/features/contact_exchange/presentation/share_contact_screen.dart';
import 'package:kinlines/features/contacts_import/presentation/import_contacts_screen.dart';
import 'package:kinlines/features/crashes/presentation/crashes_screen.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/goals/presentation/contact_goals_screen.dart';
import 'package:kinlines/features/interactions/presentation/person_picker_screen.dart';
import 'package:kinlines/features/interactions/presentation/timeline_section.dart';
import 'package:kinlines/features/people/presentation/people_screen.dart';
import 'package:kinlines/features/people/presentation/person_form_screen.dart';
import 'package:kinlines/features/people/presentation/person_screen.dart';
import 'package:kinlines/features/reach_out/presentation/reach_out_screen.dart';
import 'package:kinlines/features/reminders/presentation/reminder_settings_screen.dart';
import 'package:kinlines/features/settings/presentation/appearance_screen.dart';
import 'package:kinlines/features/settings/presentation/language_screen.dart';
import 'package:kinlines/features/settings/presentation/phone_region_screen.dart';
import 'package:kinlines/features/settings/presentation/settings_screen.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_screen.dart';
import 'package:kinlines/features/usage/presentation/usage_screen.dart';
import 'package:kinlines/features/weekly_plan/presentation/weekly_plan_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// The app's root navigator, for UI that outlives the screen that started it
/// (e.g. a snackbar action after its page was closed).
@Riverpod(keepAlive: true)
GlobalKey<NavigatorState> rootNavigatorKey(Ref ref) =>
    GlobalKey<NavigatorState>(debugLabel: 'root');

/// Where the app opens: Reach out (F-009). Tests of other tabs override it.
@Riverpod(keepAlive: true)
String initialLocation(Ref ref) => RoutePaths.reachOut;

/// Tabs appear when their milestone ships (ux-flows.md): Reach out (M5) ·
/// People · Upcoming (M2) · Settings. Each tab keeps its own navigation stack.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = GoRouter(
    navigatorKey: ref.watch(rootNavigatorKeyProvider),
    initialLocation: ref.watch(initialLocationProvider),
    routes: [
      // F-024 / ADR-0027: the tabs sit in a pager (swipe between them).
      StatefulShellRoute(
        builder: (context, state, shell) => HomeShell(shell: shell),
        navigatorContainerBuilder: (context, shell, children) =>
            SwipeTabs(shell: shell, children: children),
        branches: [
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                name: RouteNames.reachOut,
                path: RoutePaths.reachOut,
                builder: (context, state) => const ReachOutScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                name: RouteNames.people,
                path: RoutePaths.people,
                builder: (context, state) => const PeopleScreen(),
                routes: [
                  GoRoute(
                    name: RouteNames.personNew,
                    path: RoutePaths.personNew,
                    builder: (context, state) => PersonFormScreen(
                      initialCircleId: state.uri.queryParameters['circleId'],
                    ),
                  ),
                  GoRoute(
                    name: RouteNames.scanCard,
                    path: RoutePaths.scanCard,
                    builder: (context, state) => const ScanCardScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.receivedCard,
                    path: RoutePaths.receivedCard,
                    builder: (context, state) => ReceivedCardScreen(
                      cards: state.extra! as List<SharedCard>,
                    ),
                  ),
                  GoRoute(
                    name: RouteNames.myCard,
                    path: RoutePaths.myCard,
                    builder: (context, state) => const CardScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.importContacts,
                    path: RoutePaths.importContacts,
                    builder: (context, state) => ImportContactsScreen(
                      pickOne: state.uri.queryParameters['pick'] == '1',
                      initialCircleId: state.uri.queryParameters['circleId'],
                    ),
                  ),
                  GoRoute(
                    name: RouteNames.personLog,
                    path: RoutePaths.personLog,
                    builder: (context, state) => PersonPickerScreen(
                      forFollowUp:
                          state.uri.queryParameters['for'] == 'follow-up',
                    ),
                  ),
                  GoRoute(
                    name: RouteNames.person,
                    path: RoutePaths.person,
                    builder: (context, state) => PersonScreen(
                      personId: state.pathParameters['personId']!,
                    ),
                    routes: [
                      GoRoute(
                        name: RouteNames.personTimeline,
                        path: RoutePaths.personTimeline,
                        builder: (context, state) => TimelineScreen(
                          personId: state.pathParameters['personId']!,
                        ),
                      ),
                      GoRoute(
                        name: RouteNames.personEdit,
                        path: RoutePaths.personEdit,
                        builder: (context, state) => PersonFormScreen(
                          personId: state.pathParameters['personId'],
                        ),
                      ),
                      GoRoute(
                        name: RouteNames.personShare,
                        path: RoutePaths.personShare,
                        builder: (context, state) => ShareContactScreen(
                          personId: state.pathParameters['personId']!,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                name: RouteNames.upcoming,
                path: RoutePaths.upcoming,
                builder: (context, state) => const UpcomingScreen(),
                // F-021: planning lives on Upcoming ("plan ahead").
                routes: [
                  GoRoute(
                    name: RouteNames.weeklyPlan,
                    path: RoutePaths.weeklyPlan,
                    builder: (context, state) => const WeeklyPlanScreen(),
                  ),
                  // "+" → pick someone → reconnect, on the calendar's day.
                  GoRoute(
                    name: RouteNames.upcomingAdd,
                    path: RoutePaths.upcomingAdd,
                    // ?what= a date kind's key (else a reconnect) &day=.
                    builder: (context, state) {
                      final what = state.uri.queryParameters['what'];
                      return PersonPickerScreen(
                        forFollowUp: what == null,
                        dateKind: what == null ? null : DateKind.fromKey(what),
                        initialDay: parseDayParam(
                          state.uri.queryParameters['day'],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            preload: true,
            routes: [
              GoRoute(
                name: RouteNames.settings,
                path: RoutePaths.settings,
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    name: RouteNames.myCards,
                    path: RoutePaths.myCards,
                    builder: (context, state) => const MyCardsScreen(),
                    routes: [
                      GoRoute(
                        name: RouteNames.cardNew,
                        path: RoutePaths.cardNew,
                        builder: (context, state) => const CardEditorScreen(),
                      ),
                      GoRoute(
                        name: RouteNames.card,
                        path: RoutePaths.card,
                        builder: (context, state) =>
                            CardScreen(cardId: state.pathParameters['cardId']),
                        routes: [
                          GoRoute(
                            name: RouteNames.cardEdit,
                            path: RoutePaths.cardEdit,
                            builder: (context, state) => CardEditorScreen(
                              cardId: state.pathParameters['cardId'],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  GoRoute(
                    name: RouteNames.circles,
                    path: RoutePaths.circles,
                    builder: (context, state) => const CirclesScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.contactGoals,
                    path: RoutePaths.contactGoals,
                    builder: (context, state) => const ContactGoalsScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.backup,
                    path: RoutePaths.backup,
                    builder: (context, state) => const BackupScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.usage,
                    path: RoutePaths.usage,
                    builder: (context, state) => const UsageScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.crashes,
                    path: RoutePaths.crashes,
                    builder: (context, state) => const CrashesScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.security,
                    path: RoutePaths.security,
                    builder: (context, state) => const SecurityScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.language,
                    path: RoutePaths.language,
                    builder: (context, state) => const LanguageScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.appearance,
                    path: RoutePaths.appearance,
                    builder: (context, state) => const AppearanceScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.phoneRegion,
                    path: RoutePaths.phoneRegion,
                    builder: (context, state) => const PhoneRegionScreen(),
                  ),
                  GoRoute(
                    name: RouteNames.reminderSettings,
                    path: RoutePaths.reminderSettings,
                    builder: (context, state) => const ReminderSettingsScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
