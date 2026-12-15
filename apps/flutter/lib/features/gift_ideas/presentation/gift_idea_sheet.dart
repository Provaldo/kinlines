import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/presentation/facts_controller.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea_rules.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_ideas_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom sheet to add or edit a person's gift idea (F-022). While adding,
/// ideas noted for anyone else are listed under the field (BR-GIFT-03); Save
/// stays right under the field, so the list never covers it. Returns the
/// validated text (BR-GIFT-01).
class GiftIdeaSheet extends ConsumerStatefulWidget {
  const new({required this.personId, this.idea, super.key});

  final String personId;

  /// `null` to add an idea.
  final GiftIdea? idea;

  static Future<String?> show(
    BuildContext context, {
    required String personId,
    GiftIdea? idea,
  }) => showGuardedSheet<String>(
    context: context,
    builder: (_) => GiftIdeaSheet(personId: personId, idea: idea),
  );

  @override
  ConsumerState<GiftIdeaSheet> createState() => _GiftIdeaSheetState();
}

class _GiftIdeaSheetState extends ConsumerState<GiftIdeaSheet> {
  late final _text = TextEditingController(text: widget.idea?.text);
  var _dirty = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    if (validateGiftIdea(_text.text).text case final text?) {
      Navigator.of(context).pop(text);
    } else {
      setState(() => _dirty = true);
    }
  }

  /// Copies a suggestion into the field; the other person's idea is untouched.
  void _use(String text) => setState(() {
    _text.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  });

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    values: () => _text.text,
    listenable: _text,
    child: _sheet(context),
  );

  Widget _sheet(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final validation = validateGiftIdea(_text.text);
    final error = switch (validation.error) {
      GiftIdeaError.required when _dirty => l10n.giftIdea_errorRequired,
      GiftIdeaError.tooLong => l10n.form_errorTooLong(maxGiftIdeaLength),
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
                widget.idea == null
                    ? l10n.giftIdea_editorNew
                    : l10n.giftIdea_editorEdit,
                style: text.titleLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              testId: 'field-gift-idea',
              label: l10n.giftIdea_field,
              controller: _text,
              maxLength: maxGiftIdeaLength,
              autofocus: widget.idea == null,
              errorText: error,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() => _dirty = true),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              testId: 'btn-save-gift-idea',
              label: l10n.common_save,
              expand: true,
              onPressed: validation.text != null ? _save : null,
            ),
            if (widget.idea == null)
              _Suggestions(
                personId: widget.personId,
                typed: _text.text,
                onTap: _use,
              ),
          ],
        ),
      ),
    );
  }
}

/// BR-GIFT-03: every idea noted for others, grouped, filtered by the field.
class _Suggestions extends ConsumerWidget {
  const new({required this.personId, required this.typed, required this.onTap});

  final String personId;
  final String typed;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pool = ref.watch(allGiftIdeasProvider).value ?? const <GiftIdea>[];
    final facts = ref.watch(factsProvider(personId)).value ?? const <Fact>[];
    final s = giftSuggestions(
      pool: pool,
      personId: personId,
      interests: [
        for (final f in facts)
          if (f.type == FactType.like || f.type == FactType.hope) ...[
            f.body,
            ?f.title,
          ],
      ],
      typed: typed,
    );
    if (s.fitting.isEmpty && s.other.isEmpty) return const SizedBox.shrink();

    var n = 0;
    Widget row(String idea) {
      final id = 'gift-suggestion-${n++}';
      return TestId(
        id,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.redeem_outlined),
          title: Text(idea),
          onTap: () => onTap(idea),
        ),
      );
    }

    Widget header(String title, {IconData? icon}) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
          ],
        ),
      ),
    );

    return TestId(
      'gift-suggestions',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.giftIdea_suggestionsHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (s.fitting.isNotEmpty) ...[
            header(
              l10n.giftIdea_fitsInterests,
              icon: Icons.auto_awesome_outlined,
            ),
            for (final idea in s.fitting) row(idea),
          ],
          if (s.other.isNotEmpty) ...[
            header(l10n.giftIdea_otherIdeas),
            for (final idea in s.other) row(idea),
          ],
        ],
      ),
    );
  }
}
