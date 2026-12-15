import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';

/// Gift ideas storage (F-022). Texts are validated with `validateGiftIdea`
/// first.
abstract interface class GiftIdeasRepository {
  /// Non-deleted ideas of a person, open and given, unsorted. Reactive.
  Stream<List<GiftIdea>> watchIdeas(String personId);

  /// Every non-deleted idea of every person who isn't deleted: the
  /// suggestion pool (BR-GIFT-03) and the Upcoming counts. Reactive.
  Stream<List<GiftIdea>> watchAll();

  Future<GiftIdea> create(String personId, String text);

  Future<void> updateText(String id, String text);

  /// [day] (a local day) marks it given; `null` makes it an idea again.
  Future<void> setGiven(String id, DateTime? day);

  /// Soft delete (BR-DATA-01).
  Future<void> delete(String id);

  Future<void> undoDelete(String id);
}
