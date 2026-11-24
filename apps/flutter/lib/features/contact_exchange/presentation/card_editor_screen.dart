import 'dart:async';

import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/contact_exchange/domain/card_rules.dart';
import 'package:circles/features/contact_exchange/domain/my_card.dart';
import 'package:circles/features/contact_exchange/presentation/my_cards_controller.dart';
import 'package:circles/features/contact_methods/presentation/contact_methods_editor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Add / edit one of my cards (F-015 AC1). Test id: `screen-card-form`.
class CardEditorScreen extends ConsumerStatefulWidget {
  const new({this.cardId, super.key});

  /// null = a new card.
  final String? cardId;

  @override
  ConsumerState<CardEditorScreen> createState() => _CardEditorState();
}

class _CardEditorState extends ConsumerState<CardEditorScreen> {
  final _label = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _title = TextEditingController();
  final _company = TextEditingController();
  final _note = TextEditingController();
  final _rows = <ContactRow>[];
  MyCardDraft? _initial;
  var _touched = false;
  var _leaving = false;

  bool get _isNew => widget.cardId == null;

  List<TextEditingController> get _fields => [
    _label,
    _first,
    _last,
    _title,
    _company,
    _note,
  ];

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    for (final r in _rows) {
      r.dispose();
    }
    super.dispose();
  }

  MyCardDraft get _draft => MyCardDraft(
    label: _label.text,
    firstName: _first.text,
    lastName: _last.text,
    title: _title.text,
    company: _company.text,
    note: _note.text,
    methods: draftsOf(_rows),
  );

  bool get _dirty => cleanCard(_draft) != _initial;

  void _initFrom(MyCard? card) {
    if (_initial != null) return;
    if (card != null) {
      _label.text = card.label;
      _first.text = card.firstName;
      _last.text = card.lastName ?? '';
      _title.text = card.title ?? '';
      _company.text = card.company ?? '';
      _note.text = card.note ?? '';
      _rows.addAll(card.methods.map(ContactRow.fromDraft));
    }
    _initial = cleanCard(_draft);
  }

  /// Reads the fields at tap time (forms convention).
  Future<void> _save() async {
    if (validateCard(_draft).isNotEmpty || !rowsValid(_rows)) return;
    final draft = cleanCard(_draft);
    final controller = ref.read(myCardsControllerProvider.notifier);
    _leaving = true;
    if (_isNew) {
      await controller.create(draft);
    } else {
      await controller.update(widget.cardId!, draft);
    }
    if (mounted) context.pop();
  }

  Future<void> _confirmDiscard() async {
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.form_discardTitle),
        actions: [
          AppButton(
            testId: 'btn-keep-editing',
            label: l10n.form_keepEditing,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          AppButton(
            testId: 'btn-discard',
            label: l10n.form_discard,
            variant: AppButtonVariant.destructive,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) {
      setState(() => _leaving = true);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cards = ref.watch(myCardsProvider).value;
    final card = _isNew
        ? null
        : cards?.where((c) => c.id == widget.cardId).firstOrNull;
    final ready = cards != null && (_isNew || card != null);
    if (ready) _initFrom(card);

    final errors = validateCard(_draft);
    String? errorFor(CardField f) => switch (errors[f]) {
      CardError.required when _touched => l10n.cards_errorRequired,
      CardError.tooLong => l10n.form_errorTooLong(switch (f) {
        CardField.label => maxCardLabelLength,
        CardField.note => maxCardNoteLength,
        _ => maxCardFieldLength,
      }),
      _ => null,
    };
    void changed(String _) => setState(() => _touched = true);

    Widget field(
      String id,
      String label,
      TextEditingController c,
      CardField f, {
      String? helper,
      bool words = true,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppTextField(
        testId: id,
        label: label,
        helperText: helper,
        controller: c,
        textCapitalization: words
            ? TextCapitalization.words
            : TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        errorText: errorFor(f),
        onChanged: changed,
      ),
    );

    return PopScope(
      canPop: _leaving || !ready || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmDiscard());
      },
      child: TestId(
        'screen-card-form',
        child: Scaffold(
          appBar: AppBar(
            title: Text(_isNew ? l10n.cards_newTitle : l10n.cards_editTitle),
          ),
          body: !ready
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      field(
                        'field-card-label',
                        l10n.cards_label,
                        _label,
                        CardField.label,
                        helper: l10n.cards_labelHelper,
                      ),
                      field(
                        'field-card-first',
                        l10n.form_firstName,
                        _first,
                        CardField.firstName,
                      ),
                      field(
                        'field-card-last',
                        l10n.form_lastName,
                        _last,
                        CardField.lastName,
                      ),
                      field(
                        'field-card-title',
                        l10n.cards_title_field,
                        _title,
                        CardField.title,
                      ),
                      field(
                        'field-card-company',
                        l10n.cards_company,
                        _company,
                        CardField.company,
                      ),
                      field(
                        'field-card-note',
                        l10n.cards_note,
                        _note,
                        CardField.note,
                        words: false,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ContactMethodsEditor(
                        rows: _rows,
                        onChanged: () => setState(() => _touched = true),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        testId: 'btn-save-card',
                        label: l10n.common_save,
                        expand: true,
                        onPressed: errors.isEmpty && rowsValid(_rows)
                            ? _save
                            : null,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
