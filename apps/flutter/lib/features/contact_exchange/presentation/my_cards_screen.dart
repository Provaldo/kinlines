import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/presentation/my_cards_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → My cards (F-015). Test id: `screen-my-cards`.
class MyCardsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cards = ref.watch(myCardsProvider);
    void add() => context.pushNamed(RouteNames.cardNew);

    return TestId(
      'screen-my-cards',
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.cards_title)),
        floatingActionButton: TestId(
          'btn-add-card',
          child: FloatingActionButton(
            tooltip: l10n.cards_add,
            onPressed: add,
            child: Icon(Icons.add_rounded, semanticLabel: l10n.cards_add),
          ),
        ),
        body: switch (cards) {
          AsyncData(:final value) when value.isEmpty => EmptyState(
            testId: 'empty-cards',
            icon: Icons.badge_outlined,
            title: l10n.cards_emptyTitle,
            message: l10n.cards_emptyMessage,
            action: AppButton(
              testId: 'btn-empty-add-card',
              label: l10n.cards_add,
              icon: Icons.add_rounded,
              onPressed: add,
            ),
          ),
          AsyncData(:final value) => ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              for (final c in value) ...[
                _CardTile(card: c),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
          AsyncError() => Center(child: Text(l10n.common_error)),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  const new({required this.card});

  final MyCard card;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = [card.firstName, ?card.lastName].join(' ');
    final job = [?card.title, ?card.company].join(' · ');
    return AppCard(
      testId: 'card-${card.id}',
      onTap: () => context.pushNamed(
        RouteNames.card,
        pathParameters: {'cardId': card.id},
      ),
      child: Row(
        children: [
          const Icon(Icons.badge_outlined),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(card.label, style: text.titleMedium),
                Text(name, style: text.bodyMedium),
                if (job.isNotEmpty) Text(job, style: text.bodySmall),
              ],
            ),
          ),
          if (card.isDefault) Chip(label: Text(context.l10n.cards_default)),
        ],
      ),
    );
  }
}
