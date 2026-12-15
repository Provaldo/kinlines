import 'dart:async';
import 'dart:math' as math;

import 'package:kinlines/core/design_system/components/app_button.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom padding for a bottom sheet's content: above the keyboard when it's
/// open, otherwise above the system navigation bar (edge-to-edge since
/// Android 15; `useSafeArea` leaves the bottom to the sheet). Phone check
/// 2026-12-01: Save sat under the navigation buttons.
EdgeInsets sheetInsets(BuildContext context) => EdgeInsets.only(
  bottom: math.max(
    MediaQuery.viewInsetsOf(context).bottom,
    MediaQuery.viewPaddingOf(context).bottom,
  ),
);

/// "Discard changes?": true when the user chose Discard.
Future<bool> askDiscardChanges(BuildContext context) async {
  final l10n = context.l10n;
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(l10n.form_discardTitle),
      // Owner, 2026-12-13: side by side, sharing the width; a long label
      // (Greek "Keep editing") wraps instead of stacking the buttons.
      actions: [
        Row(
          children: [
            Expanded(
              child: AppButton(
                testId: 'btn-keep-editing',
                label: l10n.form_keepEditing,
                variant: AppButtonVariant.text,
                dense: true,
                expand: true,
                onPressed: () => Navigator.of(dialog).pop(false),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                testId: 'btn-discard',
                label: l10n.form_discard,
                variant: AppButtonVariant.destructive,
                dense: true,
                expand: true,
                onPressed: () => Navigator.of(dialog).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return discard ?? false;
}

/// A modal bottom sheet that can be swiped down like any other, but whose
/// swipe goes through the route's `PopScope`: a sheet holding input can ask
/// "Discard changes?" ([askDiscardChanges]) before closing. Flutter's own
/// swipe pops directly and skips it (owner, phone check 2026-12-01).
Future<T?> showGuardedSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final controller = BottomSheet.createAnimationController(navigator);
  try {
    return await showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      enableDrag: false, // [_GuardedDrag] drags instead
      showDragHandle: false,
      transitionAnimationController: controller,
      builder: (sheet) =>
          _GuardedDrag(controller: controller, child: builder(sheet)),
    );
  } finally {
    // The closing animation still runs after the result arrives.
    if (controller.isDismissed) {
      controller.dispose();
    } else {
      void done(AnimationStatus s) {
        if (s.isDismissed) controller.dispose();
      }

      controller.addStatusListener(done);
    }
  }
}

class _GuardedDrag extends StatelessWidget {
  const new({required this.controller, required this.child});

  final AnimationController controller;
  final Widget child;

  /// Same feel as Flutter's sheet: a fast fling or past halfway closes.
  static const _flingVelocity = 700.0;
  static const _closeBelow = 0.5;

  void _drag(BuildContext context, DragUpdateDetails d) {
    final height = context.size?.height ?? 1;
    controller.value -= (d.primaryDelta ?? 0) / height;
  }

  void _end(BuildContext context, DragEndDetails d) {
    final closing =
        (d.primaryVelocity ?? 0) > _flingVelocity ||
        controller.value < _closeBelow;
    final route = ModalRoute.of(context);
    if (closing && route?.popDisposition == RoutePopDisposition.pop) {
      Navigator.of(context).pop();
      return;
    }
    controller.forward();
    // Blocked by PopScope: this asks "Discard changes?".
    if (closing) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final sheetTheme = Theme.of(context).bottomSheetTheme;
    final handleColor =
        sheetTheme.dragHandleColor ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (d) => _drag(context, d),
      onVerticalDragEnd: (d) => _end(context, d),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The look of Flutter's drag handle (32 × 4 in a touch target).
          SizedBox(
            height: AppSizes.touchTarget,
            child: Center(
              child: Container(
                key: const Key('sheet-drag-handle'),
                width: AppSizes.avatarSm,
                height: AppSpacing.xs,
                decoration: BoxDecoration(
                  color: handleColor,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            ),
          ),
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// Asks "Discard changes?" before an editor closes with changes (back, a tap
/// outside, or a swipe in a [showGuardedSheet]). [values] is a snapshot of
/// what the user can edit (a record); it's compared with its first value.
/// [listenable] rebuilds on typing (text controllers).
class UnsavedChangesGuard extends StatefulWidget {
  const new({
    required this.values,
    required this.child,
    this.listenable,
    this.startChanged = false,
    super.key,
  });

  final Object? Function() values;
  final Listenable? listenable;

  /// Treat as changed from the start (e.g. a log offered by "Log this?").
  final bool startChanged;
  final Widget child;

  @override
  State<UnsavedChangesGuard> createState() => _UnsavedChangesGuardState();
}

class _UnsavedChangesGuardState extends State<UnsavedChangesGuard> {
  late final Object? _initial = widget.values();

  bool get _changed => widget.startChanged || widget.values() != _initial;

  Future<void> _confirm() async {
    if (await askDiscardChanges(context) && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.listenable ?? Listenable.merge(const []),
    builder: (context, child) => PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirm());
      },
      child: child!,
    ),
    child: widget.child,
  );
}
