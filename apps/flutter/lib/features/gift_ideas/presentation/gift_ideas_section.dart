import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea_rules.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_idea_sheet.dart';
import 'package:kinlines/features/gift_ideas/presentation/gift_ideas_controller.dart';
import 'package:material_ui/material_ui.dart';

enum _Action { edit, givenDate, delete }

/// "Gift ideas" on a person page (F-022): open ideas with a Given checkbox,
/// then the given ones, collapsed (BR-GIFT-02).
class GiftIdeasSection extends ConsumerStatefulWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  ConsumerState<GiftIdeasSection> createState() => _GiftIdeasSectionState();
}

class _GiftIdeasSectionState extends ConsumerState<GiftIdeasSection> {
  var _showGiven = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final ideas = sortGiftIdeas(
      ref.watch(giftIdeasProvider(widget.personId)).value ?? const [],
    );

    return TestId(
      'section-gift-ideas',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            l10n.giftIdeas_title,
            action: AppButton(
              testId: 'btn-add-gift-idea',
              label: l10n.giftIdeas_add,
              icon: Icons.add_rounded,
              variant: AppButtonVariant.text,
              onPressed: _add,
            ),
          ),
          if (ideas.open.isEmpty && ideas.given.isEmpty)
            Text(
              l10n.giftIdeas_empty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final idea in ideas.open) _row(idea),
          if (ideas.given.isNotEmpty) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              // TalkBack: say whether the history is open (F-022 AC6).
              child: MergeSemantics(
                child: Semantics(
                  expanded: _showGiven,
                  child: AppButton(
                    testId: 'btn-gift-history',
                    label: l10n.giftIdeas_history(ideas.given.length),
                    icon: _showGiven
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    variant: AppButtonVariant.text,
                    onPressed: () => setState(() => _showGiven = !_showGiven),
                  ),
                ),
              ),
            ),
            if (_showGiven)
              for (final idea in ideas.given) _row(idea),
          ],
        ],
      ),
    );
  }

  Widget _row(GiftIdea idea) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final given = idea.givenOn;
    return TestId(
      'gift-idea-${idea.id}',
      child: ListTile(
        key: ValueKey(idea.id),
        contentPadding: EdgeInsets.zero,
        leading: TestId(
          'gift-given-${idea.id}',
          child: Checkbox(
            value: idea.isGiven,
            semanticLabel: l10n.giftIdeas_markGiven(idea.text),
            onChanged: (v) => ref
                .read(giftIdeasControllerProvider.notifier)
                .setGiven(idea.id, given: v ?? false),
          ),
        ),
        title: Text(idea.text),
        subtitle: given == null
            ? null
            : Text(
                l10n.giftIdeas_givenOn(DateFormat.yMMMd(locale).format(given)),
              ),
        trailing: TestId(
          'gift-menu-${idea.id}',
          child: PopupMenuButton<_Action>(
            icon: Icon(
              Icons.adaptive.more,
              semanticLabel: l10n.common_moreOptions(idea.text),
            ),
            tooltip: l10n.common_moreOptions(idea.text),
            onSelected: (a) => _run(a, idea),
            itemBuilder: (_) => [
              PopupMenuItem(
                key: Key('gift-edit-${idea.id}'),
                value: _Action.edit,
                child: Text(l10n.giftIdeas_edit),
              ),
              if (idea.isGiven)
                PopupMenuItem(
                  key: Key('gift-given-date-${idea.id}'),
                  value: _Action.givenDate,
                  child: Text(l10n.giftIdeas_changeGivenDate),
                ),
              PopupMenuItem(
                key: Key('gift-delete-${idea.id}'),
                value: _Action.delete,
                child: Text(l10n.common_delete),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _add() async {
    final controller = ref.read(giftIdeasControllerProvider.notifier);
    final text = await GiftIdeaSheet.show(context, personId: widget.personId);
    if (text != null) await controller.create(widget.personId, text);
  }

  Future<void> _run(_Action action, GiftIdea idea) async {
    // Read before awaiting: the page may close meanwhile (snackbar actions).
    final controller = ref.read(giftIdeasControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    switch (action) {
      case _Action.edit:
        final text = await GiftIdeaSheet.show(
          context,
          personId: widget.personId,
          idea: idea,
        );
        if (text != null) await controller.updateText(idea.id, text);
      case _Action.givenDate:
        final today = ref.read(todayProvider);
        final given = idea.givenOn ?? today;
        final picked = await showDatePicker(
          context: context,
          builder: keepTooltipSemantics,
          initialDate: given.isAfter(today) ? today : given,
          firstDate: DateTime(1900),
          lastDate: today, // given, so not in the future
        );
        if (picked != null) {
          await controller.setGivenOn(
            idea.id,
            DateTime.utc(picked.year, picked.month, picked.day),
          );
        }
      case _Action.delete:
        await controller.delete(idea.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            appSnackBar(
              message: l10n.giftIdeas_deleted,
              actionLabel: l10n.common_undo,
              actionId: 'btn-undo',
              onAction: () => controller.undoDelete(idea.id),
            ),
          );
    }
  }
}
