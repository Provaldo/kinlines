import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/facts/presentation/fact_presentation.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';
import 'package:kinlines/features/important_people/presentation/link_editor_sheet.dart';
import 'package:kinlines/features/important_people/presentation/links_controller.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:material_ui/material_ui.dart';

/// "Important people" on a person page (F-003).
class ImportantPeopleSection extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final entries =
        ref.watch(importantPeopleProvider(personId)).value ??
        const <ImportantPersonEntry>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.links_title,
          action: AppButton(
            testId: 'btn-add-link',
            label: l10n.links_add,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.text,
            onPressed: () => LinkEditorSheet.show(context, viewerId: personId),
          ),
        ),
        if (entries.isEmpty)
          Text(
            l10n.links_empty,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        for (final e in entries)
          _EntryRow(key: ValueKey(e.linkId), viewerId: personId, entry: e),
      ],
    );
  }
}

enum _Action { edit, delete }

class _EntryRow extends ConsumerWidget {
  const new({required this.viewerId, required this.entry, super.key});

  final String viewerId;
  final ImportantPersonEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final related = entry.relatedPersonId == null
        ? null
        : ref.watch(personProvider(entry.relatedPersonId!)).value;
    final name = related != null ? displayLabel(related) : entry.name ?? '';
    final subtitle = [
      if (related?.isArchived ?? false) l10n.person_archivedBadge,
      ?entry.notes,
    ].join(' · ');

    return TestId(
      'link-${entry.linkId}',
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: PersonAvatar(
          testId: 'link-avatar-${entry.linkId}',
          name: name,
          size: PersonAvatarSize.small,
        ),
        title: Text(l10n.link_row(entry.relation.label(context), name)),
        subtitle: subtitle.isEmpty ? null : Text(subtitle),
        onTap: related == null
            ? () => _edit(context, name)
            : () => context.pushNamed(
                RouteNames.person,
                pathParameters: {'personId': related.id},
              ),
        trailing: TestId(
          'link-menu-${entry.linkId}',
          child: PopupMenuButton<_Action>(
            icon: Icon(
              Icons.adaptive.more,
              semanticLabel: l10n.common_moreOptions(name),
            ),
            tooltip: l10n.common_moreOptions(name),
            onSelected: (a) => switch (a) {
              _Action.edit => _edit(context, related == null ? null : name),
              _Action.delete => _delete(context, ref),
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: _Action.edit, child: Text(l10n.person_edit)),
              PopupMenuItem(
                value: _Action.delete,
                child: Text(l10n.common_delete),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, String? targetName) =>
      LinkEditorSheet.show(
        context,
        viewerId: viewerId,
        entry: entry,
        entryTargetName: entry.relatedPersonId == null ? null : targetName,
      );

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(linksControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    await controller.delete(entry.linkId);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: l10n.link_deleted,
          actionLabel: l10n.common_undo,
          actionId: 'btn-undo',
          onAction: () => controller.undoDelete(entry.linkId),
        ),
      );
  }
}
