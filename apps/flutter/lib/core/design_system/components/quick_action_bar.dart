import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// One button of a [QuickActionBar].
class QuickActionItem {
  const new({
    required this.testId,
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  /// `qa-<kind>`.
  final String testId;
  final IconData icon;

  /// Shown under the button ("WhatsApp").
  final String label;

  /// Read by screen readers ("Call Ann", F-011 AC7).
  final String semanticLabel;
  final VoidCallback onTap;
}

/// Round 48 dp buttons with a text label under each (never icon alone),
/// scrolling sideways when there are many (F-011).
class QuickActionBar extends StatelessWidget {
  const new({required this.items, super.key});

  final List<QuickActionItem> items;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [for (final item in items) _Button(item: item)],
    ),
  );
}

class _Button extends StatelessWidget {
  const new({required this.item});

  final QuickActionItem item;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    return TestId(
      item.testId,
      child: Semantics(
        button: true,
        label: item.semanticLabel,
        excludeSemantics: true,
        child: InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Not Ink: it needs a Material behind it to be painted.
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: c.primaryContainer,
                    shape: const CircleBorder(),
                  ),
                  child: SizedBox.square(
                    dimension: AppSizes.touchTarget,
                    child: Icon(item.icon, color: c.onPrimaryContainer),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  item.label,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
