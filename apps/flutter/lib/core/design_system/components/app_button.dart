import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

enum AppButtonVariant {
  /// Brand gradient. One per screen, for the main action.
  primary,

  /// Tonal fill, for secondary actions.
  secondary,

  /// Text only, for low-emphasis actions.
  text,

  /// Destructive, irreversible actions (confirm first).
  destructive,

  /// Text only in the error color: a destructive choice that must not look
  /// like the main action (F-013 "Replace my data instead…").
  destructiveText,
}

/// The only button in the app. Test id pattern: `btn-<action>`.
class AppButton extends StatelessWidget {
  const new({
    required this.testId,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.dense = false,
    this.semanticLabel,
    super.key,
  });

  final String testId;
  final String label;

  /// `null` disables the button.
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Shows a spinner and ignores taps.
  final bool isLoading;

  /// Fills the available width.
  final bool expand;

  /// Less side padding, for two buttons side by side in a narrow place
  /// (dialog actions).
  final bool dense;

  /// What screen readers say instead of [label], e.g. "Log an interaction
  /// with Ann" for a short "Log". The test id stays on the same node.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final callback = enabled ? onPressed : null;
    final c = context.tokens.colors;
    final padding = dense
        ? const EdgeInsets.symmetric(horizontal: AppSpacing.md)
        : null;

    final button = switch (variant) {
      AppButtonVariant.primary => _GradientButton(
        onPressed: callback,
        dimmed: onPressed == null,
        padding: padding,
        child: _content(context, c.onGradient),
      ),
      AppButtonVariant.secondary => FilledButton.tonal(
        onPressed: callback,
        style: FilledButton.styleFrom(
          backgroundColor: c.primaryContainer,
          foregroundColor: c.onPrimaryContainer,
          padding: padding,
        ),
        child: _content(context, c.onPrimaryContainer),
      ),
      AppButtonVariant.text => TextButton(
        onPressed: callback,
        style: TextButton.styleFrom(padding: padding),
        child: _content(context, c.primary),
      ),
      AppButtonVariant.destructiveText => TextButton(
        onPressed: callback,
        style: TextButton.styleFrom(foregroundColor: c.error, padding: padding),
        child: _content(context, c.error),
      ),
      AppButtonVariant.destructive => FilledButton(
        onPressed: callback,
        style: FilledButton.styleFrom(
          backgroundColor: c.errorContainer,
          foregroundColor: c.onErrorContainer,
          padding: padding,
        ),
        child: _content(context, c.onErrorContainer),
      ),
    };

    return TestId(
      testId,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }

  /// Button content. Its semantics merge into the button's own node, so
  /// screen readers announce "Save, Loading" while busy.
  Widget _content(BuildContext context, Color color) {
    final leading = isLoading
        ? ExcludeSemantics(
            child: SizedBox.square(
              dimension: AppSizes.iconSm,
              child: CircularProgressIndicator(
                strokeWidth: AppSizes.outlineSelected,
                color: color,
              ),
            ),
          )
        : icon == null
        ? null
        : Icon(icon, size: AppSizes.iconSm, color: color);

    return Semantics(
      value: isLoading ? context.l10n.common_loading : null,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: leading == null
          ? Text(label, textAlign: TextAlign.center)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                leading,
                const SizedBox(width: AppSpacing.sm),
                Flexible(child: Text(label, textAlign: TextAlign.center)),
              ],
            ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const new({
    required this.onPressed,
    required this.dimmed,
    required this.child,
    this.padding,
  });

  final VoidCallback? onPressed;

  /// Disabled look. A loading button ignores taps but stays at full color.
  final bool dimmed;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  static const _disabledOpacity = 0.38;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final c = tokens.colors;
    return Opacity(
      opacity: dimmed ? _disabledOpacity : 1,
      child: DecoratedBox(
        // F-026: the gradient follows the colour theme.
        decoration: ShapeDecoration(
          gradient: tokens.gradient,
          shape: const StadiumBorder(),
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            foregroundColor: c.onGradient,
            disabledForegroundColor: c.onGradient,
            shadowColor: Colors.transparent,
            padding: padding,
          ),
          child: child,
        ),
      ),
    );
  }
}
