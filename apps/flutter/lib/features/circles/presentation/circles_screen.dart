import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/domain/circle_rules.dart';
import 'package:kinlines/features/circles/presentation/circle_editor_sheet.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/circles/presentation/delete_circle_dialog.dart';
import 'package:kinlines/features/goals/domain/goal.dart';
import 'package:kinlines/features/goals/presentation/goal_editor.dart';
import 'package:kinlines/features/goals/presentation/goal_presentation.dart';
import 'package:kinlines/features/goals/presentation/goals_controller.dart';
import 'package:kinlines/features/reminders/presentation/circle_reminders_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Circles (F-002): list, create, rename, recolor, reorder,
/// delete, contact goal (F-008). Test id: `screen-circles`.
class CirclesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Off ones too: this is the only place they're listed (BR-CIRCLE-08).
    final circles = ref.watch(allCirclesProvider);
    return TestId(
      'screen-circles',
      child: Scaffold(
        appBar: AppBar(title: Text(context.l10n.circles_title)),
        body: switch (circles) {
          AsyncData(:final value) => _CirclesList(items: value),
          AsyncError() => Center(child: Text(context.l10n.common_error)),
          _ => const Center(child: CircularProgressIndicator()),
        },
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppButton(
              testId: 'btn-new-circle',
              label: context.l10n.circles_new,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: circles.hasValue
                  ? () => _create(context, ref, circles.requireValue)
                  : null,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _create(
    BuildContext context,
    WidgetRef ref,
    List<CircleWithCount> items,
  ) async {
    final result = await CircleEditorSheet.show(
      context,
      existingNames: context.circleDisplayNames(items.map((i) => i.circle)),
    );
    if (result == null || result.name == null) return;
    await ref
        .read(circlesControllerProvider.notifier)
        .create(result.name!, result.color);
  }
}

enum _Action {
  rename,
  changeColor,
  goal,
  reminders,
  pause,
  resume,
  turnOff,
  turnOn,
  moveUp,
  moveDown,
  delete,
}

class _CirclesList extends ConsumerWidget {
  const new({required this.items});

  final List<CircleWithCount> items;

  /// Every circle (for names and the last-on rule).
  List<Circle> get _all => [for (final i in items) i.circle];

  /// The ones that are on, in order: the reorderable list.
  List<CircleWithCount> get _on => [
    for (final i in items)
      if (!i.circle.isOff) i,
  ];

  List<Circle> get _circles => [for (final i in _on) i.circle];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(circlesControllerProvider.notifier);
    final goals = ref.watch(circleGoalsProvider).value ?? const {};
    final on = _on;
    final off = [
      for (final i in items)
        if (i.circle.isOff) i,
    ];
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: on.length,
      onReorderItem: (oldIndex, newIndex) =>
          controller.move(_circles, oldIndex: oldIndex, newIndex: newIndex),
      itemBuilder: (context, index) => _CircleRow(
        key: ValueKey(on[index].circle.id),
        item: on[index],
        goal: goals[on[index].circle.id],
        index: index,
        isLast: index == on.length - 1,
        canTurnOff: canTurnOff(_all, on[index].circle.id),
        onAction: (action) => _onAction(context, ref, action, on[index]),
      ),
      // BR-CIRCLE-08: off circles at the bottom, greyed, not reorderable.
      footer: off.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xl,
                    AppSpacing.lg,
                    0,
                  ),
                  child: SectionHeader(
                    context.l10n.circles_offSection,
                    key: const Key('section-circles-off'),
                  ),
                ),
                for (final item in off)
                  _CircleRow(
                    key: ValueKey(item.circle.id),
                    item: item,
                    goal: goals[item.circle.id],
                    index: -1,
                    isLast: true,
                    canTurnOff: false,
                    onAction: (action) => _onAction(context, ref, action, item),
                  ),
              ],
            ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _Action action,
    CircleWithCount item,
  ) async {
    final controller = ref.read(circlesControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final name = context.circleName(item.circle);
    final index = _circles.indexWhere((c) => c.id == item.circle.id);
    void snack(String message, {VoidCallback? undo}) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: message,
          actionLabel: undo == null ? null : l10n.common_undo,
          actionId: undo == null ? null : 'btn-undo',
          onAction: undo,
        ),
      );
    switch (action) {
      case _Action.pause:
        await controller.setPaused(item.circle.id, paused: true);
        snack(
          l10n.circles_pausedSnack(name),
          undo: () => controller.setPaused(item.circle.id, paused: false),
        );
      case _Action.resume:
        await controller.setPaused(item.circle.id, paused: false);
        snack(l10n.circles_resumedSnack(name));
      case _Action.turnOff:
        if (!await _confirmOff(context, name, item.peopleCount)) return;
        await controller.setOff(item.circle.id, off: true);
        snack(
          l10n.circles_offSnack(name),
          undo: () => controller.setOff(item.circle.id, off: false),
        );
      case _Action.turnOn:
        await controller.setOff(item.circle.id, off: false);
      case _Action.moveUp:
        await controller.move(_circles, oldIndex: index, newIndex: index - 1);
      case _Action.moveDown:
        await controller.move(_circles, oldIndex: index, newIndex: index + 1);
      case _Action.rename || _Action.changeColor:
        final result = await CircleEditorSheet.show(
          context,
          // Off circles too: names stay unique among all (BR-CIRCLE-03).
          existingNames: context.circleDisplayNames(_all),
          circle: item.circle,
          focusColor: action == _Action.changeColor,
        );
        if (result == null) return;
        await controller.update(
          item.circle,
          name: result.name,
          color: result.color,
        );
      case _Action.goal:
        await editCircleGoal(
          context,
          ref,
          item.circle,
          ref.read(circleGoalsProvider).value?[item.circle.id],
        );
      case _Action.reminders:
        await CircleRemindersSheet.show(context, item.circle);
      case _Action.delete:
        await _delete(context, ref, item);
    }
  }

  /// "Turn off Work? Its 12 people will show without a circle…".
  Future<bool> _confirmOff(
    BuildContext context,
    String name,
    int people,
  ) async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.circles_offTitle(name)),
        content: Text(l10n.circles_offBody(people)),
        actions: [
          AppButton(
            testId: 'btn-circle-off-cancel',
            label: l10n.common_cancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          AppButton(
            testId: 'btn-circle-off-confirm',
            label: l10n.circles_turnOff,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    CircleWithCount item,
  ) async {
    final controller = ref.read(circlesControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final name = context.circleName(item.circle);

    String? moveTo;
    if (item.peopleCount > 0) {
      moveTo = await DeleteCircleDialog.show(
        context,
        circle: item.circle,
        peopleCount: item.peopleCount,
        targets: [
          for (final c in _circles)
            if (c.id != item.circle.id) c,
        ],
      );
      if (moveTo == null) return;
    }
    final deletion = await controller.delete(item.circle.id, moveTo: moveTo);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: l10n.circles_deleted(name),
          actionLabel: l10n.common_undo,
          actionId: 'btn-undo',
          onAction: () => controller.undoDelete(deletion),
        ),
      );
  }
}

