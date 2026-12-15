import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/circles/data/circles_providers.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/facts/presentation/facts_controller.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/tour/data/tour_platform.dart';
import 'package:kinlines/features/tour/data/tour_providers.dart';
import 'package:kinlines/features/tour/data/tour_sample.dart';
import 'package:kinlines/features/tour/presentation/tour_controller.dart';
import 'package:kinlines/features/tour/presentation/tour_overlay.dart';
import 'package:kinlines/features/tour/presentation/tour_steps.dart';
import 'package:kinlines/features/tour/presentation/tour_target.dart';
import 'package:material_ui/material_ui.dart';

/// Runs the onboarding tour over the app (F-014, ADR-0022). Sits in
/// `MaterialApp.router`'s builder, under the app lock:
/// - while the tour runs, the real app is kept offstage (its pages and data
///   are untouched) and the tour shows the **same pages** in a sandbox: a
///   provider container of its own on an in-memory database with sample
///   people (BR-TOUR-02);
/// - the tour pages can't be tapped, focused or read by a screen reader;
///   only the tip's Next / Skip respond (AC2);
/// - Android back = Skip, with the same confirmation (BR-TOUR-03).
class TourGate extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<TourGate> createState() => _TourGateState();
}

class _TourSession {
  new({
    required this.container,
    required this.router,
    required this.steps,
    required this.close,
  });

  final ProviderContainer container;
  final GoRouter router;
  final List<TourStep> steps;
  final Future<void> Function() close;
}

