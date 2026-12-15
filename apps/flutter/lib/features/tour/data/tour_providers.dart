import 'package:drift/native.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/features/tour/data/drift_tour_repository.dart';
import 'package:kinlines/features/tour/domain/tour_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tour_providers.g.dart';

@Riverpod(keepAlive: true)
TourRepository tourRepository(Ref ref) =>
    DriftTourRepository(ref.watch(appDatabaseProvider));

/// The tour's own data store: overrides that replace the user's database,
/// and how to close it afterwards (BR-TOUR-02).
class TourData {
  const new(this.overrides, this.close);

  final List<Override> overrides;
  final Future<void> Function() close;
}

typedef TourDataFactory = Future<TourData> Function();

/// A fresh, empty, in-memory database per tour (ADR-0022): created with the
/// seeded circles and goals of a fresh install, gone when the tour ends.
/// Widget tests override it with fake repositories.
@Riverpod(keepAlive: true)
TourDataFactory tourData(Ref ref) => () async {
  final db = AppDatabase(NativeDatabase.memory());
  return TourData([appDatabaseProvider.overrideWithValue(db)], db.close);
};
