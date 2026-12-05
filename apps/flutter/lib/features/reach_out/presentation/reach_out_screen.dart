import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/core/router/app_router.dart';
import 'package:circles/core/router/route_names.dart';
import 'package:circles/core/utils/clock_provider.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/dates/presentation/date_presentation.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/follow_ups/domain/follow_up_rules.dart';
import 'package:circles/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:circles/features/follow_ups/presentation/follow_up_sheet.dart';
import 'package:circles/features/follow_ups/presentation/reschedule_sheet.dart';
import 'package:circles/features/goals/presentation/goal_presentation.dart';
import 'package:circles/features/interactions/presentation/interaction_presentation.dart';
import 'package:circles/features/interactions/presentation/interactions_controller.dart';
import 'package:circles/features/interactions/presentation/log_interaction_sheet.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:circles/features/quick_actions/presentation/quick_action_presentation.dart';
import 'package:circles/features/quick_actions/presentation/quick_actions_controller.dart';
import 'package:circles/features/quick_actions/presentation/quick_actions_ui.dart';
import 'package:circles/features/reach_out/domain/reach_out.dart';
import 'package:circles/features/reach_out/presentation/reach_out_controller.dart';
import 'package:circles/features/weekly_plan/presentation/weekly_plan_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Home tab (F-009): who to get in touch with today.
/// Test id: `screen-reach-out`.
class ReachOutScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entries = ref.watch(reachOutEntriesProvider);
    final today = ref.watch(todayProvider);
    final circles = {
      for (final c
          in ref.watch(circlesProvider).value ?? const <CircleWithCount>[])
        c.circle.id: c.circle,
    };
    final last = ref.watch(lastContactedMapProvider).value ?? const {};
    final showCard = ref.watch(showWeeklyPlanCardProvider).value ?? false;
    // BR-REACH-03: This week stays visible while weekly planning is on.
    final planOn =
        ref.watch(weeklyPlanSettingsProvider).value?.enabled ?? false;

    return TestId(
      'screen-reach-out',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.reachOut_title)),
        floatingActionButton: TestId(
          'btn-reach-out-add',
          child: FloatingActionButton(
            tooltip: l10n.followUps_add,
            onPressed: () => context.goNamed(RouteNames.reachOutAdd),
            child: const Icon(Icons.add_rounded),
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pinned above the list so it never scrolls away (phone check);
            // the Sunday card says the same, so not both.
            if (planOn && !showCard)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: AppButton(
                    testId: 'btn-reach-out-plan',
                    label: l10n.reachOut_planLink,
                    icon: Icons.event_note_rounded,
                    variant: AppButtonVariant.text,
                    onPressed: () => context.goNamed(RouteNames.weeklyPlan),
                  ),
                ),
              ),
            Expanded(
              child: switch (entries) {
                AsyncData(:final value)
                    when value.isEmpty && !showCard && !planOn =>
                  _Empty(),
                AsyncData(:final value) => ListView(
                  // Room for the "+" button over the last card.
                  padding: const EdgeInsets.only(
                    bottom: AppSpacing.xxxl + AppSizes.touchTarget,
                  ),
                  children: [
                    if (showCard) const _PlanCard(),
                    for (final section in ReachOutSection.values)
                      if (value.any((e) => e.section == section) ||
                          (section == ReachOutSection.thisWeek && planOn)) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.xl,
                            AppSpacing.lg,
                            AppSpacing.xs,
                          ),
                          child: SectionHeader(
                            _sectionTitle(context, section),
                            key: Key('section-${section.name}'),
                          ),
                        ),
                        for (final e in value.where(
                          (e) => e.section == section,
                        ))
                          _Card(
                            entry: e,
                            circle: circles[e.person.circleId],
                            lastContacted: last[e.person.id],
                            today: today,
                          ),
                        if (section == ReachOutSection.thisWeek &&
                            !value.any((e) => e.section == section))
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                            ),
                            child: Text(
                              l10n.reachOut_thisWeekEmpty,
                              key: const Key('this-week-empty'),
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                      ],
                    if (value.isEmpty) _Empty(),
                  ],
                ),
                AsyncError() => Center(child: Text(l10n.common_error)),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _sectionTitle(BuildContext context, ReachOutSection s) =>
      switch (s) {
        ReachOutSection.today => context.l10n.reachOut_today,
        ReachOutSection.thisWeek => context.l10n.reachOut_thisWeek,
        ReachOutSection.overdue => context.l10n.reachOut_overdue,
        ReachOutSection.dueToday => context.l10n.reachOut_dueToday,
        ReachOutSection.comingUp => context.l10n.reachOut_comingUp,
      };
}

