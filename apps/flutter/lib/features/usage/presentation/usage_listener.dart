import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:material_ui/material_ui.dart';

/// The tab each path belongs to (its first segment).
const Map<String, UsageKey> _tabs = {
  RoutePaths.reachOut: UsageKey.tabReachOut,
  RoutePaths.people: UsageKey.tabPeople,
  RoutePaths.upcoming: UsageKey.tabUpcoming,
  RoutePaths.settings: UsageKey.tabSettings,
};

/// Screens on the fixed list (BR-USAGE-01), by route name.
const Map<String, UsageKey> _screens = {
  RouteNames.person: UsageKey.personOpened,
  RouteNames.personTimeline: UsageKey.timelineOpened,
  RouteNames.weeklyPlan: UsageKey.weeklyPlanOpened,
  RouteNames.myCard: UsageKey.myCardOpened,
  RouteNames.myCards: UsageKey.myCardOpened,
  RouteNames.backup: UsageKey.backupOpened,
  RouteNames.personShare: UsageKey.personShared,
};

/// F-017: counts the app coming to the foreground (BR-USAGE-02), each change
/// of tab, and each opening of a screen on the fixed list. Wraps the home
/// shell, so it runs only once the app is unlocked.
class UsageListener extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<UsageListener> createState() => _UsageListenerState();
}

class _UsageListenerState extends ConsumerState<UsageListener> {
  late final AppLifecycleListener _lifecycle;
  GoRouter? _router;
  UsageKey? _tab;
  String? _screen;

  @override
  void initState() {
    super.initState();
    ref.countUsage(UsageKey.appOpened);
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.countUsage(UsageKey.appOpened),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (router == _router) return;
    _router?.routerDelegate.removeListener(_routeChanged);
    _router = router..routerDelegate.addListener(_routeChanged);
    _routeChanged();
  }

  void _routeChanged() {
    final config = _router?.routerDelegate.currentConfiguration;
    if (config == null || config.isEmpty) return;
    final tab = _tabs['/${config.uri.pathSegments.firstOrNull ?? ''}'];
    if (tab != null && tab != _tab) ref.countUsage(tab);
    _tab = tab;
    final name = config.last.route.name;
    final screen = _screens[name];
    if (screen != null && name != _screen) ref.countUsage(screen);
    _screen = name;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router?.routerDelegate.removeListener(_routeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
