import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/reminders/domain/reminder_rules.dart';

/// Thrown when deleting the last remaining circle (BR-CIRCLE-04).
class LastCircleException implements Exception {
  const new();
}

/// Thrown when deleting a circle that still has people without saying where
/// to move them (BR-CIRCLE-02).
class MoveTargetRequiredException implements Exception {
  const new();
}

/// Circles storage (F-002). Name validation (BR-CIRCLE-03) happens before
/// calling this, because uniqueness depends on the localized display names.
abstract interface class CirclesRepository {
  /// Active circles in user order (BR-CIRCLE-06), with people counts
  /// (non-deleted people, archived included), turned-off ones included
  /// (F-020). Emits on every change.
  Stream<List<CircleWithCount>> watchCircles();

  /// Creates a circle at the end of the order.
  Future<Circle> create({required String name, required CircleColor color});

  Future<void> rename(String id, String name);

  Future<void> recolor(String id, CircleColor color);

  /// F-007: defaults are stored as NULL.
  Future<void> setReminderRules(String id, ReminderRules rules);

  /// Turns a circle off or back on (F-020, BR-CIRCLE-08). Throws
  /// [LastCircleException] when it is the last one that's on.
  Future<void> setOff(String id, {required bool off});

  /// Pauses or resumes a circle (F-020, BR-CIRCLE-09).
  Future<void> setPaused(String id, {required bool paused});

  /// Persists the order given by [orderedIds] (all active circle ids).
  Future<void> reorder(List<String> orderedIds);

  /// Soft-deletes the circle. If it has people, [moveTo] is required and they
  /// are moved there in the same transaction. Returns what is needed to undo.
  Future<CircleDeletion> delete(String id, {String? moveTo});

  /// Restores a deleted circle and moves its people back.
  Future<void> undoDelete(CircleDeletion deletion);
}
