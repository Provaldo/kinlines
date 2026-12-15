import 'package:kinlines/core/design_system/components/spoken_text.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A neutral, single-select filter (All, Favorites, Archived…). Circle
/// filters use `CircleChip` instead. Test id: `filter-<name>`.
class AppFilterChip extends StatelessWidget {
  const new({
    required this.testId,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.semanticLabel,
    super.key,
  });

  final String testId;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  /// Read instead of [label] when the label is abbreviated, e.g. "Sun 6"
  /// (ISSUE-016).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final fill = selected ? c.primaryContainer : c.surfaceRaised;
    final foreground = selected ? c.onPrimaryContainer : c.onSurface;
    final leading = selected ? Icons.check_rounded : icon;

    return TestId(
      testId,
      child: Semantics(
        button: true,
        selected: selected,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Material(
              color: fill,
              // Unselected chips share the sheet's fill, so they need an
              // outline to read as buttons (>= 3:1, WCAG 1.4.11).
              shape: StadiumBorder(
                side: selected
                    ? BorderSide.none
                    : BorderSide(color: c.outline), // width = AppSizes.outline
              ),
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
                      if (leading != null) ...[
                        Icon(leading, size: AppSizes.iconSm, color: foreground),
                        const SizedBox(width: AppSpacing.xs + AppSpacing.xxs),
                      ],
                      // Long labels (e.g. at 200% text) wrap instead of
                      // overflowing the sheet.
                      Flexible(
                        child: SpokenText(
                          label,
                          spoken: semanticLabel,
                          style: AppTypography.labelLarge.copyWith(
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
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