class _CircleRow extends StatelessWidget {
  const new({
    required this.item,
    required this.goal,
    required this.index,
    required this.isLast,
    required this.canTurnOff,
    required this.onAction,
    super.key,
  });

  final CircleWithCount item;

  /// The circle's contact goal; null or off = "No contact goal" (F-008).
  final CommunicationGoal? goal;

  /// -1 for an off circle (not reorderable).
  final int index;
  final bool isLast;

  /// BR-CIRCLE-08: another circle is on (also what Delete needs).
  final bool canTurnOff;
  final ValueChanged<_Action> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final circle = item.circle;
    final name = context.circleName(circle);
    final muted = Theme.of(context).textTheme.bodySmall;
    final isOff = circle.isOff;
    final canDelete = isOff || canTurnOff;

    return TestId(
      'circle-${circle.id}',
      child: Semantics(
        // WCAG 2.5.7: a non-drag way to reorder, for screen-reader users.
        customSemanticsActions: {
          if (index > 0)
            CustomSemanticsAction(label: l10n.circles_moveUp): () =>
                onAction(_Action.moveUp),
          if (!isLast && !isOff)
            CustomSemanticsAction(label: l10n.circles_moveDown): () =>
                onAction(_Action.moveDown),
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              if (isOff)
                const SizedBox.square(dimension: AppSizes.touchTarget)
              else
                ReorderableDragStartListener(
                  index: index,
                  child: Semantics(
                    label: l10n.circles_reorderHandle(name),
                    child: const SizedBox.square(
                      dimension: AppSizes.touchTarget,
                      child: Icon(Icons.drag_indicator_rounded),
                    ),
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleChip(
                      testId: 'circle-chip-${circle.id}',
                      label: name,
                      hue: accentOf(circle.color),
                      // Greyed (unselected) while off.
                      selected: !isOff,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.circles_peopleCount(item.peopleCount),
                      style: muted,
                    ),
                    Text(key: Key('circle-goal-${circle.id}'), switch (goal) {
                      final g? when g.enabled => l10n.circles_goalLine(
                        context.goalSummary(g),
                      ),
                      _ => l10n.goal_none,
                    }, style: muted),
                    if (circle.isPaused)
                      Row(
                        key: Key('circle-paused-${circle.id}'),
                        children: [
                          const Icon(
                            Icons.pause_circle_outline_rounded,
                            size: AppSizes.iconSm,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(l10n.circles_paused, style: muted),
                        ],
                      ),
                  ],
                ),
              ),
              TestId(
                'circle-menu-${circle.id}',
                child: PopupMenuButton<_Action>(
                  icon: Icon(
                    Icons.adaptive.more,
                    semanticLabel: l10n.common_moreOptions(name),
                  ),
                  tooltip: l10n.common_moreOptions(name),
                  onSelected: onAction,
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _Action.rename,
                      child: Text(l10n.circles_rename),
                    ),
                    PopupMenuItem(
                      value: _Action.changeColor,
                      child: Text(l10n.circles_changeColor),
                    ),
                    PopupMenuItem(
                      key: Key('circle-goal-menu-${circle.id}'),
                      value: _Action.goal,
                      child: Text(l10n.goal_row),
                    ),
                    PopupMenuItem(
                      value: _Action.reminders,
                      child: Text(l10n.circles_reminders),
                    ),
                    if (circle.isPaused)
                      PopupMenuItem(
                        key: Key('circle-resume-${circle.id}'),
                        value: _Action.resume,
                        child: Text(l10n.circles_resume),
                      )
                    else
                      PopupMenuItem(
                        key: Key('circle-pause-${circle.id}'),
                        value: _Action.pause,
                        child: Text(l10n.circles_pause),
                      ),
                    if (isOff)
                      PopupMenuItem(
                        key: Key('circle-on-${circle.id}'),
                        value: _Action.turnOn,
                        child: Text(l10n.circles_turnOn),
                      )
                    else
                      PopupMenuItem(
                        key: Key('circle-off-${circle.id}'),
                        value: _Action.turnOff,
                        enabled: canTurnOff,
                        child: canTurnOff
                            ? Text(l10n.circles_turnOff)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l10n.circles_turnOff),
                                  Text(l10n.circles_lastOnHint, style: muted),
                                ],
                              ),
                      ),
                    if (!isOff) ...[
                      PopupMenuItem(
                        value: _Action.moveUp,
                        enabled: index > 0,
                        child: Text(l10n.circles_moveUp),
                      ),
                      PopupMenuItem(
                        value: _Action.moveDown,
                        enabled: !isLast,
                        child: Text(l10n.circles_moveDown),
                      ),
                    ],
                    PopupMenuItem(
                      value: _Action.delete,
                      enabled: canDelete,
                      child: canDelete
                          ? Text(l10n.circles_delete)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(l10n.circles_delete),
                                Text(l10n.circles_lastCircleHint, style: muted),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
