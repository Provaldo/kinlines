/// Whether the onboarding tour was finished or skipped (F-014, BR-TOUR-01).
abstract interface class TourRepository {
  /// True once the tour was finished (Done) or skipped.
  Future<bool> isCompleted();

  Future<void> markCompleted();
}
