import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/circles/presentation/circle_presentation.dart';
import 'package:kinlines/features/circles/presentation/circles_controller.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_editor.dart';
import 'package:kinlines/features/contacts_import/presentation/contacts_import_controller.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/date_presentation.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Add / edit a person (F-001). Test id: `screen-person-form`.
class PersonFormScreen extends ConsumerStatefulWidget {
  const new({this.personId, this.initialCircleId, super.key});

  /// `null` to add a new person.
  final String? personId;

  /// Preselected circle when adding (the list's current circle filter).
  final String? initialCircleId;

  @override
  ConsumerState<PersonFormScreen> createState() => _PersonFormScreenState();
}

class _PersonFormScreenState extends ConsumerState<PersonFormScreen> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _nick = TextEditingController();
  final _notes = TextEditingController();
  final _metWhere = TextEditingController();

  /// F-015: when we met (local day, UTC midnight).
  DateTime? _metOn;
  String? _circleId;
  PersonDraft? _initial;
  final _rows = <ContactRow>[];

  /// Set by "Import from phone" (F-010 AC4); stored on save.
  String? _contactId;
  StoredDate? _birthday;
  List<ContactMethodDraft> _initialMethods = const [];
  var _touched = false;
  var _leaving = false;

  bool get _isNew => widget.personId == null;

  @override
  void dispose() {
    for (final c in [_first, _last, _nick, _notes, _metWhere]) {
      c.dispose();
    }
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  PersonDraft get _draft => PersonDraft(
    firstName: _first.text,
    lastName: _last.text,
    displayName: _nick.text,
    notes: _notes.text,
    circleId: _circleId ?? '',
    metWhere: _metWhere.text,
    metOn: _metOn,
  );

  /// Compares cleaned values so trailing spaces don't count as changes.
  bool get _dirty {
    PersonDraft? clean(PersonDraft? d) => switch (d) {
      null => null,
      final d => switch (validatePerson(d)) {
        PersonValid(:final draft) => draft,
        PersonInvalid() => d,
      },
    };
    return clean(_draft) != clean(_initial) ||
        !_sameMethods(draftsOf(_rows), _initialMethods);
  }

  static bool _sameMethods(
    List<ContactMethodDraft> a,
    List<ContactMethodDraft> b,
  ) =>
      a.length == b.length &&
      [for (final (i, d) in a.indexed) d == b[i]].every((same) => same);

  void _initFrom(
    Person? person,
    List<Circle> circles,
    List<ContactMethod> methods,
  ) {
    if (_initial != null) return;
    _rows.addAll(methods.map(ContactRow.fromMethod));
    _initialMethods = draftsOf(_rows);
    if (person != null) {
      _first.text = person.firstName;
      _last.text = person.lastName ?? '';
      _nick.text = person.displayName ?? '';
      _notes.text = person.notes ?? '';
      _metWhere.text = person.metWhere ?? '';
      _metOn = person.metOn;
      _circleId = person.circleId;
    } else {
      _circleId = widget.initialCircleId ?? circles.firstOrNull?.id;
    }
    _initial = _draft;
  }

  /// Reads the fields at tap time (not a draft captured at build time).
  Future<void> _save() async {
    final draft = switch (validatePerson(_draft)) {
      PersonValid(:final draft) => draft,
      PersonInvalid() => null,
    };
    if (draft == null || !rowsValid(_rows)) return;
    final controller = ref.read(peopleControllerProvider.notifier);
    final methods = ref.read(contactMethodsControllerProvider.notifier);
    final drafts = draftsOf(_rows);
    _leaving = true;
    if (_isNew) {
      final person = await controller.create(draft);
      await methods.saveAll(person.id, drafts);
      if (_contactId case final String contactId) {
        await ref
            .read(contactsImportControllerProvider.notifier)
            .saveImported(
              personId: person.id,
              contactId: contactId,
              methods: const [],
              birthday: _birthday,
            );
      }
      if (!mounted) return;
      context.pushReplacementNamed(
        RouteNames.person,
        pathParameters: {'personId': person.id},
      );
    } else {
      await controller.update(widget.personId!, draft);
      if (!_sameMethods(drafts, _initialMethods)) {
        await methods.saveAll(widget.personId!, drafts);
      }
      if (mounted) context.pop();
    }
  }

  /// AC4: fills the form from one phone contact.
  Future<void> _importFromPhone() async {
    final id = await context.pushNamed<String>(
      RouteNames.importContacts,
      queryParameters: {'pick': '1'},
    );
    if (id == null || !mounted) return;
    final mapped = await ref
        .read(contactsImportControllerProvider.notifier)
        .mapForForm(id, _circleId ?? '');
    if (mapped == null || !mounted) return;
    setState(() {
      _first.text = mapped.person.firstName;
      _last.text = mapped.person.lastName ?? '';
      _nick.text = mapped.person.displayName ?? '';
      for (final r in _rows) {
        r.dispose();
      }
      _rows
        ..clear()
        ..addAll(mapped.methods.map(ContactRow.fromDraft));
      _contactId = id;
      _birthday = mapped.birthday;
      _touched = true;
    });
  }

  Future<void> _pickMetOn() async {
    final now = ref.read(clockProvider).now();
    final picked = await showDatePicker(
      context: context,
      builder: keepTooltipSemantics,
      initialDate: _metOn ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _metOn = DateTime.utc(picked.year, picked.month, picked.day);
        _touched = true;
      });
    }
  }

  Future<void> _confirmDiscard() async {
    if (await askDiscardChanges(context) && mounted) {
      setState(() => _leaving = true);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final circles = [
      for (final c in ref.watch(circlesProvider).value ?? <CircleWithCount>[])
        c.circle,
    ];
    final person = _isNew
        ? null
        : ref.watch(personProvider(widget.personId!)).value;
    final methods = _isNew
        ? const <ContactMethod>[]
        : ref.watch(contactMethodsProvider(widget.personId!)).value;
    final ready =
        circles.isNotEmpty && (_isNew || person != null) && methods != null;
    if (ready) _initFrom(person, circles, methods);

    final validation = validatePerson(_draft);
    final errors = switch (validation) {
      PersonInvalid(:final errors) => errors,
      PersonValid() => const <PersonField, PersonError>{},
    };
    String? errorFor(PersonField f) => switch (errors[f]) {
      PersonError.required when _touched => l10n.form_errorFirstName,
      PersonError.tooLong => l10n.form_errorTooLong(switch (f) {
        PersonField.notes => maxNotesLength,
        PersonField.metWhere => maxMetWhereLength,
        _ => maxNameLength,
      }),
      _ => null,
    };
    void changed(String _) => setState(() => _touched = true);

    return PopScope(
      canPop: _leaving || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmDiscard());
      },
      child: TestId(
        'screen-person-form',
        child: Scaffold(
          appBar: AppBar(
            title: Text(_isNew ? l10n.form_newTitle : l10n.form_editTitle),
          ),
          body: !ready
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (_isNew) ...[
                              AppButton(
                                testId: 'btn-import-from-phone',
                                label: l10n.form_importFromPhone,
                                icon: Icons.contacts_outlined,
                                variant: AppButtonVariant.secondary,
                                onPressed: _importFromPhone,
                              ),
                              if (_birthday != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  l10n.form_birthdayFromPhone,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                              const SizedBox(height: AppSpacing.lg),
                            ],
                            AppTextField(
                              testId: 'field-first-name',
                              label: l10n.form_firstName,
                              controller: _first,
                              autofocus: _isNew,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              errorText: errorFor(PersonField.firstName),
                              onChanged: changed,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              testId: 'field-last-name',
                              label: l10n.form_lastName,
                              controller: _last,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              errorText: errorFor(PersonField.lastName),
                              onChanged: changed,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppTextField(
                              testId: 'field-nickname',
                              label: l10n.form_nickname,
                              helperText: l10n.form_nicknameHelper,
                              controller: _nick,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              errorText: errorFor(PersonField.displayName),
                              onChanged: changed,
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            Text(
                              l10n.form_circle,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              spacing: AppSpacing.sm,
                              children: [
                                for (final c in circles)
                                  CircleChip(
                                    testId: 'form-circle-${c.id}',
                                    label: context.circleName(c),
                                    hue: accentOf(c.color),
                                    selected: c.id == _circleId,
                                    onTap: () =>
                                        setState(() => _circleId = c.id),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            // F-015: where and when we met.
                            AppTextField(
                              testId: 'field-met-where',
                              label: l10n.form_metWhere,
                              controller: _metWhere,
                              maxLength: maxMetWhereLength,
                              textInputAction: TextInputAction.next,
                              errorText: errorFor(PersonField.metWhere),
                              onChanged: changed,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                AppButton(
                                  testId: 'btn-met-on',
                                  label: _metOn == null
                                      ? l10n.form_metOn
                                      : context.storedDateText(
                                          StoredDate(
                                            _metOn!.month,
                                            _metOn!.day,
                                            year: _metOn!.year,
                                          ),
                                        ),
                                  icon: Icons.event_outlined,
                                  variant: AppButtonVariant.secondary,
                                  onPressed: _pickMetOn,
                                ),
                                if (_metOn != null)
                                  TestId(
                                    'btn-clear-met-on',
                                    child: IconButton(
                                      tooltip: l10n.form_metOnClear,
                                      icon: Icon(
                                        Icons.close_rounded,
                                        semanticLabel: l10n.form_metOnClear,
                                      ),
                                      onPressed: () =>
                                          setState(() => _metOn = null),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            ContactMethodsEditor(
                              rows: _rows,
                              onChanged: () => setState(() => _touched = true),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            AppTextField(
                              testId: 'field-notes',
                              label: l10n.form_notes,
                              controller: _notes,
                              multiline: true,
                              errorText: errorFor(PersonField.notes),
                              onChanged: changed,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Polish #21: Save stays in sight below the form (and
                    // above the keyboard and the navigation bar).
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: AppButton(
                          testId: 'btn-save-person',
                          label: l10n.common_save,
                          expand: true,
                          onPressed:
                              validation is PersonValid && rowsValid(_rows)
                              ? _save
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
