import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method_rules.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// One editable method in the person form. Owns its text controllers; the
/// form disposes them.
class ContactRow {
  new({
    required this.kind,
    String value = '',
    this.id,
    this.labelKey,
    String? otherLabel,
    this.isPrimary = false,
    this.focus = false,
  }) : value = TextEditingController(text: value),
       otherLabel = TextEditingController(text: otherLabel ?? '');

  factory fromMethod(ContactMethod m) => ContactRow(
    id: m.id,
    kind: m.kind,
    value: m.value,
    labelKey: m.kind.hasPrimary ? m.label : null,
    otherLabel: m.kind == ContactKind.other ? m.label : null,
    isPrimary: m.isPrimary,
  );

  /// From a draft (e.g. an imported phone contact, F-010 AC4).
  factory fromDraft(ContactMethodDraft d) => ContactRow(
    id: d.id,
    kind: d.kind,
    value: d.value,
    labelKey: d.kind.hasPrimary ? d.label : null,
    otherLabel: d.kind == ContactKind.other ? d.label : null,
    isPrimary: d.isPrimary,
  );

  final String? id;
  final ContactKind kind;

  /// Added by hand just now: its field takes the focus.
  final bool focus;
  final TextEditingController value;
  final TextEditingController otherLabel;
  String? labelKey;
  bool isPrimary;

  /// Left empty: not saved (number apps excepted, F-010).
  bool get isBlank => value.text.trim().isEmpty && !kind.usesNumber;

  ContactMethodDraft get draft => ContactMethodDraft(
    id: id,
    kind: kind,
    value: value.text,
    label: kind == ContactKind.other ? otherLabel.text : labelKey,
    isPrimary: isPrimary,
  );

  void dispose() {
    value.dispose();
    otherLabel.dispose();
  }
}

/// What the form saves from [rows]: blank rows dropped, cleaned.
List<ContactMethodDraft> draftsOf(List<ContactRow> rows) => cleanMethods([
  for (final r in rows)
    if (!r.isBlank) r.draft,
]);

/// Whether every non-blank row is valid.
bool rowsValid(List<ContactRow> rows) =>
    rows.every((r) => r.isBlank || validateContactMethod(r.draft) == null);

/// The "Contact" group of the person form (F-010): phones, emails and apps,
/// each with a label chip, primary chip and remove button. Mutates [rows] and
/// calls [onChanged] so the form can rebuild.
class ContactMethodsEditor extends StatelessWidget {
  const new({required this.rows, required this.onChanged, super.key});

  final List<ContactRow> rows;
  final VoidCallback onChanged;

  void _add(ContactKind kind) {
    final row = ContactRow(
      kind: kind,
      focus: true,
      labelKey: switch (kind) {
        ContactKind.phone => MethodLabel.mobile.key,
        ContactKind.email => MethodLabel.home.key,
        _ => null,
      },
    );
    // Keep rows grouped like the person page: after the last of its kind.
    final at = rows.lastIndexWhere((r) => r.kind.index <= kind.index) + 1;
    rows.insert(at, row);
    onChanged();
  }

  void _remove(ContactRow row) {
    rows.remove(row);
    row.dispose();
    onChanged();
  }

  void _setPrimary(ContactRow row) {
    for (final r in rows.where((r) => r.kind == row.kind)) {
      r.isPrimary = identical(r, row);
    }
    onChanged();
  }

