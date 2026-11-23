import 'package:circles/app/home_shell.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/circles/presentation/circles_screen.dart';
import 'package:circles/features/people/presentation/people_screen.dart';
import 'package:circles/features/settings/presentation/settings_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

/// Tabs appear when their milestone ships (ux-flows.md): M1 = People ·
/// Settings. Each tab keeps its own navigation stack.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = GoRouter(
    initialLocation: RoutePaths.people,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.people,
                path: RoutePaths.people,
                builder: (context, state) => const PeopleScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                name: RouteNames.settings,
                path: RoutePaths.settings,
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    name: RouteNames.circles,
                    path: RoutePaths.circles,
                    builder: (context, state) => const CirclesScreen(),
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
