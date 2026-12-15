import 'dart:math';

import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A digit pad for PINs (F-012): 1–9, then delete · 0 · OK. Keys are
/// [AppSizes.pinKey] circles. Test ids: `<testId>-<digit>`,
/// `<testId>-delete`, `<testId>-ok`.
class PinPad extends StatelessWidget {
  const new({
    required this.testId,
    required this.onDigit,
    required this.onDelete,
    required this.onSubmit,
    required this.submitLabel,
    required this.deleteLabel,
    this.enabled = true,
    super.key,
  });

  final String testId;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  /// `null` disables OK (e.g. too few digits).
  final VoidCallback? onSubmit;
  final String submitLabel;

  /// Screen-reader label of the delete key.
  final String deleteLabel;

  /// False disables every key (e.g. during a wait).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    Widget digit(String d) => _PinKey(
      testId: '$testId-$d',
      semanticLabel: d,
      onTap: enabled ? () => onDigit(d) : null,
      child: Text(d),
    );
    Widget row(List<Widget> keys) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xl),
          keys[i],
        ],
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final r in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ]) ...[
          row([for (final d in r) digit(d)]),
          const SizedBox(height: AppSpacing.md),
        ],
        row([
          _PinKey(
            testId: '$testId-delete',
            semanticLabel: deleteLabel,
            onTap: enabled ? onDelete : null,
            plain: true,
            child: const Icon(Icons.backspace_outlined),
          ),
          digit('0'),
          _PinKey(
            testId: '$testId-ok',
            semanticLabel: submitLabel,
            onTap: enabled ? onSubmit : null,
            plain: true,
            child: Text(submitLabel),
          ),
        ]),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  const new({
    required this.testId,
    required this.semanticLabel,
    required this.onTap,
    required this.child,
    this.plain = false,
  });

  final String testId;
  final String semanticLabel;
  final VoidCallback? onTap;
  final Widget child;

  /// No fill (delete / OK).
  final bool plain;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final enabled = onTap != null;
    final fg = enabled ? c.onSurface : c.onSurfaceMuted;
    return TestId(
      testId,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: semanticLabel,
        excludeSemantics: true,
        child: SizedBox.square(
          dimension: AppSizes.pinKey,
          child: Material(
            color: plain ? Colors.transparent : c.surfaceHighest,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: IconTheme.merge(
                      data: IconThemeData(color: fg),
                      child: DefaultTextStyle.merge(
                        style: AppTypography.headlineSmall.copyWith(color: fg),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dots for the digits entered so far (at least [minDots] slots, so the
/// length isn't obvious). Shakes when [errorCount] grows, unless animations
/// are off. Test id pattern: `<testId>`.
class PinDots extends StatelessWidget {
  const new({
    required this.testId,
    required this.entered,
    required this.semanticLabel,
    this.errorCount = 0,
    this.minDots = 4,
    super.key,
  });

  final String testId;
  final int entered;

  /// e.g. "3 digits entered".
  final String semanticLabel;

  /// Each new error shakes the dots once.
  final int errorCount;
  final int minDots;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final dots = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < max(minDots, entered); i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Container(
              width: AppSizes.pinDot,
              height: AppSizes.pinDot,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < entered ? c.primary : null,
                border: Border.all(
                  color: i < entered ? c.primary : c.outline,
                  width: AppSizes.outlineSelected,
                ),
              ),
            ),
          ),
      ],
    );
    final still = errorCount == 0 || MediaQuery.disableAnimationsOf(context);
    return TestId(
      testId,
      child: Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: still
            ? dots
            : TweenAnimationBuilder<double>(
                key: ValueKey(errorCount),
                tween: Tween(begin: 0, end: 1),
                duration: AppDurations.slow,
                builder: (context, t, child) => Transform.translate(
                  offset: Offset(sin(t * pi * 4) * (1 - t) * AppSpacing.md, 0),
                  child: child,
                ),
                child: dots,
              ),
      ),
    );
  }
}
