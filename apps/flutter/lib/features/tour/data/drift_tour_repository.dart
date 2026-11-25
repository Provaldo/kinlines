import 'package:circles/core/database/app_database.dart';
import 'package:circles/features/tour/domain/tour_repository.dart';

/// [TourRepository] on `app_settings` (F-014: `tour_completed`).
class DriftTourRepository implements TourRepository {
  new(this._db);

  final AppDatabase _db;

  static const completedKey = 'tour_completed';

  @override
  Future<bool> isCompleted() async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(completedKey))).getSingleOrNull();
    return row?.value == 'true';
  }

  @override
  Future<void> markCompleted() => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: completedKey, value: 'true'),
      );
}
