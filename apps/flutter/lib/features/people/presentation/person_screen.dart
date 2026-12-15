import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_section.dart';
import 'package:kinlines/features/contacts_import/presentation/contacts_import_controller.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/dates/presentation/dates_section.dart';
import 'package:kinlines/features/facts/presentation/facts_section.dart';
import 'package:kinlines/features/follow_ups/presentation/follow_ups_block.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_ideas_section.dart';
import 'package:kinlines/features/goals/presentation/person_goal.dart';
import 'package:kinlines/features/important_people/presentation/important_people_section.dart';
import 'package:kinlines/features/interactions/presentation/timeline_section.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:kinlines/features/quick_actions/presentation/quick_actions_ui.dart';
import 'package:material_ui/material_ui.dart';

enum _Action { edit, share, updateFromPhone, archive, unarchive, delete }

/// A person's page (F-001 version; later milestones add facts, dates and
/// interactions). Test id: `screen-person-<id>`.
class PersonScreen extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final person = ref.watch(personProvider(personId)).value;
    if (person == null) return const Scaffold();
    final l10n = context.l10n;
    final circle = ref
        .watch(circlesProvider)
        .value
        ?.map((c) => c.circle)
        .where((c) => c.id == person.circleId)
        .firstOrNull;
    final text = Theme.of(context).textTheme;
    final controller = ref.read(peopleControllerProvider.notifier);

    return TestId(
      'screen-person-${person.id}',
      child: Scaffold(
        appBar: AppBar(
          actions: [
            TestId(
              'btn-favorite',
              child: IconButton(
                isSelected: person.isFavorite,
                tooltip: person.isFavorite
                    ? l10n.person_removeFavorite
                    : l10n.person_addFavorite,
                icon: Icon(
                  Icons.star_outline_rounded,
                  semanticLabel: l10n.person_addFavorite,
                ),
                selectedIcon: Icon(
                  Icons.star_rounded,
                  semanticLabel: l10n.person_removeFavorite,
                ),
                onPressed: () => controller.setFavorite(
                  person.id,
                  favorite: !person.isFavorite,
                ),
              ),
            ),
            TestId(
              'btn-person-menu',
              child: PopupMenuButton<_Action>(
                icon: Icon(
                  Icons.adaptive.more,
                  semanticLabel: l10n.person_moreOptions,
                ),
                tooltip: l10n.person_moreOptions,
                onSelected: (a) => _onAction(context, ref, person, a),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _Action.edit,
                    child: Text(l10n.person_edit),
                  ),
                  PopupMenuItem(
                    key: const Key('menu-share-contact'),
                    value: _Action.share,
                    child: Text(l10n.share_contactMenu),
                  ),
                  if (person.phoneContactId != null)
                    PopupMenuItem(
                      key: const Key('menu-update-from-phone'),
                      value: _Action.updateFromPhone,
                      child: Text(l10n.person_updateFromPhone),
                    ),
                  if (person.isArchived)
                    PopupMenuItem(
                      value: _Action.unarchive,
                      child: Text(l10n.person_unarchive),
                    )
                  else
                    PopupMenuItem(
                      value: _Action.archive,
                      child: Text(l10n.person_archive),
                    ),
                  PopupMenuItem(
                    value: _Action.delete,
                    child: Text(l10n.person_delete),
                  ),
                ],
              ),
            ),
          ],
        ),
        // Not a lazy ListView: the page is bounded (timeline shows 5 items)
        // and every section should exist for screen readers and tests.
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: PersonAvatar(
                  testId: 'avatar-${person.id}',
                  name: displayLabel(person),
                  hue: circle == null ? null : accentOf(circle.color),
                  size: PersonAvatarSize.large,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text(
                  displayLabel(person),
                  textAlign: TextAlign.center,
                  style: text.headlineSmall,
                ),
              ),
              // Full name under the nickname, unless it's the same text.
              if (person.displayName != null &&
                  person.displayName !=
                      [person.firstName, ?person.lastName].join(' '))
                Text(
                  [person.firstName, ?person.lastName].join(' '),
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (circle != null)
                    CircleChip(
                      testId: 'person-circle',
                      label: context.circleName(circle),
                      hue: accentOf(circle.color),
                      selected: true,
                    )
                  else
                    // Their circle is turned off (BR-CIRCLE-08).
                    Chip(
                      key: const Key('person-no-circle'),
                      label: Text(l10n.person_noCircle),
                    ),
                  if (person.isArchived)
                    Chip(
                      avatar: const Icon(Icons.inventory_2_outlined),
                      label: Text(l10n.person_archivedBadge),
                    ),
                ],
              ),
              // F-011: call / message under the name.
              PersonQuickActions(person: person),
              LastContactedLine(personId: person.id),
              if (person.metWhere != null || person.metOn != null)
                _MetLine(person: person),
              ContactGoalRow(person: person, circle: circle),
              NextDateHighlight(personId: person.id),
              const SizedBox(height: AppSpacing.xl),
              FollowUpsBlock(personId: person.id),
              const SizedBox(height: AppSpacing.lg),
              TimelineSection(personId: person.id),
              const SizedBox(height: AppSpacing.lg),
              ContactSection(
                personId: person.id,
                onAdd: () => _onAction(context, ref, person, _Action.edit),
              ),
              const SizedBox(height: AppSpacing.lg),
              DatesSection(personId: person.id),
              const SizedBox(height: AppSpacing.lg),
              FactsSection(personId: person.id),
              const SizedBox(height: AppSpacing.lg),
              GiftIdeasSection(personId: person.id),
              const SizedBox(height: AppSpacing.lg),
              ImportantPeopleSection(personId: person.id),
              if (person.notes != null) ...[
                const SizedBox(height: AppSpacing.xl),
                SectionHeader(l10n.person_notes),
                AppCard(
                  testId: 'card-notes',
                  child: SelectableText(person.notes!, style: text.bodyLarge),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    Person person,
    _Action action,
  ) async {
    final controller = ref.read(peopleControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final name = displayLabel(person);
    // Read before awaiting: the page may close meanwhile (snackbar actions).
    final openSettings = ref.read(contactsSourceProvider).openSettings;

    void undoSnack(String message, VoidCallback undo) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        appSnackBar(
          message: message,
          actionLabel: l10n.common_undo,
          actionId: 'btn-undo',
          onAction: undo,
        ),
      );

    switch (action) {
      case _Action.edit:
        await context.pushNamed(
          RouteNames.personEdit,
          pathParameters: {'personId': person.id},
        );
      case _Action.share:
        await context.pushNamed(
          RouteNames.personShare,
          pathParameters: {'personId': person.id},
        );
      case _Action.updateFromPhone:
        final result = await ref
            .read(contactsImportControllerProvider.notifier)
            .updateFromPhone(person);
        final noAccess = result is UpdateNoAccess;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            appSnackBar(
              message: switch (result) {
                UpdateAdded(:final count) => l10n.person_updateAdded(count),
                UpdateNothingNew() => l10n.person_updateNothing,
                UpdateContactGone() => l10n.person_updateGone,
                UpdateNoAccess() => l10n.person_updateNoAccess,
              },
              actionLabel: noAccess ? l10n.common_settings : null,
              actionId: noAccess ? 'btn-open-settings' : null,
              onAction: noAccess ? openSettings : null,
            ),
          );
      case _Action.unarchive:
        await controller.setArchived(person.id, archived: false);
      case _Action.archive:
        await controller.setArchived(person.id, archived: true);
        if (context.mounted) context.pop();
        undoSnack(
          l10n.person_archivedSnack(name),
          () => controller.setArchived(person.id, archived: false),
        );
      case _Action.delete:
        if (context.mounted) context.pop();
        await controller.delete(person.id);
        undoSnack(
          l10n.person_deletedSnack(name),
          () => controller.undoDelete(person.id),
        );
    }
  }
}

/// "Met at Web Summit · Nov 12, 2026" (F-015).
class _MetLine extends StatelessWidget {
  const new({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final on = person.metOn;
    final when = on == null
        ? null
        : context.storedDateText(StoredDate(on.month, on.day, year: on.year));
    final where = person.metWhere;
    final text = switch ((where, when)) {
      (final String w, final String d) => l10n.person_metAtOn(w, d),
      (final String w, null) => l10n.person_metAt(w),
      (null, final String d) => l10n.person_metOn(d),
      (null, null) => '',
    };
    return TestId(
      'person-met',
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
