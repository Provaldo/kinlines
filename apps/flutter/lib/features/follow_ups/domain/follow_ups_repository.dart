import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/people/domain/person.dart';

/// Follow-ups storage (F-006). Drafts are validated with `validateFollowUp`.
abstract interface class FollowUpsRepository {
  /// A person's open follow-ups, earliest day first. Reactive.
  Stream<List<FollowUp>> watchOpen(String personId);

  /// Open follow-ups of non-archived, non-deleted people with their person
  /// (Upcoming, BR-FU-03). Reactive to people changes too.
  Stream<List<(FollowUp, Person)>> watchOpenActive();

  Future<FollowUp> create(String personId, FollowUpDraft draft);

  Future<void> update(String id, FollowUpDraft draft);

  /// Done / Dismiss (BR-FU-04). [completedBy] links the interaction that
  /// completed it (BR-REM-04).
  Future<void> setStatus(
    String id,
    FollowUpStatus status, {
    String? completedBy,
  });

  /// Undo of Done / Dismiss: back to open, link cleared.
  Future<void> reopen(String id);
}
