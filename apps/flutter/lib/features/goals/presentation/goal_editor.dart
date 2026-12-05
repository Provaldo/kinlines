import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/goals/domain/goal.dart';
import 'package:circles/features/goals/presentation/goal_presentation.dart';
import 'package:circles/features/interactions/domain/interaction.dart';
import 'package:circles/features/interactions/presentation/interaction_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// Count stepper, period chips and preferred media (F-008). Used by the circle
/// goal sheet and the person's Custom goal.
class GoalFields extends StatelessWidget {
  const new({required this.goal, required this.onChanged, super.key});

  final CommunicationGoal goal;
  final ValueChanged<CommunicationGoal> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final media = [
      for (final m in Medium.values)
        if (m != Medium.other) m,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(l10n.goal_count, style: text.titleSmall),
        Row(
          children: [
            TestId(
              'btn-goal-fewer',
              child: IconButton(
                tooltip: l10n.goal_fewer,
                icon: Icon(
                  Icons.remove_rounded,
                  semanticLabel: l10n.goal_fewer,
                ),
                onPressed: goal.count > minGoalCount
                    ? () => onChanged(goal.copyWith(count: goal.count - 1))
                    : null,
              ),
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                '${goal.count}',
                key: const Key('goal-count'),
                style: text.headlineSmall,
              ),
            ),
            TestId(
              'btn-goal-more',
              child: IconButton(
                tooltip: l10n.goal_more,
                icon: Icon(Icons.add_rounded, semanticLabel: l10n.goal_more),
                onPressed: goal.count < maxGoalCount
                    ? () => onChanged(goal.copyWith(count: goal.count + 1))
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.goal_period, style: text.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final p in CadencePeriod.values)
              AppFilterChip(
                testId: 'goal-period-${p.key}',
                label: context.periodLabel(p),
                selected: goal.period == p,
                onTap: () => onChanged(goal.copyWith(period: p)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Semantics(
          liveRegion: true,
          child: Text(
            '${context.goalSummary(goal)} · ${context.goalEvery(goal)}',
            key: const Key('goal-summary'),
            style: text.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.goal_media, style: text.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final m in media)
              AppFilterChip(
                testId: 'goal-medium-${m.key}',
                label: context.mediumLabel(m),
                icon: m.icon,
                selected: goal.preferredMedia.contains(m),
                onTap: () => onChanged(
                  goal.copyWith(
                    preferredMedia: goal.preferredMedia.contains(m)
                        ? [
                            for (final x in goal.preferredMedia)
                              if (x != m) x,
                          ]
                        : [
                            for (final x in media)
                              if (x == m || goal.preferredMedia.contains(x)) x,
                          ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Edits a circle's goal; returns the new goal or null when dismissed.
class CircleGoalSheet extends StatefulWidget {
  const new({required this.title, required this.goal, super.key});

  final String title;
  final CommunicationGoal goal;

  static Future<CommunicationGoal?> show(
    BuildContext context, {
    required String title,
    required CommunicationGoal goal,
  }) => showGuardedSheet<CommunicationGoal>(
    context: context,
    builder: (_) => CircleGoalSheet(title: title, goal: goal),
  );

  @override
  State<CircleGoalSheet> createState() => _CircleGoalSheetState();
}

class _CircleGoalSheetState extends State<CircleGoalSheet> {
  late CommunicationGoal _goal = widget.goal.copyWith(enabled: true);

  @override
  Widget build(BuildContext context) =>
      UnsavedChangesGuard(values: () => _goal, child: _sheet(context));

  Widget _sheet(BuildContext context) => TestId(
    'sheet-circle-goal',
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
              widget.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          GoalFields(goal: _goal, onChanged: (g) => setState(() => _goal = g)),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            testId: 'btn-save-goal',
            label: context.l10n.common_save,
            expand: true,
            onPressed: () => Navigator.of(context).pop(_goal),
          ),
        ],
      ),
    ),
  );
}
