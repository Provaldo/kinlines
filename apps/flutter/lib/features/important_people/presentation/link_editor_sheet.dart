import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/facts/presentation/fact_presentation.dart';
import 'package:circles/features/important_people/domain/link_rules.dart';
import 'package:circles/features/important_people/domain/person_link.dart';
import 'package:circles/features/important_people/presentation/links_controller.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/people/domain/person_rules.dart';
import 'package:circles/features/people/presentation/people_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet to add or edit an important person (F-003), from the
/// viewer's point of view. Saves through [LinksController] itself so it can
/// show validation errors (duplicates) before closing. Pops `true` on save.
class LinkEditorSheet extends ConsumerStatefulWidget {
  const new({
    required this.viewerId,
    this.entry,
    this.entryTargetName,
    super.key,
  });

  final String viewerId;

  /// The entry being edited (`null` to add).
  final ImportantPersonEntry? entry;

  /// Display name of the entry's in-app person (when editing).
  final String? entryTargetName;

  static Future<bool?> show(
    BuildContext context, {
    required String viewerId,
    ImportantPersonEntry? entry,
    String? entryTargetName,
  }) => showGuardedSheet<bool>(
    context: context,
    builder: (_) => LinkEditorSheet(
      viewerId: viewerId,
      entry: entry,
      entryTargetName: entryTargetName,
    ),
  );

  @override
  ConsumerState<LinkEditorSheet> createState() => _LinkEditorSheetState();
}

class _LinkEditorSheetState extends ConsumerState<LinkEditorSheet> {
  final _search = TextEditingController();
  late final _notes = TextEditingController(text: widget.entry?.notes);
  late Relation _relation = widget.entry?.relation ?? Relation.friend;

  /// Chosen target: a person in the app, or a free-text name.
  late String? _personId = widget.entry?.relatedPersonId;
  late String? _personName = widget.entryTargetName;
  late String? _freeName = widget.entry?.name;
  String? _error;
  var _query = '';

  /// A reversed entry's target is the link owner and can't change.
  bool get _targetLocked => widget.entry?.isReverse ?? false;

  @override
  void dispose() {
    _search.dispose();
    _notes.dispose();
    super.dispose();
  }

  LinkDraft get _draft => LinkDraft(
    relation: _relation,
    relatedPersonId: _personId,
    name: _personId == null ? _freeName : null,
    notes: _notes.text,
  );

  Future<void> _save() async {
    final l10n = context.l10n;
    final controller = ref.read(linksControllerProvider.notifier);
    final validation = await controller.validate(
      widget.viewerId,
      _draft,
      editing: widget.entry,
    );
    switch (validation) {
      case LinkValid(:final draft):
        if (widget.entry == null) {
          await controller.create(widget.viewerId, draft);
        } else {
          await controller.update(widget.viewerId, widget.entry!, draft);
        }
        if (mounted) Navigator.of(context).pop(true);
      case LinkInvalid(:final error):
        setState(
          () => _error = switch (error) {
            LinkError.duplicate => l10n.link_errorDuplicate,
            LinkError.petNeedsName => l10n.link_errorPet,
            LinkError.tooLong => l10n.form_errorTooLong(maxLinkNameLength),
            LinkError.targetRequired || LinkError.self => l10n.link_errorTarget,
          },
        );
    }
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    values: () => (_notes.text, _relation, _personId, _personName, _freeName),
    listenable: _notes,
    child: _sheet(context),
  );

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final hasTarget = _personId != null || _freeName != null;
    final matches = _query.trim().isEmpty || hasTarget
        ? const <Person>[]
        : (ref
                      .watch(
                        peopleProvider(
                          filter: const AllPeople(),
                          search: _query,
                        ),
                      )
                      .value ??
                  const <Person>[])
              .where((p) => p.id != widget.viewerId)
              .take(5)
              .toList();

    return Padding(
      padding: sheetInsets(context),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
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
                widget.entry == null
                    ? l10n.link_editorNew
                    : l10n.link_editorEdit,
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.link_relation, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final r in Relation.values)
                  AppFilterChip(
                    testId: 'relation-${r.name}',
                    label: r.label(context),
                    selected: r == _relation,
                    onTap: () => setState(() {
                      _relation = r;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (hasTarget)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: PersonAvatar(
                  testId: 'link-target-avatar',
                  name: _personName ?? _freeName!,
                  size: PersonAvatarSize.small,
                ),
                title: Text(_personName ?? _freeName!),
                trailing: _targetLocked
                    ? null
                    : AppButton(
                        testId: 'btn-change-target',
                        label: l10n.link_change,
                        variant: AppButtonVariant.text,
                        onPressed: () => setState(() {
                          _personId = null;
                          _personName = null;
                          _freeName = null;
                          _error = null;
                        }),
                      ),
              )
            else ...[
              AppTextField(
                testId: 'field-link-search',
                label: l10n.link_who,
                prefixIcon: Icons.search_rounded,
                controller: _search,
                textCapitalization: TextCapitalization.words,
                onChanged: (v) => setState(() => _query = v),
              ),
              if (_relation != Relation.pet)
                for (final p in matches)
                  TestId(
                    'link-target-${p.id}',
                    child: ListTile(
                      leading: PersonAvatar(
                        testId: 'link-option-avatar-${p.id}',
                        name: displayLabel(p),
                        size: PersonAvatarSize.small,
                      ),
                      title: Text(displayLabel(p)),
                      onTap: () => setState(() {
                        _personId = p.id;
                        _personName = displayLabel(p);
                        _error = null;
                      }),
                    ),
                  ),
              if (_query.trim().isNotEmpty)
                TestId(
                  'link-use-name',
                  child: ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: Text(l10n.link_useName(_query.trim())),
                    onTap: () => setState(() {
                      _freeName = _query.trim();
                      _error = null;
                    }),
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              testId: 'field-link-notes',
              label: l10n.link_notes,
              controller: _notes,
              multiline: true,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: text.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              testId: 'btn-save-link',
              label: l10n.common_save,
              expand: true,
              onPressed: hasTarget ? _save : null,
            ),
          ],
        ),
      ),
    );
  }
}
