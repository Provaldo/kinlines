import 'package:kinlines/features/goals/domain/goal.dart';

/// Communication goals of circles and people (F-008).
abstract interface class GoalsRepository {
  /// circle id → its goal (a disabled goal = "Off"; missing = none).
  Stream<Map<String, CommunicationGoal>> watchCircleGoals();

  /// person id → their override (disabled = "No goal"; missing = follow the
  /// circle). BR-GOAL-02.
  Stream<Map<String, CommunicationGoal>> watchPersonGoals();

  Future<void> setCircleGoal(String circleId, CommunicationGoal goal);

  /// `null` removes the override ("Circle goal").
  Future<void> setPersonGoal(String personId, CommunicationGoal? goal);
}
