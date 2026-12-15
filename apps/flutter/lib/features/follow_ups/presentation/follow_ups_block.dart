import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_controller.dart';
import 'package:kinlines/features/follow_ups/presentation/reschedule_sheet.dart';
import 'package:material_ui/material_ui.dart';

enum _Action { reschedule, edit, dismiss }

/// "Follow-ups" at the top of a person page (F-006): open ones, earliest
/// (overdue) first, with Done / Edit / Dismiss.
class FollowUpsBlock extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items =
        ref.watch(openFollowUpsProvider(personId)).value ?? const <FollowUp>[];
    final today = ref.watch(todayProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.followUps_title,
          action: AppButton(
            testId: 'btn-add-follow-up',
            label: l10n.followUps_add,
            icon: Icons.add_alarm_rounded,
            variant: AppButtonVariant.text,
            onPressed: () => FollowUpSheet.show(context, personId: personId),
          ),
        ),
        for (final f in items) ...[
          _FollowUpCard(followUp: f, today: today),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _FollowUpCard extends ConsumerWidget {
  const new({required this.followUp, required this.today});

  final FollowUp followUp;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final overdue = overdueDays(followUp, today) > 0;
    final id = followUp.id;

    return AppCard(
      testId: 'follow-up-$id',
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(
            context.followUpIcon(followUp, today),
            color: overdue ? colors.error : colors.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SpokenText(
                  context.followUpWhenText(followUp, today),
                  spoken: context.followUpWhenText(
                    followUp,
                    today,
                    spoken: true,
                  ),
                  style: text.titleSmall?.copyWith(
                    color: overdue ? colors.error : null,
                  ),
                ),
                if (followUp.topics != null)
                  Text(followUp.topics!, style: text.bodyMedium),
              ],
            ),
          ),
          AppButton(
            testId: 'btn-follow-up-done-$id',
            label: l10n.followUp_done,
            variant: AppButtonVariant.text,
            onPressed: () => _setStatus(context, ref, done: true),
          ),
          TestId(
            'follow-up-menu-$id',
            child: PopupMenuButton<_Action>(
              icon: Icon(
                Icons.adaptive.more,
                semanticLabel: l10n.person_moreOptions,
              ),
              tooltip: l10n.person_moreOptions,
              onSelected: (a) => switch (a) {
                _Action.reschedule => rescheduleFollowUp(
                  context,
                  ref,
                  followUp,
                ),
                _Action.edit => FollowUpSheet.show(
                  context,
                  personId: followUp.personId,
                  followUp: followUp,
                ),
                _Action.dismiss => _setStatus(context, ref, done: false),
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: Key('follow-up-reschedule-$id'),
                  value: _Action.reschedule,
                  child: Text(l10n.followUp_reschedule),
                ),
                PopupMenuItem(
                  value: _Action.edit,
                  child: Text(l10n.person_edit),
                ),
                PopupMenuItem(
                  value: _Action.dismiss,
                  child: Text(l10n.followUp_dismiss),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _setStatus(
    BuildContext context,
    WidgetRef ref, {
    required bool done,
  }) async {
    final controller = ref.read(followUpsControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    await (done
        ? controller.done(followUp.id)
        : controller.dismiss(followUp.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: done
              ? l10n.followUp_doneSnack
              : l10n.followUp_dismissedSnack,
          actionLabel: l10n.common_undo,
          actionId: 'btn-undo',
          onAction: () => controller.reopen(followUp.id),
        ),
      );
  }
}