class _Empty extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final anyGoal = ref.watch(anyCircleGoalProvider).value ?? true;
    return EmptyState(
      testId: 'empty-reach-out',
      icon: Icons.self_improvement_rounded,
      title: l10n.reachOut_emptyTitle,
      message: anyGoal ? l10n.reachOut_emptyBody : l10n.reachOut_emptyNoGoals,
      action: anyGoal
          ? null
          : AppButton(
              testId: 'btn-set-goals',
              label: l10n.reachOut_setGoals,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.goNamed(RouteNames.contactGoals),
            ),
    );
  }
}

enum _CardAction { reschedule, editPlan, moreWays }

class _Card extends ConsumerWidget {
  const new({
    required this.entry,
    required this.circle,
    required this.lastContacted,
    required this.today,
  });

  final ReachOutEntry entry;
  final Circle? circle;
  final DateTime? lastContacted;
  final DateTime today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final person = entry.person;
    final actions = ref.watch(quickActionsProvider(person.id));
    final preferred = [
      for (final a in actions)
        if (a.preferred) a,
    ];
    final name = displayLabel(person);
    final media = [
      for (final r in entry.reasons)
        if (r case GoalReason(:final goal)) ...goal.preferredMedia,
    ];
    final reasons = [
      for (final r in entry.reasons)
        switch (r) {
          DateReason(:final date) => (
            date.kind.icon,
            l10n.reachOut_dateToday(context.dateTitle(date)),
            null,
          ),
          FollowUpReason(:final followUp) => (
            Icons.event_repeat_rounded,
            switch (overdueDays(followUp, today)) {
              > 0 && final days => l10n.reachOut_followUpOverdue(days),
              _ =>
                followUp.topics == null || followUp.topics!.isEmpty
                    ? l10n.reachOut_followUpNoTopics
                    : l10n.reachOut_followUp(followUp.topics!),
            },
            null,
          ),
          GoalReason(:final status) => (
            null,
            context.statusText(status)!,
            badgeOf(status),
          ),
          PlannedReason(:final followUp) => (
            Icons.event_note_rounded,
            followUp.topics == null || followUp.topics!.isEmpty
                ? l10n.reachOut_planned(
                    context.followUpWhenText(followUp, today),
                  )
                : l10n.reachOut_plannedTopics(
                    context.followUpWhenText(followUp, today),
                    followUp.topics!,
                  ),
            null,
          ),
        },
    ];
    final plannedItem = [
      for (final r in entry.reasons)
        if (r case PlannedReason(:final followUp)) followUp,
    ].firstOrNull;
    // BR-FU-06: Reschedule moves the earliest reconnect on the card.
    final firstFollowUp =
        [
          for (final r in entry.reasons)
            if (r
                case FollowUpReason(:final followUp) ||
                    PlannedReason(:final followUp))
              followUp,
        ].fold<FollowUp?>(
          null,
          (a, b) => a == null || b.dueDate.isBefore(a.dueDate) ? b : a,
        );

    final menu = [
      if (firstFollowUp != null) _CardAction.reschedule,
      if (plannedItem != null) _CardAction.editPlan,
      if (actions.length > preferred.length) _CardAction.moreWays,
    ];

