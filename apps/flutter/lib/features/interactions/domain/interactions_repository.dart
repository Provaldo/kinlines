import 'package:kinlines/features/interactions/domain/interaction.dart';

/// Interactions storage (F-005). Drafts are validated with
/// `validateInteraction` first.
abstract interface class InteractionsRepository {
  /// A person's non-deleted interactions, newest first (BR-INT-02). Reactive.
  Stream<List<Interaction>> watchTimeline(String personId);

  /// person id → last contacted (BR-INT-03), for everyone with at least one
  /// non-deleted interaction. Reactive.
  Stream<Map<String, DateTime>> watchLastContacted();

  /// Ids of people with a non-deleted interaction whose `occurred_at` is in
  /// [[from], [to]) (UTC instants). Reactive. F-016 "last week".
  Stream<Set<String>> watchContactedBetween(DateTime from, DateTime to);

  Future<Interaction> create(String personId, InteractionDraft draft);

  Future<void> update(String id, InteractionDraft draft);

  /// Soft delete (BR-INT-06).
  Future<void> delete(String id);

  Future<void> undoDelete(String id);
}
