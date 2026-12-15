import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/contact_exchange/data/drift_my_cards_repository.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/domain/my_cards_repository.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'my_cards_controller.g.dart';

@Riverpod(keepAlive: true)
MyCardsRepository myCardsRepository(Ref ref) => DriftMyCardsRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// The user's cards, default first (F-015).
@riverpod
Stream<List<MyCard>> myCards(Ref ref) =>
    ref.watch(myCardsRepositoryProvider).watchCards();

/// Card edits and sharing (F-015). Drafts must be cleaned and validated.
@Riverpod(keepAlive: true)
class MyCardsController extends _$MyCardsController {
  @override
  void build() {}

  MyCardsRepository get _repo => ref.read(myCardsRepositoryProvider);

  Future<MyCard> create(MyCardDraft draft) => _repo.create(draft);

  Future<void> update(String id, MyCardDraft draft) => _repo.update(id, draft);

  Future<void> setDefault(String id) => _repo.setDefault(id);

  Future<void> delete(String id) => _repo.delete(id);
}

/// BR-CARD-02: a card through the share sheet as `<name>.vcf` plus a text
/// version (name, title · company, one line per method) for apps that only
/// take text.
Future<void> shareCard(BuildContext context, WidgetRef ref, SharedCard card) {
  final lines = [
    card.fullName,
    if (card.title != null || card.company != null)
      [?card.title, ?card.company].join(' · '),
    for (final m in card.methods) '${m.kind.label(context)}: ${m.value}',
    ?card.note,
  ];
  return ref
      .read(sharerProvider)
      .shareCard(
        vcard: const VCardCodec().encode(card),
        fileName: '${card.fullName}.vcf',
        text: lines.join('\n'),
      );
}
