import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/fact_rules.dart';
import 'package:kinlines/features/facts/presentation/fact_presentation.dart';
import 'package:material_ui/material_ui.dart';

/// What the fact editor returns.
sealed class FactEditorResult {
  const new();
}

final class FactSaved extends FactEditorResult {
  const new(this.draft);

  /// Validated (BR-FACT-01).
  final FactDraft draft;
}

final class FactDeleted extends FactEditorResult {
  const new();
}

/// Bottom sheet to add or edit a fact (F-003).
class FactEditorSheet extends StatefulWidget {
  const new({this.fact, super.key});

  /// `null` to add a fact.
  final Fact? fact;

  static Future<FactEditorResult?> show(BuildContext context, {Fact? fact}) =>
      showGuardedSheet<FactEditorResult>(
        context: context,
        builder: (_) => FactEditorSheet(fact: fact),
      );

  @override
  State<FactEditorSheet> createState() => _FactEditorSheetState();
}

class _FactEditorSheetState extends State<FactEditorSheet> {
  late final _title = TextEditingController(text: widget.fact?.title);
  late final _body = TextEditingController(text: widget.fact?.body);
  late FactType _type = widget.fact?.type ?? FactType.other;
  late bool _pinned = widget.fact?.pinned ?? false;
  late bool _sensitive = widget.fact?.sensitive ?? false;

  /// Until the user flips "Sensitive", it follows the type (BR-FACT-03).
  late var _sensitiveTouched = widget.fact != null;
  var _dirty = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  FactDraft get _draft => FactDraft(
    type: _type,
    title: _title.text,
    body: _body.text,
    pinned: _pinned,
    sensitive: _sensitive,
  );

  void _save() {
    if (validateFact(_draft) case FactValid(:final draft)) {
      Navigator.of(context).pop(FactSaved(draft));
    } else {
      setState(() => _dirty = true);
    }
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    values: () => (_title.text, _body.text, _type, _pinned, _sensitive),
    listenable: Listenable.merge([_title, _body]),
    child: _sheet(context),
  );

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final validation = validateFact(_draft);
    final error = switch (validation) {
      FactInvalid(error: FactError.bodyRequired) when _dirty =>
        l10n.fact_errorBody,
      FactInvalid(error: FactError.tooLong) => l10n.form_errorTooLong(
        maxFactBodyLength,
      ),
      _ => null,
    };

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
                widget.fact == null
                    ? l10n.fact_editorNew
                    : l10n.fact_editorEdit,
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.fact_type, style: text.titleSmall),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final t in FactType.values)
                  AppFilterChip(
                    testId: 'fact-type-${t.key}',
                    label: t.label(context),
                    icon: t.icon,
                    selected: t == _type,
                    onTap: () => setState(() {
                      _type = t;
                      if (!_sensitiveTouched) {
                        _sensitive = isSensitiveByDefault(t);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              testId: 'field-fact-title',
              label: l10n.fact_titleField,
              controller: _title,
              maxLength: maxFactTitleLength,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              testId: 'field-fact-body',
              label: l10n.fact_body,
              controller: _body,
              multiline: true,
              autofocus: widget.fact == null,
              errorText: error,
              onChanged: (_) => setState(() => _dirty = true),
            ),
            const SizedBox(height: AppSpacing.sm),
            TestId(
              'switch-fact-pin',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.fact_pin),
                value: _pinned,
                onChanged: (v) => setState(() => _pinned = v),
              ),
            ),
            TestId(
              'switch-fact-sensitive',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.fact_sensitive),
                subtitle: Text(l10n.fact_sensitiveHelp),
                value: _sensitive,
                onChanged: (v) => setState(() {
                  _sensitive = v;
                  _sensitiveTouched = true;
                }),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              testId: 'btn-save-fact',
              label: l10n.common_save,
              expand: true,
              onPressed: validation is FactValid ? _save : null,
            ),
            if (widget.fact != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppButton(
                testId: 'btn-delete-fact',
                label: l10n.common_delete,
                variant: AppButtonVariant.text,
                expand: true,
                onPressed: () => Navigator.of(context).pop(const FactDeleted()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
