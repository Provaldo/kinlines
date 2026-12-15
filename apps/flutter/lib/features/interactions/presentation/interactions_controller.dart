import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/interactions/data/drift_interactions_repository.dart';
import 'package:kinlines/features/interactions/domain/interaction.dart';
import 'package:kinlines/features/interactions/domain/interactions_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'interactions_controller.g.dart';

@Riverpod(keepAlive: true)
InteractionsRepository interactionsRepository(Ref ref) =>
    DriftInteractionsRepository(
      ref.watch(appDatabaseProvider),
      ref.watch(clockProvider),
    );

/// A person's timeline, newest first (BR-INT-02).
@riverpod
Stream<List<Interaction>> timeline(Ref ref, String personId) =>
    ref.watch(interactionsRepositoryProvider).watchTimeline(personId);

/// person id → last contacted (BR-INT-03).
@riverpod
Stream<Map<String, DateTime>> lastContactedMap(Ref ref) =>
    ref.watch(interactionsRepositoryProvider).watchLastContacted();

/// Interaction actions (F-005). Drafts must be validated with
/// `validateInteraction`.
@Riverpod(keepAlive: true)
class InteractionsController extends _$InteractionsController {
  @override
  void build() {}

  InteractionsRepository get _repo => ref.read(interactionsRepositoryProvider);

  Future<Interaction> create(String personId, InteractionDraft draft) {
    ref.countUsage(UsageKey.interactionLogged);
    return _repo.create(personId, draft);
  }

  Future<void> update(String id, InteractionDraft draft) =>
      _repo.update(id, draft);

  Future<void> delete(String id) => _repo.delete(id);

  Future<void> undoDelete(String id) => _repo.undoDelete(id);
}

/// People list sort (F-005): remembered while the app runs.
enum PeopleSort { az, longestSinceContact }

@Riverpod(keepAlive: true)
class PeopleSortSetting extends _$PeopleSortSetting {
  @override
  PeopleSort build() => PeopleSort.az;

  // A setter keeps call sites short: `.state = PeopleSort.az`.
  // ignore: use_setters_to_change_properties
  void set(PeopleSort sort) => state = sort;
}