    return Padding(
      // Room between cards (polish #13).
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: AppCard(
        testId: 'reach-out-${person.id}',
        hue: circle == null ? null : accentOf(circle!.color),
        onTap: () => context.go('${RoutePaths.people}/${person.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PersonAvatar(
                  testId: 'reach-out-${person.id}-avatar',
                  name: name,
                  hue: circle == null ? null : accentOf(circle!.color),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: text.titleMedium),
                      Text(
                        [
                          if (circle != null) context.circleName(circle!),
                          if (lastContacted == null)
                            l10n.notContacted
                          else
                            context.rowSinceText(lastContacted!, today),
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                // Polish #29: the less used actions live in ⋮ so the
                // buttons fit on one row.
                if (menu.isNotEmpty)
                  TestId(
                    'reach-out-menu-${person.id}',
                    child: PopupMenuButton<_CardAction>(
                      tooltip: l10n.qa_sheetTitle(name),
                      onSelected: (a) => switch (a) {
                        _CardAction.reschedule => rescheduleFollowUp(
                          context,
                          ref,
                          firstFollowUp!,
                        ),
                        _CardAction.editPlan => FollowUpSheet.show(
                          context,
                          personId: person.id,
                          followUp: plannedItem,
                        ),
                        _CardAction.moreWays => showQuickActionsSheet(
                          context,
                          person,
                        ),
                      },
                      itemBuilder: (_) => [
                        for (final a in menu)
                          PopupMenuItem(
                            key: Key(switch (a) {
                              _CardAction.reschedule =>
                                'btn-reach-out-reschedule-${person.id}',
                              _CardAction.editPlan =>
                                'btn-reach-out-edit-plan-${person.id}',
                              _CardAction.moreWays =>
                                'btn-reach-out-more-${person.id}',
                            }),
                            value: a,
                            child: Text(switch (a) {
                              _CardAction.reschedule =>
                                l10n.followUp_reschedule,
                              _CardAction.editPlan =>
                                l10n.reachOut_editPlanMenu,
                              _CardAction.moreWays => l10n.reachOut_moreWays,
                            }),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            for (final (icon, label, badge) in reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: badge != null
                    ? Row(
                        children: [
                          StatusBadge(badge),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(child: Text(label, style: text.bodySmall)),
                        ],
                      )
                    : Row(
                        children: [
                          Icon(icon, size: AppSizes.iconSm),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(child: Text(label, style: text.bodyMedium)),
                        ],
                      ),
              ),
            const SizedBox(height: AppSpacing.xs),
            // F-011 AC3: the preferred ways are buttons, the rest under More.
            // Without a usable preferred way, the preferred media stay icons.
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.end,
              children: [
                if (preferred.isEmpty)
                  for (final m in media)
                    Icon(
                      m.icon,
                      size: AppSizes.iconSm,
                      semanticLabel: context.mediumLabel(m),
                    ),
                for (final a in preferred)
                  AppButton(
                    testId: '${a.kind.testId}-${person.id}',
                    label: a.kind.label(context),
                    semanticLabel: l10n.qa_actionFor(
                      a.kind.label(context),
                      name,
                    ),
                    icon: a.kind.icon,
                    variant: AppButtonVariant.text,
                    onPressed: () => runQuickAction(context, ref, a, person),
                  ),
                AppButton(
                  testId: 'btn-reach-out-log-${person.id}',
                  label: l10n.reachOut_log,
                  semanticLabel: l10n.reachOut_logTooltip(name),
                  icon: Icons.add_comment_outlined,
                  // Same style as the other card actions (polish #14).
                  variant: AppButtonVariant.text,
                  onPressed: () => _log(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _log(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final root = ref.read(rootNavigatorKeyProvider);
    final l10n = context.l10n;
    final result = await LogInteractionSheet.show(
      context,
      personId: entry.person.id,
    );
    if (result != LogSheetResult.saved) return;
    showLoggedWithFollowUpAction(
      messenger,
      root,
      personId: entry.person.id,
      message: l10n.log_saved,
      actionLabel: l10n.followUps_add,
    );
  }
}

/// "Plan your week" at the top of Reach out (F-016, BR-PLAN-05).
class _PlanCard extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: AppCard(
        testId: 'card-plan-week',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_note_rounded),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(l10n.plan_cardTitle, style: text.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.plan_cardBody, style: text.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                AppButton(
                  testId: 'btn-plan-card-dismiss',
                  label: l10n.plan_cardDismiss,
                  variant: AppButtonVariant.text,
                  onPressed: () => ref
                      .read(weeklyPlanControllerProvider.notifier)
                      .dismissCard(),
                ),
                AppButton(
                  testId: 'btn-plan-card-start',
                  label: l10n.plan_cardStart,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.goNamed(RouteNames.weeklyPlan),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