  Future<void> _pickApp(BuildContext context) async {
    final kind = await showModalBottomSheet<ContactKind>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  context.l10n.contact_pickAppTitle,
                  style: Theme.of(sheet).textTheme.titleMedium,
                ),
              ),
              for (final k in ContactKind.values.where((k) => k.isApp))
                TestId(
                  'app-option-${k.key}',
                  child: ListTile(
                    leading: Icon(k.icon),
                    title: Text(k.label(sheet)),
                    onTap: () => Navigator.of(sheet).pop(k),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (kind != null) _add(kind);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.contact_title),
        for (final (i, row) in rows.indexed) ...[
          _RowEditor(
            key: ObjectKey(row),
            index: i,
            row: row,
            showPrimary: rows.where((r) => r.kind == row.kind).length > 1,
            onChanged: onChanged,
            onRemove: () => _remove(row),
            onPrimary: () => _setPrimary(row),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            AppButton(
              testId: 'btn-add-phone',
              label: l10n.contact_addPhone,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => _add(ContactKind.phone),
            ),
            AppButton(
              testId: 'btn-add-email',
              label: l10n.contact_addEmail,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => _add(ContactKind.email),
            ),
            AppButton(
              testId: 'btn-add-app',
              label: l10n.contact_addApp,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: () => _pickApp(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _RowEditor extends StatelessWidget {
  const new({
    required this.index,
    required this.row,
    required this.showPrimary,
    required this.onChanged,
    required this.onRemove,
    required this.onPrimary,
    super.key,
  });

  final int index;
  final ContactRow row;
  final bool showPrimary;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kind = row.kind;
    final error = row.isBlank ? null : validateContactMethod(row.draft);
    final helper = switch (kind) {
      ContactKind.whatsapp ||
      ContactKind.viber ||
      ContactKind.signal => l10n.contact_appNumberHelper,
      ContactKind.telegram => l10n.contact_telegramHelper,
      ContactKind.instagram ||
      ContactKind.messenger ||
      ContactKind.facebook ||
      ContactKind.linkedin => l10n.contact_handleHelper,
      _ => null,
    };
    final isNumber =
        kind == ContactKind.phone || (kind.usesNumber && kind != .telegram);

    return TestId(
      'contact-row-$index',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kind == ContactKind.other) ...[
            AppTextField(
              testId: 'field-contact-label-$index',
              label: l10n.contact_otherLabel,
              controller: row.otherLabel,
              maxLength: maxMethodLabelLength,
              textInputAction: TextInputAction.next,
              errorText: error == ContactMethodError.labelRequired
                  ? error!.text(context)
                  : null,
              onChanged: (_) => onChanged(),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppTextField(
            testId: 'field-contact-$index',
            label: kind.label(context),
            prefixIcon: kind.icon,
            controller: row.value,
            autofocus: row.focus,
            maxLength: maxMethodValueLength,
            textCapitalization: TextCapitalization.none,
            keyboardType: switch (kind) {
              ContactKind.email => TextInputType.emailAddress,
              _ when isNumber => TextInputType.phone,
              _ => TextInputType.text,
            },
            helperText: helper,
            errorText: error == null || error == .labelRequired
                ? null
                : error.text(context),
            onChanged: (_) => onChanged(),
          ),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (kind.hasPrimary)
                _LabelChip(index: index, row: row, onChanged: onChanged),
              if (kind.hasPrimary && showPrimary)
                AppFilterChip(
                  testId: 'contact-primary-$index',
                  label: l10n.contact_primary,
                  icon: Icons.star_outline_rounded,
                  selected: row.isPrimary,
                  onTap: onPrimary,
                ),
              TestId(
                'btn-remove-contact-$index',
                child: IconButton(
                  tooltip: l10n.contact_remove(kind.label(context)),
                  icon: Icon(
                    Icons.close_rounded,
                    semanticLabel: l10n.contact_remove(kind.label(context)),
                  ),
                  onPressed: onRemove,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LabelChip extends StatelessWidget {
  const new({required this.index, required this.row, required this.onChanged});

  final int index;
  final ContactRow row;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final current = MethodLabel.fromKey(row.labelKey);
    final text = current?.label(context) ?? row.kind.label(context);
    return TestId(
      'contact-label-$index',
      child: PopupMenuButton<MethodLabel>(
        tooltip: context.l10n.contact_labelTooltip(text),
        onSelected: (l) {
          row.labelKey = l.key;
          onChanged();
        },
        itemBuilder: (_) => [
          for (final l in MethodLabel.values)
            CheckedPopupMenuItem(
              key: Key('label-option-${l.key}'),
              value: l,
              checked: l == current,
              child: Text(l.label(context)),
            ),
        ],
        // The spoken name (ISSUE-015: tooltips are visual only).
        child: Semantics(
          label: context.l10n.contact_labelTooltip(text),
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text, style: Theme.of(context).textTheme.labelLarge),
                const Icon(Icons.arrow_drop_down_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
