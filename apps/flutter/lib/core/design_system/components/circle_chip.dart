import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A circle's label and filter. Selected = filled with the circle's accent;
/// unselected = neutral with an accent dot. Test id: `circle-<circleId>`.
///
/// Circle names are user content, so they are never uppercased (it also
/// breaks Greek accents).
class CircleChip extends StatelessWidget {
  const new({
    required this.testId,
    required this.label,
    required this.hue,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final String testId;
  final String label;
  final AccentHue hue;
  final bool selected;

  /// `null` makes the chip a static label.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final accent = t.accents.of(hue);
    final fill = selected ? accent.container : t.colors.surfaceRaised;
    final foreground = selected ? accent.onContainer : t.colors.onSurface;

    final pill = Material(
      color: fill,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + AppSpacing.xxs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A check only means something on a filter; a static
              // label just shows the circle's fill.
              if (selected && onTap != null)
                Icon(
                  Icons.check_rounded,
                  size: AppSizes.iconSm,
                  color: foreground,
                )
              else if (!selected)
                _Dot(color: accent.accent),
              if (!selected || onTap != null)
                const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return TestId(
      testId,
      child: Semantics(
        button: onTap != null,
        selected: onTap != null ? selected : null,
        child: ConstrainedBox(
          // Visual pill stays compact; the tap area meets 48 dp.
          constraints: BoxConstraints(
            minHeight: onTap != null ? AppSizes.touchTarget : 0,
          ),
          child: Align(widthFactor: 1, heightFactor: 1, child: pill),
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const new({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: AppSizes.iconSm,
    child: Center(
      child: SizedBox.square(
        dimension: AppSpacing.sm + AppSpacing.xxs,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    ),
  );
}
