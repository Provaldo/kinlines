import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:material_ui/material_ui.dart';

/// F-024 / ADR-0027: the tabs' navigators side by side in a pager, so a
/// sideways swipe on a tab's main page moves to the next tab and the page
/// follows the finger. Used as the shell route's `navigatorContainerBuilder`.
///
/// `shell.goBranch` stays the one way to switch tabs: a completed swipe calls
/// it (so usage counts and tour parts work as for a tap), and a tap or any
/// other navigation jumps the pager without sliding.
class SwipeTabs extends ConsumerStatefulWidget {
  const new({required this.shell, required this.children, super.key});

  final StatefulNavigationShell shell;

  /// go_router's branch navigators, already kept alive in a pager.
  final List<Widget> children;

  /// The tabs' main pages: only there does a swipe switch tabs.
  static const Set<String> _tabRoots = {
    RoutePaths.reachOut,
    RoutePaths.people,
    RoutePaths.upcoming,
    RoutePaths.settings,
  };

  @override
  ConsumerState<SwipeTabs> createState() => _SwipeTabsState();
}

class _SwipeTabsState extends ConsumerState<SwipeTabs> {
  late final _pages = PageController(initialPage: widget.shell.currentIndex);

  /// True from a finger's drag until the pager rests on a page: then the
  /// tabs on screen beside the current one may animate too, and the pager
  /// may move.
  var _moving = false;

  /// True while the finger is down and dragging; false once it lifted and
  /// the page slides on by itself.
  var _dragging = false;

  /// The tab a swipe switched to, until the shell shows it: that change is
  /// ours, so the pager carries on sliding (no jump).
  int? _swipedIndex;

  /// True while the pager follows a tap or other navigation.
  var _jumping = false;

  int get _current => widget.shell.currentIndex;

  @override
  void didUpdateWidget(SwipeTabs old) {
    super.didUpdateWidget(old);
    final changed = _current != old.shell.currentIndex;
    if (!changed || !_pages.hasClients) return;
    if (_current == _swipedIndex) {
      // Our own swipe: the page is already on its way there.
      _swipedIndex = null;
      return;
    }
    // A tap on the bar (or a link): show the tab at once, no slide through
    // the tabs in between (AC11). It wins over a swipe in progress.
    _jump();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    // Only the pager's own scrolling: the pages' lists sit deeper.
    if (n.depth != 0 || n.metrics.axis != Axis.horizontal || _jumping) {
      return false;
    }
    if (n is ScrollStartNotification && n.dragDetails != null) {
      // A finger on a tab's main page (or catching a sliding one): the page
      // follows it.
      _dragging = true;
      if (!_moving) setState(() => _moving = true);
    } else if (!_moving) {
      // Not a swipe: "reveal this" (Scrollable.ensureVisible, a text
      // field's caret, a screen reader's focus) scrolls every scrollable
      // above a widget, the pager too. Undo it before the frame is drawn,
      // or it would land between tabs or switch them (ISSUE-023).
      _snapBack();
    } else if (n is ScrollUpdateNotification && n.dragDetails != null) {
      _dragging = true;
    } else if (n is ScrollUpdateNotification && _dragging) {
      // The finger lifted and the page slides on: it heads for the page in
      // the direction it moves. Switch now, so the bar follows at once and
      // the next swipe can start right away.
      _dragging = false;
      final page = _pages.page;
      final delta = n.scrollDelta ?? 0;
      if (page != null && delta != 0) {
        final target = delta > 0 ? page.ceil() : page.floor();
        _swipedTo(target.clamp(0, widget.children.length - 1));
      }
    } else if (n is ScrollEndNotification) {
      _dragging = false;
      final page = _pages.page;
      if (page == null || (page - page.round()).abs() > 0.001) {
        // Caught mid-slide by a finger: more is coming.
        return false;
      }
      setState(() => _moving = false);
      // Released exactly on a page, with no slide after it.
      _swipedTo(page.round());
    }
    return false;
  }

  void _jump() {
    _jumping = true;
    _pages.jumpToPage(_current);
    _jumping = false;
    _dragging = false;
    if (_moving) setState(() => _moving = false);
  }

  var _snapBackScheduled = false;

  void _snapBack() {
    if (_snapBackScheduled) return;
    _snapBackScheduled = true;
    scheduleMicrotask(() {
      _snapBackScheduled = false;
      if (!mounted || !_pages.hasClients) return;
      if (_pages.page == _current.toDouble()) return;
      _jump();
    });
  }

  /// Same as tapping that tab (HomeShell), plus the swipe count (AC13).
  /// A swipe that ends on the tab it started from changes nothing.
  void _swipedTo(int index) {
    if (index == (_swipedIndex ?? _current)) return;
    _swipedIndex = index;
    ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar(); // AC9
    FocusManager.instance.primaryFocus?.unfocus(); // AC10
    ref.countUsage(UsageKey.tabSwiped);
    widget.shell.goBranch(index);
  }

  @override
  Widget build(BuildContext context) {
    // Pushed pages keep the tab's uri; matchedLocation is the top page's.
    final atRoot = SwipeTabs._tabRoots.contains(
      GoRouter.of(context).state.matchedLocation,
    );
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: PageView(
        key: const Key('swipe-tabs'),
        controller: _pages,
        // AC5: an opened page on top doesn't swipe. Never changed mid-slide
        // (a swipe can land on a tab showing an opened page).
        physics: atRoot || _moving
            ? null
            : const NeverScrollableScrollPhysics(),
        children: [
          for (final (i, child) in widget.children.indexed)
            TickerMode(enabled: i == _current || _moving, child: child),
        ],
      ),
    );
  }
}
