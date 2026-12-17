import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up_rules.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_up_presentation.dart';
import 'package:kinlines/features/follow_ups/presentation/reschedule_sheet.dart';
import 'package:kinlines/features/goals/presentation/goal_presentation.dart';
import 'package:kinlines/features/interactions/presentation/interaction_presentation.dart';
import 'package:kinlines/features/interactions/presentation/interactions_controller.dart';
import 'package:kinlines/features/interactions/presentation/log_interaction_sheet.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/person_row_header.dart';
import 'package:kinlines/features/quick_actions/presentation/quick_action_presentation.dart';
import 'package:kinlines/features/quick_actions/presentation/quick_actions_controller.dart';
import 'package:kinlines/features/quick_actions/presentation/quick_actions_ui.dart';
import 'package:kinlines/features/reach_out/domain/reach_out.dart';
import 'package:kinlines/features/reach_out/presentation/reach_out_controller.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:kinlines/features/usage/presentation/usage_invite_card.dart';
import 'package:kinlines/features/weekly_plan/presentation/weekly_plan_controller.dart';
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
    // BR-UP-04: on the planning day, a one-line nudge to the planner.
    final nudge = ref.watch(showWeeklyPlanCardProvider).value ?? false;
    // BR-USAGE-06: after 2 months, the invitation to share (F-017).
    final invite = ref.watch(showUsageInvitationProvider);

    return TestId(
      'screen-reach-out',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.reachOut_title)),
        body: switch (entries) {
          AsyncData(:final value) when value.isEmpty && !nudge && !invite =>
            _Empty(),
          AsyncData(:final value) => ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: [
              if (invite) const UsageInviteCard(),
              if (nudge) const _PlanNudge(),
              for (final section in ReachOutSection.values)
                if (value.any((e) => e.section == section)) ...[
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
                  for (final e in value.where((e) => e.section == section))
                    _Card(
                      entry: e,
                      circle: circles[e.person.circleId],
                      lastContacted: last[e.person.id],
                      today: today,
                    ),
                ],
              if (value.isEmpty) _Empty(),
            ],
          ),
          AsyncError() => Center(child: Text(l10n.common_error)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  static String _sectionTitle(BuildContext context, ReachOutSection s) =>
      switch (s) {
        ReachOutSection.today => context.l10n.reachOut_today,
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

enum _CardAction { reschedule, moreWays }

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
            context.statusDetail(status) ?? '',
            badgeOf(status),
          ),
        },
    ];
    // BR-FU-06: Reschedule moves the earliest reconnect on the card.
    final firstFollowUp =
        [
          for (final r in entry.reasons)
            if (r case FollowUpReason(:final followUp)) followUp,
        ].fold<FollowUp?>(
          null,
          (a, b) => a == null || b.dueDate.isBefore(a.dueDate) ? b : a,
        );

    final menu = [
      if (firstFollowUp != null) _CardAction.reschedule,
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
        onTap: () => context.push('${RoutePaths.people}/${person.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Same header as Upcoming's rows (F-021).
            PersonRowHeader(
              avatarTestId: 'reach-out-${person.id}-avatar',
              name: name,
              hue: circle == null ? null : accentOf(circle!.color),
              subtitle: [
                if (circle != null) context.circleName(circle!),
                if (lastContacted == null)
                  l10n.notContacted
                else
                  context.rowSinceText(lastContacted!, today),
              ].join(' · '),
              // Polish #29: the less used actions live in ⋮ so the buttons
              // fit on one row.
              trailing: menu.isEmpty
                  ? null
                  : TestId(
                      'reach-out-menu-${person.id}',
                      child: PopupMenuButton<_CardAction>(
                        icon: Icon(
                          Icons.adaptive.more,
                          semanticLabel: l10n.qa_sheetTitle(name),
                        ),
                        tooltip: l10n.qa_sheetTitle(name),
                        onSelected: (a) => switch (a) {
                          _CardAction.reschedule => rescheduleFollowUp(
                            context,
                            ref,
                            firstFollowUp!,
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
                                _CardAction.moreWays =>
                                  'btn-reach-out-more-${person.id}',
                              }),
                              value: a,
                              child: Text(switch (a) {
                                _CardAction.reschedule =>
                                  l10n.followUp_reschedule,
                                _CardAction.moreWays => l10n.reachOut_moreWays,
                              }),
                            ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final (icon, label, badge) in reasons)
              PersonReasonLine(
                icon: icon,
                label: label,
                badge: badge == null ? null : StatusBadge(badge),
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

/// BR-UP-04: on the planning day, one line to the planner (which lives on
/// Upcoming); ✕ hides it for the week.
class _PlanNudge extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    // Owner, 2026-12-13: was cramped. Same margins as the other cards on
    // this tab; the line and the link stacked, with room around them.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: AppCard(
        testId: 'reach-out-plan-nudge',
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xxs),
              child: Icon(Icons.event_note_rounded, size: AppSizes.iconSm),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.reachOut_planNudge, style: text.bodyMedium),
                  const SizedBox(height: AppSpacing.xs),
                  AppButton(
                    testId: 'btn-plan-nudge-open',
                    label: l10n.reachOut_planLink,
                    variant: AppButtonVariant.text,
                    dense: true,
                    onPressed: () => context.goNamed(RouteNames.weeklyPlan),
                  ),
                ],
              ),
            ),
            TestId(
              'btn-plan-nudge-dismiss',
              child: IconButton(
                tooltip: l10n.plan_cardDismiss,
                icon: Icon(
                  Icons.close_rounded,
                  semanticLabel: l10n.plan_cardDismiss,
                ),
                onPressed: () => ref
                    .read(weeklyPlanControllerProvider.notifier)
                    .dismissCard(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
