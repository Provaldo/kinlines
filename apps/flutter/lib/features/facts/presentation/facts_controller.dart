import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/facts/data/drift_facts_repository.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/facts/domain/facts_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'facts_controller.g.dart';

@Riverpod(keepAlive: true)
FactsRepository factsRepository(Ref ref) => DriftFactsRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// A person's facts, sorted (BR-FACT-02).
@riverpod
Stream<List<Fact>> facts(Ref ref, String personId) =>
    ref.watch(factsRepositoryProvider).watchFacts(personId);

/// Fact actions (F-003). Drafts must be validated with `validateFact`.
@Riverpod(keepAlive: true)
class FactsController extends _$FactsController {
  @override
  void build() {}

  Future<Fact> create(String personId, FactDraft draft) {
    ref.countUsage(UsageKey.factAdded);
    return ref.read(factsRepositoryProvider).create(personId, draft);
  }

  Future<void> update(String id, FactDraft draft) =>
      ref.read(factsRepositoryProvider).update(id, draft);

  Future<void> delete(String id) =>
      ref.read(factsRepositoryProvider).delete(id);

  Future<void> undoDelete(String id) =>
      ref.read(factsRepositoryProvider).undoDelete(id);
}
