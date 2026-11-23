import 'package:circles/core/router/route_names.dart';
import 'package:circles/features/reach_out/presentation/reach_out_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        name: RouteNames.home,
        path: RoutePaths.home,
        builder: (context, state) => const ReachOutScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}
