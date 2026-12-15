import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interaction_rules.dart';
import 'package:kinlines/features/interactions/presentation/interaction_presentation.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/interactions/presentation/log_interaction_sheet.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Profile items shown before "See all" (F-005 AC6).
const profileTimelineLimit = 5;

/// "Last contacted 3 weeks ago" / "Not contacted yet" (BR-INT-03/04).
class LastContactedLine extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastContactedMapProvider).value?[personId];
    final today = ref.watch(todayProvider);
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs),
      child: Text(
        last == null
            ? l10n.notContacted
            : l10n.lastContacted(context.sinceText(last, today)),
        key: const Key('last-contacted'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}

/// "Interactions" on a person page: latest 5 + See all (F-005).
class TimelineSection extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final items = ref.watch(timelineProvider(personId)).value ?? const [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.interactions_title,
          action: AppButton(
            testId: 'btn-log-interaction',
            label: l10n.interactions_log,
            icon: Icons.add_comment_outlined,
            variant: AppButtonVariant.text,
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final root = ref.read(rootNavigatorKeyProvider);
              final l10n = context.l10n;
              final result = await LogInteractionSheet.show(
                context,
                personId: personId,
              );
              if (result != LogSheetResult.saved) return;
              showLoggedWithFollowUpAction(
                messenger,
                root,
                personId: personId,
                message: l10n.log_saved,
                actionLabel: l10n.followUps_add,
              );
            },
          ),
        ),
        if (items.isEmpty)
          Text(
            l10n.interactions_empty,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          TimelineList(
            personId: personId,
            items: items.take(profileTimelineLimit).toList(),
          ),
        if (items.length > profileTimelineLimit)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: AppButton(
              testId: 'btn-see-all-interactions',
              label: l10n.interactions_seeAll,
              variant: AppButtonVariant.text,
              onPressed: () => context.pushNamed(
                RouteNames.personTimeline,
                pathParameters: {'personId': personId},
              ),
            ),
          ),
      ],
    );
  }
}

/// Bubbles grouped by month (BR-INT-02). Not scrollable itself.
class TimelineList extends ConsumerWidget {
  const new({required this.personId, required this.items, super.key});

  final String personId;
  final List<Interaction> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final months = groupByMonth(items, toLocal: (d) => d.toLocal());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in months) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Center(
              child: Semantics(
                header: true,
                child: Chip(label: Text(context.monthTitle(m.month))),
              ),
            ),
          ),
          for (final i in m.items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: InteractionItem(
                key: ValueKey(i.id),
                testId: 'interaction-${i.id}',
                icon: i.medium.icon,
                title: context.bubbleTitle(i),
                notes: i.notes,
                emptyNotesLabel: l10n.interactions_noNotes,
                initiatorLabel: context.initiatorText(i.initiatedBy),
                isMine: i.initiatedBy == Initiator.me,
                onTap: () => _edit(context, ref, i),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Interaction i) async {
    final controller = ref.read(interactionsControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final result = await LogInteractionSheet.show(
      context,
      personId: personId,
      interaction: i,
    );
    if (result != LogSheetResult.deleted) return;
    await controller.delete(i.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: l10n.interactions_deleted,
          actionLabel: l10n.common_undo,
          actionId: 'btn-undo',
          onAction: () => controller.undoDelete(i.id),
        ),
      );
  }
}

/// Full timeline (F-005 AC6). Test id: `screen-timeline-<personId>`.
class TimelineScreen extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = ref.watch(personProvider(personId)).value;
    final items = ref.watch(timelineProvider(personId)).value ?? const [];
    return TestId(
      'screen-timeline-$personId',
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            person == null
                ? ''
                : context.l10n.interactions_timelineTitle(displayLabel(person)),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: TimelineList(personId: personId, items: items),
        ),
      ),
    );
  }
}
