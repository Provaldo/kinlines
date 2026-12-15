import 'package:kinlines/features/tour/domain/tour_parts.dart';

/// Which parts of the onboarding tour were seen (F-014 change 1,
/// BR-TOUR-01).
abstract interface class TourRepository {
  /// Parts finished (Done) or skipped. A finished v1 tour counts as all.
  Future<Set<TourPart>> seen();

  /// Adds [parts] to the seen ones.
  Future<void> markSeen(Iterable<TourPart> parts);
}
