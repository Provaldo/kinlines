import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/presentation/goal_editor.dart';
import 'package:kinlines/features/goals/presentation/goal_presentation.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:material_ui/material_ui.dart';

/// "Contact goal · Follows Friends · 2 per month" + status, on the person page
/// (F-008). Tap → override sheet. Hidden for archived people (BR-GOAL-06).
/// Test id: `person-goal`.
class ContactGoalRow extends ConsumerWidget {
  const new({required this.person, required this.circle, super.key});

  final Person person;
  final Circle? circle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (person.isArchived) return const SizedBox.shrink();
    final l10n = context.l10n;
    final s = ref.watch(goalStatusesProvider).value?[person.id];
    if (s == null) return const SizedBox.shrink();
    final circleName = circle == null ? '' : context.circleName(circle!);
    final line = s.paused
        // BR-CIRCLE-09.
        ? l10n.goal_paused(circleName)
        : switch (s.source) {
            GoalSource.circle => l10n.goal_followsCircle(
              circleName,
              context.goalSummary(s.goal!),
            ),
            GoalSource.custom => l10n.goal_custom(context.goalSummary(s.goal!)),
            GoalSource.none => l10n.goal_none,
          };
    final badge = badgeOf(s.status);
    final statusText = context.statusDetail(s.status);

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: AppCard(
        testId: 'person-goal',
        onTap: () => PersonGoalSheet.show(
          context,
          person: person,
          circle: circle,
          personOverride: ref.read(personGoalsProvider).value?[person.id],
          // An off circle's goal doesn't apply (BR-CIRCLE-08).
          circleGoal: circle == null
              ? null
              : ref.read(circleGoalsProvider).value?[person.circleId],
        ),
        child: Row(
          children: [
            Icon(
              s.paused
                  ? Icons.pause_circle_outline_rounded
                  : Icons.track_changes_rounded,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.goal_row,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(line, style: Theme.of(context).textTheme.bodyMedium),
                  if (badge != null) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        StatusBadge(badge),
                        if (statusText != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              statusText,
                              key: const Key('person-goal-status'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}

enum _Choice { circle, custom, none }

/// Circle goal · Custom · No goal for one person (BR-GOAL-02).
class PersonGoalSheet extends ConsumerStatefulWidget {
  const new({
    required this.person,
    required this.circle,
    required this.personOverride,
    required this.circleGoal,
    super.key,
  });

  final Person person;
  final Circle? circle;
  final CommunicationGoal? personOverride;
  final CommunicationGoal? circleGoal;

  static Future<void> show(
    BuildContext context, {
    required Person person,
    required Circle? circle,
    required CommunicationGoal? personOverride,
    required CommunicationGoal? circleGoal,
  }) => showGuardedSheet<void>(
    context: context,
    builder: (_) => PersonGoalSheet(
      person: person,
      circle: circle,
      personOverride: personOverride,
      circleGoal: circleGoal,
    ),
  );

  @override
  ConsumerState<PersonGoalSheet> createState() => _PersonGoalSheetState();
}

class _PersonGoalSheetState extends ConsumerState<PersonGoalSheet> {
  late _Choice _choice = switch (widget.personOverride) {
    null => _Choice.circle,
    final g when g.enabled => _Choice.custom,
    _ => _Choice.none,
  };
  late CommunicationGoal _custom =
      (widget.personOverride ??
              widget.circleGoal ??
              const CommunicationGoal(count: 1, period: CadencePeriod.month))
          .copyWith(enabled: true);

  Future<void> _save() async {
    await ref.read(goalsControllerProvider.notifier).setPersonGoal(
      widget.person.id,
      switch (_choice) {
        _Choice.circle => null,
        _Choice.custom => _custom,
        _Choice.none => _custom.copyWith(enabled: false),
      },
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    values: () => (_choice, _custom),
    child: _sheet(context),
  );

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final circleName = widget.circle == null
        ? ''
        : context.circleName(widget.circle!);
    final circleGoal = widget.circleGoal;
    final circleLine = circleGoal != null && circleGoal.enabled
        ? l10n.goal_followsCircle(circleName, context.goalSummary(circleGoal))
        : l10n.goal_circleOff(circleName);

    return TestId(
      'sheet-person-goal',
      child: SingleChildScrollView(
        padding:
            sheetInsets(context) +
            const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              0,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.goal_editorTitle(displayLabel(widget.person)),
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final (c, label) in [
                  (_Choice.circle, l10n.goal_choiceCircle),
                  (_Choice.custom, l10n.goal_choiceCustom),
                  (_Choice.none, l10n.goal_choiceNone),
                ])
                  AppFilterChip(
                    testId: 'goal-choice-${c.name}',
                    label: label,
                    selected: _choice == c,
                    onTap: () => setState(() => _choice = c),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (_choice == _Choice.circle)
              Text(circleLine, style: text.bodyMedium),
            if (_choice == _Choice.custom)
              GoalFields(
                goal: _custom,
                onChanged: (g) => setState(() => _custom = g),
              ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              testId: 'btn-save-person-goal',
              label: l10n.common_save,
              expand: true,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
