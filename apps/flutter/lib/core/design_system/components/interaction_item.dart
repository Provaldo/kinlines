import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A timeline entry as a chat bubble (reference-app mapping). Bubbles the
/// user started sit on the right; who started it is also written in
/// [initiatorLabel], never shown by side or color alone (ADR-0013).
/// Test id: `interaction-<id>`.
class InteractionItem extends StatelessWidget {
  const new({
    required this.testId,
    required this.icon,
    required this.title,
    required this.onTap,
    this.notes,
    this.emptyNotesLabel,
    this.initiatorLabel,
    this.isMine = false,
    super.key,
  });

  final String testId;
  final IconData icon;

  /// e.g. "Call · 18:40".
  final String title;
  final String? notes;

  /// Shown when [notes] is null ("No notes").
  final String? emptyNotesLabel;

  /// "You reached out" / "They reached out", or null when unknown.
  final String? initiatorLabel;
  final bool isMine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens.colors;
    final text = Theme.of(context).textTheme;
    final fill = isMine ? c.primaryContainer : c.surfaceRaised;
    final onFill = isMine ? c.onPrimaryContainer : c.onSurface;
    final muted = isMine ? c.onPrimaryContainer : c.onSurfaceMuted;
    const corner = Radius.circular(AppRadius.lg);
    const tail = Radius.circular(AppRadius.sm);

    return TestId(
      testId,
      child: Align(
        alignment: isMine
            ? AlignmentDirectional.centerEnd
            : AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: 0.85,
          alignment: isMine
              ? AlignmentDirectional.centerEnd
              : AlignmentDirectional.centerStart,
          child: Material(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadiusDirectional.only(
                topStart: corner,
                topEnd: corner,
                bottomStart: isMine ? corner : tail,
                bottomEnd: isMine ? tail : corner,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: AppSizes.iconSm, color: muted),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            title,
                            style: text.labelMedium?.copyWith(color: muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      notes ?? emptyNotesLabel ?? '',
                      style: notes == null
                          ? text.bodyMedium?.copyWith(
                              color: muted,
                              fontStyle: FontStyle.italic,
                            )
                          : text.bodyLarge?.copyWith(color: onFill),
                    ),
                    if (initiatorLabel != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        initiatorLabel!,
                        style: text.labelSmall?.copyWith(color: muted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
