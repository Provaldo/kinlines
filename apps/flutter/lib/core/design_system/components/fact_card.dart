import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A fact on a person page. Sensitive facts start collapsed; tapping
/// reveals them until this card is disposed (leaving the page), BR-FACT-03.
/// Test id: `fact-<factId>`.
class FactCard extends StatefulWidget {
  const new({
    required this.testId,
    required this.icon,
    required this.typeLabel,
    required this.body,
    required this.onTap,
    required this.sensitiveLabel,
    required this.pinnedLabel,
    this.title,
    this.pinned = false,
    this.sensitive = false,
    super.key,
  });

  final String testId;
  final IconData icon;
  final String typeLabel;
  final String? title;
  final String body;
  final bool pinned;
  final bool sensitive;

  /// "Sensitive · tap to show".
  final String sensitiveLabel;

  /// "Pinned" (read by screen readers next to the pin icon).
  final String pinnedLabel;

  /// Opens the editor (once revealed, for sensitive facts).
  final VoidCallback onTap;

  @override
  State<FactCard> createState() => _FactCardState();
}

class _FactCardState extends State<FactCard> {
  var _revealed = false;

  bool get _hidden => widget.sensitive && !_revealed;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens.colors;
    final text = Theme.of(context).textTheme;
    final muted = text.labelMedium?.copyWith(color: t.onSurfaceMuted);

    return TestId(
      widget.testId,
      child: Material(
        color: t.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _hidden
              ? () => setState(() => _revealed = true)
              : widget.onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(widget.icon, size: AppSizes.iconSm, color: t.primary),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: Text(widget.typeLabel, style: muted)),
                    if (widget.pinned)
                      Semantics(
                        label: widget.pinnedLabel,
                        child: Icon(
                          Icons.push_pin_rounded,
                          size: AppSizes.iconSm,
                          color: t.onSurfaceMuted,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_hidden)
                  Row(
                    children: [
                      Icon(
                        Icons.visibility_off_outlined,
                        size: AppSizes.iconSm,
                        color: t.onSurfaceMuted,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          widget.sensitiveLabel,
                          style: text.bodyMedium?.copyWith(
                            color: t.onSurfaceMuted,
                          ),
                        ),
                      ),
                    ],
                  )
                else ...[
                  if (widget.title != null)
                    Text(widget.title!, style: text.titleSmall),
                  Text(widget.body, style: text.bodyLarge),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
