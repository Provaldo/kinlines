import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:circles/features/circles/domain/circle_rules.dart';
import 'package:circles/features/circles/presentation/circle_editor_sheet.dart';
import 'package:circles/features/circles/presentation/circle_presentation.dart';
import 'package:circles/features/circles/presentation/circles_controller.dart';
import 'package:circles/features/circles/presentation/delete_circle_dialog.dart';
import 'package:circles/features/reminders/presentation/circle_reminders_sheet.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Circles (F-002): list, create, rename, recolor, reorder,
/// delete. Test id: `screen-circles`.
class CirclesScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final circles = ref.watch(circlesProvider);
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

enum _Action { rename, changeColor, reminders, moveUp, moveDown, delete }

class _CirclesList extends ConsumerWidget {
  const new({required this.items});

  final List<CircleWithCount> items;

  List<Circle> get _circles => [for (final i in items) i.circle];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(circlesControllerProvider.notifier);
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: items.length,
      onReorderItem: (oldIndex, newIndex) =>
          controller.move(_circles, oldIndex: oldIndex, newIndex: newIndex),
      itemBuilder: (context, index) => _CircleRow(
        key: ValueKey(items[index].circle.id),
        item: items[index],
        index: index,
        isLast: index == items.length - 1,
        canDelete: canDeleteCircle(activeCircleCount: items.length),
        onAction: (action) => _onAction(context, ref, action, index),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    _Action action,
    int index,
  ) async {
    final controller = ref.read(circlesControllerProvider.notifier);
    final item = items[index];
    switch (action) {
      case _Action.moveUp:
        await controller.move(_circles, oldIndex: index, newIndex: index - 1);
      case _Action.moveDown:
        await controller.move(_circles, oldIndex: index, newIndex: index + 1);
      case _Action.rename || _Action.changeColor:
        final result = await CircleEditorSheet.show(
          context,
          existingNames: context.circleDisplayNames(_circles),
          circle: item.circle,
          focusColor: action == _Action.changeColor,
        );
        if (result == null) return;
        await controller.update(
          item.circle,
          name: result.name,
          color: result.color,
        );
      case _Action.reminders:
        await CircleRemindersSheet.show(context, item.circle);
      case _Action.delete:
        await _delete(context, ref, item);
    }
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
        SnackBar(
          content: Text(l10n.circles_deleted(name)),
          action: SnackBarAction(
            key: const Key('btn-undo'),
            label: l10n.common_undo,
            onPressed: () => controller.undoDelete(deletion),
          ),
        ),
      );
  }
}

class _CircleRow extends StatelessWidget {
  const new({
    required this.item,
    required this.index,
    required this.isLast,
    required this.canDelete,
    required this.onAction,
    super.key,
  });

  final CircleWithCount item;
  final int index;
  final bool isLast;
  final bool canDelete;
  final ValueChanged<_Action> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final circle = item.circle;
    final name = context.circleName(circle);
    final muted = Theme.of(context).textTheme.bodySmall;

    return TestId(
      'circle-${circle.id}',
      child: Semantics(
        // WCAG 2.5.7: a non-drag way to reorder, for screen-reader users.
        customSemanticsActions: {
          if (index > 0)
            CustomSemanticsAction(label: l10n.circles_moveUp): () =>
                onAction(_Action.moveUp),
          if (!isLast)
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
                      selected: true,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      l10n.circles_peopleCount(item.peopleCount),
                      style: muted,
                    ),
                  ],
                ),
              ),
              TestId(
                'circle-menu-${circle.id}',
                child: PopupMenuButton<_Action>(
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
                      value: _Action.reminders,
                      child: Text(l10n.circles_reminders),
                    ),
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
