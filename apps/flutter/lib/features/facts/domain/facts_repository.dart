import 'package:kinlines/features/facts/domain/fact.dart';

/// Facts storage (F-003). Drafts are validated with `validateFact` first.
abstract interface class FactsRepository {
  /// Non-deleted facts of a person, sorted (BR-FACT-02). Reactive.
  Stream<List<Fact>> watchFacts(String personId);

  Future<Fact> create(String personId, FactDraft draft);

  Future<void> update(String id, FactDraft draft);

  /// Soft delete (BR-FACT-04).
  Future<void> delete(String id);

  Future<void> undoDelete(String id);
}
