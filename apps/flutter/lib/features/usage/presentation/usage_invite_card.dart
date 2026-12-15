import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:material_ui/material_ui.dart';

/// BR-USAGE-06: the invitation to share usage and feedback, on Reach out.
/// Nothing is sent from here: Review opens Your usage. Test id:
/// `reach-out-usage-invite`.
class UsageInviteCard extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final controller = ref.read(usageControllerProvider.notifier);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: AppCard(
        testId: 'reach-out-usage-invite',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.favorite_outline_rounded),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(l10n.invite_title, style: text.titleMedium),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.invite_body, style: text.bodyMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.usage_countsOnly, style: text.bodySmall),
            const SizedBox(height: AppSpacing.md),
            // Wraps at 200% text (ADR-0013).
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                AppButton(
                  testId: 'btn-invite-review',
                  label: l10n.invite_review,
                  onPressed: () => context.goNamed(RouteNames.usage),
                ),
                AppButton(
                  testId: 'btn-invite-later',
                  label: l10n.invite_later,
                  variant: AppButtonVariant.text,
                  onPressed: controller.inviteLater,
                ),
                AppButton(
                  testId: 'btn-invite-never',
                  label: l10n.invite_never,
                  variant: AppButtonVariant.text,
                  onPressed: controller.inviteNever,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
