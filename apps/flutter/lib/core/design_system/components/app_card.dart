import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Surface container with an optional tap action and "selected" outline in
/// a circle accent (option pickers). Test id: `card-<name>`.
class AppCard extends StatelessWidget {
  const new({
    required this.testId,
    required this.child,
    this.onTap,
    this.selected = false,
    this.hue,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    super.key,
  });

  final String testId;
  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  /// Outline color when [selected]; defaults to the brand primary.
  final AccentHue? hue;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final outline = hue == null ? t.colors.primary : t.accents.of(hue!).accent;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      side: selected
          ? BorderSide(color: outline, width: AppSizes.outlineSelected)
          : BorderSide.none,
    );

    return TestId(
      testId,
      child: Semantics(
        button: onTap != null,
        selected: onTap != null ? selected : null,
        child: Material(
          color: t.colors.surface,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
