import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/features/app_lock/presentation/app_lock_controller.dart';
import 'package:kinlines/features/app_lock/presentation/lock_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Puts the lock screen over the app (F-012, ADR-0020). Sits in
/// `MaterialApp.router`'s builder, above the router:
/// - before the first unlock the app itself isn't built at all (AC3);
/// - later locks hide it offstage, so screens and half-filled forms survive;
/// - notifications and opened files navigate underneath and show after the
///   unlock (AC11).
class AppLockGate extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  late final AppLifecycleListener _lifecycle;
  final _lockNavigator = GlobalKey<NavigatorState>(debugLabel: 'lock');
  var _everUnlocked = false;

  @override
  void initState() {
    super.initState();
    // Registered before the router exists, so it sees Android back first.
    WidgetsBinding.instance.addObserver(this);
    // hidden / shown, not inactive: the notification shade, system dialogs
    // and the biometric prompt don't count as leaving (BR-LOCK-02).
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(appLockProvider.notifier).appLeft(),
      onShow: () => ref.read(appLockProvider.notifier).appReturned(),
    );
  }

  /// While locked, back closes a dialog on the lock screen; otherwise it
  /// falls through (the app's dispatcher then leaves the app).
  @override
  Future<bool> didPopRoute() async {
    if (ref.read(appLockProvider).phase == LockPhase.unlocked) return false;
    final nav = _lockNavigator.currentState;
    if (nav != null && nav.canPop()) {
      nav.pop();
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appLockProvider.select((s) => s.phase), (_, phase) {
      // Close the keyboard of a field under the lock.
      if (phase == LockPhase.locked) {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
    final phase = ref.watch(appLockProvider.select((s) => s.phase));
    if (phase == LockPhase.unlocked) _everUnlocked = true;
    final locked = phase != LockPhase.unlocked;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_everUnlocked)
          Offstage(
            offstage: locked,
            child: TickerMode(enabled: !locked, child: widget.child),
          ),
        if (phase == LockPhase.starting)
          ColoredBox(color: context.tokens.colors.background)
        else if (locked)
          // Own navigator: dialogs and tooltips need an Overlay.
          Navigator(
            key: _lockNavigator,
            onGenerateRoute: (_) =>
                MaterialPageRoute<void>(builder: (_) => const LockScreen()),
          ),
      ],
    );
  }
}
