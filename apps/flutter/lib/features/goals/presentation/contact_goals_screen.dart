import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/goals/domain/goal.dart';
import 'package:circles/features/goals/presentation/goal_editor.dart';
import 'package:circles/features/goals/presentation/goal_presentation.dart';
import 'package:circles/features/goals/presentation/goals_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// A goal for a circle that never had one (switch turned on).
const _newCircleGoal = CommunicationGoal(count: 1, period: CadencePeriod.month);

/// Settings → Contact goals (F-008): every circle with its goal and a switch.
/// Standalone so the onboarding tour (F-014) can show it.
/// Test id: `screen-contact-goals`.
class ContactGoalsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final circles = ref.watch(circlesProvider).value ?? const [];
    final goals = ref.watch(circleGoalsProvider).value ?? const {};
    final controller = ref.read(goalsControllerProvider.notifier);

    return TestId(
      'screen-contact-goals',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.goals_title)),
        body: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xl),
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                l10n.goals_intro,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final item in circles)
              _CircleGoalRow(
                circle: item.circle,
                goal: goals[item.circle.id],
                onEdit: () async {
                  final name = context.circleName(item.circle);
                  final edited = await CircleGoalSheet.show(
                    context,
                    title: l10n.goal_editorTitle(name),
                    goal: goals[item.circle.id] ?? _newCircleGoal,
                  );
                  if (edited != null) {
                    await controller.setCircleGoal(item.circle.id, edited);
                  }
                },
                onToggle: (on) => controller.setCircleGoal(
                  item.circle.id,
                  (goals[item.circle.id] ?? _newCircleGoal).copyWith(
                    enabled: on,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CircleGoalRow extends StatelessWidget {
  const new({
    required this.circle,
    required this.goal,
    required this.onEdit,
    required this.onToggle,
  });

  final Circle circle;
  final CommunicationGoal? goal;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = context.circleName(circle);
    final on = goal?.enabled ?? false;
    final summary = [
      if (on) context.goalSummary(goal!) else l10n.goals_off,
      // BR-CIRCLE-09: the goal is kept but paused with its circle.
      if (circle.isPaused) l10n.circles_paused,
    ].join(' · ');
    return TestId(
      'goal-circle-${circle.id}',
      child: InkWell(
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: '$name, $summary',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleChip(
                        testId: 'goal-chip-${circle.id}',
                        label: name,
                        hue: accentOf(circle.color),
                        selected: true,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        summary,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              TestId(
                'goal-switch-${circle.id}',
                child: Semantics(
                  label: l10n.goals_switch(name),
                  child: Switch(value: on, onChanged: onToggle),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
