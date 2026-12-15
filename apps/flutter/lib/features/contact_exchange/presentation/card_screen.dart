import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_exchange/domain/card_rules.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/presentation/card_qr_panel.dart';
import 'package:kinlines/features/contact_exchange/presentation/my_cards_controller.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:material_ui/material_ui.dart';

enum _Action { edit, setDefault, delete }

/// One of my cards with its QR code and Share (F-015 AC2, AC3). [cardId]
/// null = the default card (People "+" → Share my card).
/// Test id: `screen-card`.
class CardScreen extends ConsumerWidget {
  const new({this.cardId, super.key});

  final String? cardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cards = ref.watch(myCardsProvider).value;
    if (cards == null) return const Scaffold();
    final card = cardId == null
        ? cards.firstOrNull
        : cards.where((c) => c.id == cardId).firstOrNull;
    if (card == null) {
      // People "+" > Share my card before any card exists.
      return TestId(
        'screen-card',
        child: Scaffold(
          appBar: AppBar(title: Text(l10n.cards_title)),
          body: EmptyState(
            testId: 'empty-cards',
            icon: Icons.badge_outlined,
            title: l10n.cards_emptyTitle,
            message: l10n.cards_emptyMessage,
            action: AppButton(
              testId: 'btn-empty-add-card',
              label: l10n.cards_add,
              icon: Icons.add_rounded,
              onPressed: () => context.pushNamed(RouteNames.cardNew),
            ),
          ),
        ),
      );
    }
    final shared = sharedFromMyCard(card);
    final text = Theme.of(context).textTheme;
    final job = [?card.title, ?card.company].join(' · ');

    return TestId(
      'screen-card',
      child: Scaffold(
        appBar: AppBar(
          title: Text(card.label),
          actions: [
            TestId(
              'btn-card-menu',
              child: PopupMenuButton<_Action>(
                icon: Icon(
                  Icons.adaptive.more,
                  semanticLabel: l10n.person_moreOptions,
                ),
                tooltip: l10n.person_moreOptions,
                onSelected: (a) => _onAction(context, ref, card, a),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _Action.edit,
                    child: Text(l10n.cards_edit),
                  ),
                  if (!card.isDefault)
                    PopupMenuItem(
                      key: const Key('menu-card-default'),
                      value: _Action.setDefault,
                      child: Text(l10n.cards_setDefault),
                    ),
                  PopupMenuItem(
                    key: const Key('menu-card-delete'),
                    value: _Action.delete,
                    child: Text(l10n.cards_delete),
                  ),
                ],
              ),
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                shared.fullName,
                textAlign: TextAlign.center,
                style: text.headlineSmall,
              ),
              if (job.isNotEmpty)
                Text(job, textAlign: TextAlign.center, style: text.bodyMedium),
              if (card.note != null)
                Text(
                  card.note!,
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final m in shared.methods)
                    Chip(avatar: Icon(m.kind.icon), label: Text(m.value)),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              CardQrPanel(card: shared),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                testId: 'btn-share-card',
                label: l10n.cards_share,
                icon: Icons.share_outlined,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => shareCard(context, ref, shared),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    MyCard card,
    _Action action,
  ) async {
    final controller = ref.read(myCardsControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final deleted = context.l10n.cards_deleted;
    switch (action) {
      case _Action.edit:
        await context.pushNamed(
          RouteNames.cardEdit,
          pathParameters: {'cardId': card.id},
        );
      case _Action.setDefault:
        await controller.setDefault(card.id);
      case _Action.delete:
        if (context.mounted) context.pop();
        await controller.delete(card.id);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(appSnackBar(message: deleted));
    }
  }
}
