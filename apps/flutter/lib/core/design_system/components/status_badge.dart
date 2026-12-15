import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/theme/app_theme_tokens.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Visual states of a contact status. Features map their domain status to
/// this enum, so the design system never imports feature code.
enum StatusBadgeKind { onTrack, dueSoon, due, overdue }

extension StatusBadgeKindX on StatusBadgeKind {
  /// Kebab-case name used in test ids (`status-due-soon`).
  String get testName => switch (this) {
    StatusBadgeKind.onTrack => 'on-track',
    StatusBadgeKind.dueSoon => 'due-soon',
    StatusBadgeKind.due => 'due',
    StatusBadgeKind.overdue => 'overdue',
  };

  IconData get icon => switch (this) {
    StatusBadgeKind.onTrack => Icons.check_circle_outline_rounded,
    StatusBadgeKind.dueSoon => Icons.schedule_rounded,
    StatusBadgeKind.due => Icons.waving_hand_outlined,
    StatusBadgeKind.overdue => Icons.history_rounded,
  };

  String label(BuildContext context) => switch (this) {
    StatusBadgeKind.onTrack => context.l10n.status_onTrack,
    StatusBadgeKind.dueSoon => context.l10n.status_dueSoon,
    StatusBadgeKind.due => context.l10n.status_due,
    StatusBadgeKind.overdue => context.l10n.status_overdue,
  };

  Color color(BuildContext context) {
    final s = context.tokens.status;
    return switch (this) {
      StatusBadgeKind.onTrack => s.onTrack,
      StatusBadgeKind.dueSoon => s.dueSoon,
      StatusBadgeKind.due => s.due,
      StatusBadgeKind.overdue => s.overdue,
    };
  }
}

/// Contact status as color + icon + text (never color alone, ADR-0013).
/// Test id: `status-<state>`.
class StatusBadge extends StatelessWidget {
  const new(this.kind, {super.key});

  final StatusBadgeKind kind;

  @override
  Widget build(BuildContext context) {
    final color = kind.color(context);
    return TestId(
      'status-${kind.testName}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(kind.icon, size: AppSizes.iconSm, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              kind.label(context),
              style: AppTypography.labelMedium.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
