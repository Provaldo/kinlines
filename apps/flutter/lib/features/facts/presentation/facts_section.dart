import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/facts/domain/fact.dart';
import 'package:circles/features/facts/presentation/fact_editor_sheet.dart';
import 'package:circles/features/facts/presentation/fact_presentation.dart';
import 'package:circles/features/facts/presentation/facts_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// "Facts" on a person page (F-003).
class FactsSection extends ConsumerWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final facts = ref.watch(factsProvider(personId)).value ?? const <Fact>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          l10n.facts_title,
          action: AppButton(
            testId: 'btn-add-fact',
            label: l10n.facts_add,
            icon: Icons.add_rounded,
            variant: AppButtonVariant.text,
            onPressed: () => _edit(context, ref, null),
          ),
        ),
        if (facts.isEmpty)
          Text(
            l10n.facts_empty,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        for (final f in facts) ...[
          FactCard(
            key: ValueKey(f.id),
            testId: 'fact-${f.id}',
            icon: f.type.icon,
            typeLabel: f.type.label(context),
            title: f.title,
            body: f.body,
            pinned: f.pinned,
            sensitive: f.sensitive,
            sensitiveLabel: l10n.fact_sensitiveHidden,
            pinnedLabel: l10n.fact_pinned,
            onTap: () => _edit(context, ref, f),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Fact? fact) async {
    final controller = ref.read(factsControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final result = await FactEditorSheet.show(context, fact: fact);
    switch (result) {
      case FactSaved(:final draft) when fact == null:
        await controller.create(personId, draft);
      case FactSaved(:final draft):
        await controller.update(fact!.id, draft);
      case FactDeleted():
        await controller.delete(fact!.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.fact_deleted),
              action: SnackBarAction(
                key: const Key('btn-undo'),
                label: l10n.common_undo,
                onPressed: () => controller.undoDelete(fact.id),
              ),
            ),
          );
      case null:
        break;
    }
  }
}
