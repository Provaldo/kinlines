import 'package:kinlines/features/contact_exchange/domain/my_card.dart';

/// The user's own cards (F-015). Drafts are cleaned with `cleanCard` and
/// validated with `validateCard` first.
abstract interface class MyCardsRepository {
  /// Cards in the user's order (default first). Reactive.
  Stream<List<MyCard>> watchCards();

  /// The first card becomes the default.
  Future<MyCard> create(MyCardDraft draft);

  Future<void> update(String id, MyCardDraft draft);

  Future<void> setDefault(String id);

  /// Soft delete (BR-DATA-01). Deleting the default makes the next one the
  /// default.
  Future<void> delete(String id);
}
