import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/gift_ideas/data/drift_gift_ideas_repository.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_idea_rules.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_ideas_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'gift_ideas_controller.g.dart';

@Riverpod(keepAlive: true)
GiftIdeasRepository giftIdeasRepository(Ref ref) => DriftGiftIdeasRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// A person's gift ideas (BR-GIFT-02).
@riverpod
Stream<List<GiftIdea>> giftIdeas(Ref ref, String personId) =>
    ref.watch(giftIdeasRepositoryProvider).watchIdeas(personId);

/// Every idea of everyone: the suggestion pool (BR-GIFT-03).
@riverpod
Stream<List<GiftIdea>> allGiftIdeas(Ref ref) =>
    ref.watch(giftIdeasRepositoryProvider).watchAll();

/// Open ideas per person (the Upcoming birthday hint).
@riverpod
Map<String, int> openGiftIdeaCount(Ref ref) =>
    openGiftIdeaCounts(ref.watch(allGiftIdeasProvider).value ?? const []);

/// Gift idea actions (F-022). Texts must be validated with
/// `validateGiftIdea`.
@Riverpod(keepAlive: true)
class GiftIdeasController extends _$GiftIdeasController {
  @override
  void build() {}

  GiftIdeasRepository get _repo => ref.read(giftIdeasRepositoryProvider);

  Future<GiftIdea> create(String personId, String text) {
    ref.countUsage(UsageKey.giftIdeaAdded);
    return _repo.create(personId, text);
  }

  Future<void> updateText(String id, String text) => _repo.updateText(id, text);

  /// BR-GIFT-01: given today, or back to an idea.
  Future<void> setGiven(String id, {required bool given}) {
    if (given) ref.countUsage(UsageKey.giftIdeaGiven);
    return _repo.setGiven(id, given ? ref.read(todayProvider) : null);
  }

  /// F-022 change 1: when it was really given (a local day, not after
  /// today).
  Future<void> setGivenOn(String id, DateTime day) => _repo.setGiven(id, day);

  Future<void> delete(String id) => _repo.delete(id);

  Future<void> undoDelete(String id) => _repo.undoDelete(id);
}