class _TourGateState extends ConsumerState<TourGate>
    with WidgetsBindingObserver {
  final GlobalKey _stack = GlobalKey(debugLabel: 'tour-stack');
  final GlobalKey _pages = GlobalKey(debugLabel: 'tour-pages');
  _TourSession? _session;
  var _opening = false;
  var _index = 0;
  _Spot _hole = const _Spot.none();
  var _confirmingSkip = false;

  /// Bumped on every step change, so a slower earlier search gives up.
  var _search = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
      ..addObserver(this)
      // The app starts covered (checking the setting): claim back right away.
      ..addPostFrameCallback((_) => _reportBack());
    _appRouter = ref.read(appRouterProvider)
      ..routerDelegate.addListener(_onAppRoute);
  }

  @override
  void dispose() {
    _appRouter.routerDelegate.removeListener(_onAppRoute);
    WidgetsBinding.instance.removeObserver(this);
    final s = _session;
    if (s != null) unawaited(_dispose(s));
    super.dispose();
  }

  /// The real app's router: its page decides which part starts (AC9).
  late final GoRouter _appRouter;

  /// The real app's last page, so a part starts on a change of page only.
  String? _appPath;

  /// The top page's path, pushed pages included (a person page is pushed
  /// on People: the configuration's uri stays `/people`).
  String? get _currentAppPath =>
      _appRouter.routerDelegate.currentConfiguration.isEmpty
      ? null
      : _appRouter.state.matchedLocation;

  /// BR-TOUR-01: a page of the real app opened; its part starts the first
  /// time. Sheets and dialogs don't change the path, so they don't count.
  void _onAppRoute() {
    final path = _currentAppPath;
    if (path == null || path == _appPath) return;
    _appPath = path;
    // Never change providers while the router builds.
    scheduleMicrotask(() {
      if (mounted) ref.read(tourProvider.notifier).pageOpened(path);
    });
  }

  /// What the real app last said about back (its navigators' notifications).
  var _appCanPop = false;

  /// Android 14+ only sends back to Flutter when Flutter says it can handle
  /// it (predictive back); otherwise the system closes the app. While the
  /// tour runs the gate always handles back (BR-TOUR-03); afterwards the real
  /// app's last answer applies again.
  void _reportBack() {
    if (!mounted) return;
    final touring = ref.read(tourProvider).covers;
    NavigationNotification(canHandlePop: touring || _appCanPop)
        .dispatch(context);
  }

  /// BR-TOUR-03: back asks to skip; back again (or Continue) returns.
  @override
  Future<bool> didPopRoute() async {
    if (_session == null) return false;
    // The lock screen is on top: it handles back itself.
    if (ref.read(appLockProvider).phase != LockPhase.unlocked) return false;
    setState(() => _confirmingSkip = !_confirmingSkip);
    return true;
  }

  /// The engine ignores back reports before the app is running; repeat it.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reportBack();
  }

  /// Rotation, split screen, text size: the target moved.
  @override
  void didChangeMetrics() {
    if (_session != null) unawaited(_locate(navigate: false));
  }

  Future<void> _open() async {
    if (_session != null || _opening) return;
    _opening = true;
    final l10n = context.l10n;
    final makeData = ref.read(tourDataProvider);
    final clock = ref.read(clockProvider);
    ProviderContainer? container;
    TourData? data;
    try {
      data = await makeData();
      container = ProviderContainer(
        overrides: [
          ...tourPlatformOverrides(),
          ...data.overrides,
          flavorProvider.overrideWithValue(ref.read(flavorProvider)),
          clockProvider.overrideWithValue(clock),
        ],
      );
      final sample = await seedTourSample(
        TourSampleRepositories(
          circles: container.read(circlesRepositoryProvider),
          people: container.read(peopleRepositoryProvider),
          facts: container.read(factsRepositoryProvider),
          dates: container.read(datesRepositoryProvider),
          interactions: container.read(interactionsRepositoryProvider),
          followUps: container.read(followUpsRepositoryProvider),
        ),
        texts: _sampleTexts(l10n),
        now: clock.now(),
      );
      final session = _TourSession(
        container: container,
        router: container.read(appRouterProvider),
        steps: tourSteps(l10n, sample, ref.read(tourProvider).parts),
        close: data.close,
      );
      if (!mounted || ref.read(tourProvider).phase != TourPhase.running) {
        await _dispose(session);
        return;
      }
      setState(() {
        _session = session;
        _index = 0;
        _hole = const _Spot.none();
        _confirmingSkip = false;
      });
      await _locate();
    } on Object catch (e, s) {
      // Never trap the user in a tour that can't show.
      AppLogger.error('tour: could not start', error: e, stackTrace: s);
      container?.dispose();
      await data?.close();
      if (mounted) await ref.read(tourProvider.notifier).finish();
    } finally {
      _opening = false;
    }
  }

  void _close() {
    final s = _session;
    if (s == null) return;
    setState(() {
      _session = null;
      _confirmingSkip = false;
    });
    // After the frame that removes the tour pages.
    WidgetsBinding.instance.addPostFrameCallback((_) => _dispose(s));
  }

  Future<void> _dispose(_TourSession s) async {
    s.container.dispose();
    await s.close();
  }

  /// Opens the step's page and waits until its target is laid out and still
  /// (page transitions, data loading); then spotlights it. Without a target
  /// after ~1.5 s the tip shows in the middle (never stuck).
  Future<void> _locate({bool navigate = true}) async {
    final s = _session;
    if (s == null) return;
    final search = ++_search;
    final step = s.steps[_index];
    if (navigate) {
      setState(() => _hole = const _Spot.none());
      if (s.router.routerDelegate.currentConfiguration.uri.toString() !=
          step.location) {
        s.router.go(step.location);
      }
    }
    Rect? last;
    Rect? found;
    var scrolled = false;
    for (var frame = 0; frame < 90; frame++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || search != _search) return;
      final pages = _pages.currentContext;
      final stack = _stack.currentContext?.findRenderObject();
      if (pages == null || !pages.mounted || stack is! RenderBox) continue;
      final id = step.target;
      if (id == null) {
        // A centred card: once the page is there.
        if (frame < 2) continue;
        break;
      }
      final target = findTourTarget(pages, id);
      if (target == null || !target.mounted) continue;
      if (!scrolled) {
        scrolled = true;
        unawaited(
          Scrollable.ensureVisible(target, alignment: 0.3).catchError((_) {}),
        );
        continue;
      }
      final rect = tourTargetRect(target, stack);
      if (rect != null && rect == last) {
        found = rect;
        break;
      }
      last = rect;
    }
    if (!mounted || search != _search) return;
    setState(() => _hole = _Spot(found));
  }

  void _next() {
    final s = _session;
    if (s == null) return;
    if (_index == s.steps.length - 1) {
      unawaited(ref.read(tourProvider.notifier).finish());
      return;
    }
    setState(() => _index++);
    unawaited(_locate());
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tourProvider, (previous, next) {
      if (next.phase == TourPhase.off) {
        _close();
        // The setting was read: the page the app opened on counts as opened
        // (its part starts at the next app start after the map, not right
        // after it, AC8).
        if (previous?.phase == TourPhase.checking) {
          _appPath = null;
          _onAppRoute();
        } else {
          _appPath = _currentAppPath;
        }
      }
      if (previous?.covers != next.covers) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _reportBack());
      }
    });
    final phase = ref.watch(tourProvider).phase;
    if (phase == TourPhase.running && _session == null && !_opening) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_open());
      });
    }
    final touring = phase != TourPhase.off;
    final s = _session;

    return Stack(
      key: _stack,
      fit: StackFit.expand,
      children: [
        NotificationListener<NavigationNotification>(
          onNotification: (n) {
            _appCanPop = n.canHandlePop;
            // While touring, the gate decides (see [_reportBack]).
            return ref.read(tourProvider).covers;
          },
          child: Offstage(
            offstage: touring,
            child: TickerMode(enabled: !touring, child: widget.child),
          ),
        ),
        if (touring && s == null)
          ColoredBox(color: context.tokens.colors.background),
        if (s != null) ...[
          // BR-TOUR-02: the tour's pages, on the sandbox's providers.
          // The tour's own navigators never decide what back does.
          NotificationListener<NavigationNotification>(
            onNotification: (_) => true,
            child: UncontrolledProviderScope(
              container: s.container,
              child: ExcludeFocus(
                child: ExcludeSemantics(
                  child: AbsorbPointer(
                    child: KeyedSubtree(
                      key: _pages,
                      // No back button dispatcher: back is the gate's (Skip).
                      child: Router<Object>(
                        routerDelegate: s.router.routerDelegate,
                        routeInformationParser: s.router.routeInformationParser,
                        routeInformationProvider:
                            s.router.routeInformationProvider,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          BlockSemantics(
            child: TourOverlay(
              step: s.steps[_index],
              index: _index,
              count: s.steps.length,
              hole: _hole.rect,
              located: _hole.located,
              confirmingSkip: _confirmingSkip,
              onNext: _next,
              onSkip: () => setState(() => _confirmingSkip = true),
              onContinue: () => setState(() => _confirmingSkip = false),
              onConfirmSkip: () =>
                  unawaited(ref.read(tourProvider.notifier).finish()),
            ),
          ),
        ],
      ],
    );
  }
}

/// Where the spotlight is: not located yet, or located (with a target rect,
/// or none when the target wasn't found).
class _Spot {
  const new(this.rect) : located = true;

  const new none() : rect = null, located = false;

  final Rect? rect;
  final bool located;
}

TourSampleTexts _sampleTexts(AppLocalizations l10n) => TourSampleTexts(
  annaFirstName: l10n.tour_sampleAnnaFirstName,
  annaLastName: l10n.tour_sampleAnnaLastName,
  annaLike: l10n.tour_sampleAnnaLike,
  annaJob: l10n.tour_sampleAnnaJob,
  annaFollowUp: l10n.tour_sampleAnnaFollowUp,
  mariaFirstName: l10n.tour_sampleMariaFirstName,
  mariaNickname: l10n.tour_sampleMariaNickname,
  nikosFirstName: l10n.tour_sampleNikosFirstName,
  leoFirstName: l10n.tour_sampleLeoFirstName,
  leoLastName: l10n.tour_sampleLeoLastName,
  leoMetWhere: l10n.tour_sampleLeoMetWhere,
);
