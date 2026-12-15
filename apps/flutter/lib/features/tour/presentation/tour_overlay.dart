import 'dart:math' as math;

import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/tour/presentation/tour_steps.dart';
import 'package:material_ui/material_ui.dart';

/// The tour's top layer (F-014 UX): the page dimmed except a spotlight around
/// [hole], a tip next to it with Next / Skip, and the Skip confirmation.
/// Nothing under it can be tapped (the gate also blocks the page itself).
class TourOverlay extends StatelessWidget {
  const new({
    required this.step,
    required this.index,
    required this.count,
    required this.hole,
    required this.located,
    required this.confirmingSkip,
    required this.onNext,
    required this.onSkip,
    required this.onContinue,
    required this.onConfirmSkip,
    super.key,
  });

  final TourStep step;
  final int index;
  final int count;

  /// The target's bounds; null while moving or if it isn't on the page.
  final Rect? hole;

  /// False while the next page opens: only the dimmed page shows.
  final bool located;
  final bool confirmingSkip;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  final VoidCallback onContinue;
  final VoidCallback onConfirmSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.tokens.colors;
    final screen = Offset.zero & MediaQuery.sizeOf(context);
    final spotlight = hole == null
        ? null
        : spotlightShape(hole!, within: screen);
    final below = spotlight == null || spotlight.center.dy < _midY(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Stack(
      fit: StackFit.expand,
      children: [
        // Taps on the dimmed page do nothing.
        const ModalBarrier(dismissible: false),
        CustomPaint(
          painter: _SpotlightPainter(
            hole: located ? spotlight : null,
            scrim: colors.tourScrim,
            ring: colors.primary,
          ),
        ),
        AnimatedOpacity(
          opacity: located ? 1 : 0,
          duration: reduceMotion ? Duration.zero : AppDurations.fast,
          child: located
              ? CustomMultiChildLayout(
                  delegate: _TipLayout(
                    hole: spotlight,
                    below: below,
                    safe: MediaQuery.paddingOf(context),
                  ),
                  children: [
                    if (spotlight != null)
                      LayoutId(
                        id: _Slot.arrow,
                        child: CustomPaint(
                          // Only there when the target was found (tests).
                          key: const Key('tour-arrow'),
                          size: const Size(
                            AppSizes.tourArrow * 2,
                            AppSizes.tourArrow,
                          ),
                          painter: _ArrowPainter(
                            color: colors.surfaceRaised,
                            up: below,
                          ),
                        ),
                      ),
                    LayoutId(
                      id: _Slot.tip,
                      child: _Tip(
                        step: step,
                        index: index,
                        count: count,
                        onNext: onNext,
                        onSkip: onSkip,
                      ),
                    ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
        if (confirmingSkip) ...[
          ModalBarrier(dismissible: false, color: colors.tourScrim),
          _SkipDialog(onContinue: onContinue, onSkip: onConfirmSkip),
        ],
      ],
    );
  }

  static double _midY(BuildContext context) =>
      MediaQuery.sizeOf(context).height / 2;
}

/// The lit area around a target: a circle for small, squarish targets
/// (buttons), a rounded rectangle otherwise. Never fully transparent edges:
/// a little room around the target.
@visibleForTesting
RRect spotlightShape(Rect target, {Rect? within}) {
  final ratio = target.width / math.max(target.height, 1);
  if (ratio > 0.7 &&
      ratio < 1.4 &&
      target.longestSide <= AppSizes.touchTarget * 2) {
    final radius = target.longestSide / 2 + AppSpacing.sm;
    return RRect.fromRectAndRadius(
      Rect.fromCircle(center: target.center, radius: radius),
      Radius.circular(radius),
    );
  }
  var box = target.inflate(AppSpacing.sm);
  // Full-width rows: keep the ring on screen.
  if (within != null) {
    box = box.intersect(within.deflate(AppSizes.outlineSelected));
  }
  return RRect.fromRectAndRadius(box, const Radius.circular(AppRadius.lg));
}

class _SpotlightPainter extends CustomPainter {
  const new({required this.hole, required this.scrim, required this.ring});

  final RRect? hole;
  final Color scrim;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final page = Path()..addRect(Offset.zero & size);
    final h = hole;
    if (h == null) {
      canvas.drawPath(page, Paint()..color = scrim);
      return;
    }
    canvas
      ..drawPath(
        Path.combine(PathOperation.difference, page, Path()..addRRect(h)),
        Paint()..color = scrim,
      )
      ..drawRRect(
        h,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppSizes.outlineSelected
          ..color = ring,
      );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.scrim != scrim || old.ring != ring;
}

class _ArrowPainter extends CustomPainter {
  const new({required this.color, required this.up});

  final Color color;
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final path = up
        ? (Path()
            ..moveTo(0, size.height)
            ..lineTo(size.width / 2, 0)
            ..lineTo(size.width, size.height))
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(size.width / 2, size.height)
            ..lineTo(size.width, 0));
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.color != color || old.up != up;
}

enum _Slot { tip, arrow }

/// Puts the tip under the spotlight when it's in the top half of the page,
/// above it otherwise; centered when there is no spotlight.
class _TipLayout extends MultiChildLayoutDelegate {
  new({required this.hole, required this.below, required this.safe});

  final RRect? hole;
  final bool below;
  final EdgeInsets safe;

  @override
  void performLayout(Size size) {
    const margin = AppSpacing.lg;
    final maxWidth = math.min(
      size.width - 2 * margin,
      AppSizes.tourTipMaxWidth,
    );
    final tip = layoutChild(
      _Slot.tip,
      BoxConstraints(
        maxWidth: maxWidth,
        maxHeight: math.max(0, size.height - safe.vertical - 2 * margin),
      ),
    );
    final h = hole;
    if (h == null) {
      positionChild(
        _Slot.tip,
        Offset((size.width - tip.width) / 2, (size.height - tip.height) / 2),
      );
      return;
    }
    final arrow = layoutChild(_Slot.arrow, const BoxConstraints());
    final x = (h.center.dx - tip.width / 2)
        .clamp(margin, math.max(margin, size.width - margin - tip.width))
        .toDouble();
    final arrowX = (h.center.dx - arrow.width / 2)
        .clamp(
          x + AppRadius.lg,
          math.max(
            x + AppRadius.lg,
            x + tip.width - AppRadius.lg - arrow.width,
          ),
        )
        .toDouble();
    final top = safe.top + margin;
    final bottom = math.max(
      top,
      size.height - safe.bottom - margin - tip.height,
    );
    if (below) {
      final arrowY = h.bottom + AppSpacing.xs;
      positionChild(_Slot.arrow, Offset(arrowX, arrowY));
      positionChild(
        _Slot.tip,
        Offset(x, (arrowY + arrow.height).clamp(top, bottom)),
      );
    } else {
      final arrowY = h.top - AppSpacing.xs - arrow.height;
      positionChild(_Slot.arrow, Offset(arrowX, arrowY));
      positionChild(
        _Slot.tip,
        Offset(x, (arrowY - tip.height).clamp(top, bottom)),
      );
    }
  }

  @override
  bool shouldRelayout(_TipLayout old) =>
      old.hole != hole || old.below != below || old.safe != safe;
}

class _Tip extends StatelessWidget {
  const new({
    required this.step,
    required this.index,
    required this.count,
    required this.onNext,
    required this.onSkip,
  });

  final TourStep step;
  final int index;
  final int count;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = context.tokens.colors;
    final last = index == count - 1;
    // AC7: read out as one announcement when the step changes.
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Material(
        key: const Key('tour-tip'),
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        elevation: 6,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.tour_stepCounter(index + 1, count),
                style: text.labelMedium?.copyWith(color: colors.onSurfaceMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              Semantics(
                header: true,
                child: Text(step.title, style: text.titleMedium),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(step.body, style: text.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.end,
                overflowSpacing: AppSpacing.sm,
                children: [
                  if (!last)
                    AppButton(
                      testId: 'btn-tour-skip',
                      label: l10n.tour_skip,
                      variant: AppButtonVariant.text,
                      onPressed: onSkip,
                    )
                  else
                    const SizedBox.shrink(),
                  AppButton(
                    testId: 'btn-tour-next',
                    label: last ? l10n.tour_done : l10n.tour_next,
                    onPressed: onNext,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SkipDialog extends StatelessWidget {
  const new({required this.onContinue, required this.onSkip});

  final VoidCallback onContinue;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      key: const Key('dialog-tour-skip'),
      title: Text(l10n.tour_skipTitle),
      content: Text(l10n.tour_skipBody),
      actions: [
        AppButton(
          testId: 'btn-tour-skip-confirm',
          label: l10n.tour_skipConfirm,
          variant: AppButtonVariant.text,
          onPressed: onSkip,
        ),
        AppButton(
          testId: 'btn-tour-continue',
          label: l10n.tour_continue,
          variant: AppButtonVariant.text,
          onPressed: onContinue,
        ),
      ],
    );
  }
}
