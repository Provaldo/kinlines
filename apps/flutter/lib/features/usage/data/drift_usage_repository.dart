import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/domain/usage_repository.dart';
import 'package:uuid/uuid.dart';

/// [UsageRepository] on `usage_counts` and `app_settings` (F-017, ADR-0023).
class DriftUsageRepository implements UsageRepository {
  new(this._db);

  final AppDatabase _db;

  /// `false` when the user turned counting off (absent = on).
  static const enabledKey = 'usage_enabled';

  /// Local day `YYYY-MM-DD` counting started or was reset.
  static const sinceKey = 'usage_since';

  /// `never` after "Don't ask again" or a share (BR-USAGE-06).
  static const inviteKey = 'usage_invite';

  /// Local day `YYYY-MM-DD` "Not now" was tapped (BR-USAGE-06).
  static const inviteLaterKey = 'usage_invite_later';

  /// The random id of this install's reports.
  static const reportIdKey = 'usage_report_id';

  /// Counting is on (BR-USAGE-04), as a SQL condition.
  static const _isOn =
      "NOT EXISTS (SELECT 1 FROM app_settings WHERE key = '$enabledKey' "
      "AND value = 'false')";

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDay(String? s) {
    final p = s?.split('-').map(int.tryParse).toList();
    if (p == null || p.length != 3 || p.contains(null)) return null;
    return DateTime.utc(p[0]!, p[1]!, p[2]!);
  }

  @override
  Stream<UsageState> watch() => _db
      .customSelect(
        'SELECT day, key, count FROM usage_counts ORDER BY day',
        readsFrom: {_db.usageCounts, _db.appSettings},
      )
      .watch()
      .asyncMap((rows) async {
        final settings = {
          for (final s
              in await (_db.select(_db.appSettings)..where(
                    (s) => s.key.isIn([
                      enabledKey,
                      sinceKey,
                      inviteKey,
                      inviteLaterKey,
                    ]),
                  ))
                  .get())
            s.key: s.value,
        };
        return UsageState(
          enabled: settings[enabledKey] != 'false',
          since: _parseDay(settings[sinceKey]),
          inviteNever: settings[inviteKey] == 'never',
          inviteLater: _parseDay(settings[inviteLaterKey]),
          counts: [
            for (final r in rows)
              if ((
                    UsageKey.fromKey(r.read<String>('key')),
                    _parseDay(r.read<String>('day')),
                  )
                  case (final key?, final day?))
                UsageCount(day: day, key: key, count: r.read<int>('count')),
          ],
        );
      });

  @override
  Future<void> increment(UsageKey key, DateTime day) =>
      _db.transaction(() async {
        await _db.customInsert(
          'INSERT INTO usage_counts (day, key, count) SELECT ?, ?, 1 '
          'WHERE $_isOn '
          'ON CONFLICT (day, key) DO UPDATE SET count = count + 1',
          variables: [
            Variable.withString(_day(day)),
            Variable.withString(key.key),
          ],
          updates: {_db.usageCounts},
        );
        await _db.customInsert(
          'INSERT OR IGNORE INTO app_settings (key, value) '
          "SELECT '$sinceKey', ? WHERE $_isOn",
          variables: [Variable.withString(_day(day))],
          updates: {_db.appSettings},
        );
      });

  @override
  Future<void> setEnabled({required bool enabled}) => enabled
      ? (_db.delete(
          _db.appSettings,
        )..where((s) => s.key.equals(enabledKey))).go()
      : _db
            .into(_db.appSettings)
            .insertOnConflictUpdate(
              AppSettingsCompanion.insert(key: enabledKey, value: 'false'),
            );

  @override
  Future<void> reset(DateTime today) => _db.transaction(() async {
    await _db.delete(_db.usageCounts).go();
    await _db
        .into(_db.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(key: sinceKey, value: _day(today)),
        );
  });

  Future<void> _put(String key, String value) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );

  @override
  Future<void> inviteLater(DateTime today) => _put(inviteLaterKey, _day(today));

  @override
  Future<void> inviteNever() => _put(inviteKey, 'never');

  @override
  Future<String> reportId() => _db.transaction(() async {
    final row = await (_db.select(
      _db.appSettings,
    )..where((s) => s.key.equals(reportIdKey))).getSingleOrNull();
    if (row != null) return row.value;
    final id = const Uuid().v4();
    await _put(reportIdKey, id);
    return id;
  });
}
