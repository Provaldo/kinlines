import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/tour/domain/tour_parts.dart';
import 'package:kinlines/features/tour/domain/tour_repository.dart';

/// [TourRepository] on `app_settings`: `tour_seen` (F-014 change 1), and the
/// v1 `tour_completed`, read as "all seen" (AC11).
class DriftTourRepository implements TourRepository {
  new(this._db);

  final AppDatabase _db;

  static const seenKey = 'tour_seen';

  /// v1 (before change 1): the whole tour was finished or skipped.
  static const legacyCompletedKey = 'tour_completed';

  Future<String?> _read(String key) async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  @override
  Future<Set<TourPart>> seen() async => parseSeenParts(
    await _read(seenKey),
    legacyCompleted: await _read(legacyCompletedKey) == 'true',
  );

  @override
  Future<void> markSeen(Iterable<TourPart> parts) async {
    final all = {...await seen(), ...parts};
    await _db
        .into(_db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: seenKey,
            value: formatSeenParts(all),
          ),
        );
  }
}
