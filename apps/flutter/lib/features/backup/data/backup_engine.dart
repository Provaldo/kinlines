import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';

/// Backups as SQLCipher files (F-013, ADR-0021), on the app's own database
/// connection: the backup is ATTACHed with a key derived by SQLCipher from
/// the user's password, and copied with plain SQL.
class BackupEngine {
  new(this._db);

  final AppDatabase _db;

  /// Data tables, parents first. `app_settings` is handled on its own.
  static const dataTables = [
    'circles',
    'people',
    'facts',
    'gift_ideas',
    'person_links',
    'important_dates',
    'interactions',
    'follow_ups',
    'communication_goals',
    'contact_methods',
    'my_cards',
  ];

  static const _phoneLinkColumns = {
    'phone_contact_id',
    'phone_contact_synced_at',
  };

  /// Writes a backup of everything to [out] (BR-BACKUP-01, -05), usage
  /// numbers included (BR-USAGE-05).
  Future<void> export(
    File out,
    String password, {
    required String installId,
    required DateTime now,
  }) async {
    if (out.existsSync()) out.deleteSync();
    await _attach(out, password, 'backup');
    try {
      await _db.customSelect("SELECT sqlcipher_export('backup')").get();
      await _db.customStatement(
        'DELETE FROM backup.app_settings WHERE key IN '
        '(${_list(deviceOnlySettingKeys)})',
      );
      final counts = {for (final t in dataTables) t: await _count('main', t)};
      await _db.customStatement(
        'CREATE TABLE backup.backup_info (key TEXT NOT NULL PRIMARY KEY, '
        'value TEXT NOT NULL)',
      );
      final info = {
        'format_version': '$backupFormatVersion',
        'schema_version': '${_db.schemaVersion}',
        'created_at': now.toUtc().toIso8601String(),
        'install_id': installId,
        'counts': jsonEncode(counts),
      };
      for (final MapEntry(:key, :value) in info.entries) {
        await _db.customStatement(
          'INSERT INTO backup.backup_info (key, value) VALUES (?, ?)',
          [key, value],
        );
      }
      await _db.customStatement(
        'PRAGMA backup.user_version = ${_db.schemaVersion}',
      );
    } finally {
      await _detach('backup');
    }
  }

  /// Reads what [file] holds; throws [BackupException] for a wrong password,
  /// a file that isn't a backup, or one from a newer app (BR-BACKUP-06).
  Future<BackupInfo> inspect(File file, String password) async {
    await _attach(file, password, 'restore');
    try {
      return await _readInfo();
    } finally {
      await _detach('restore');
    }
  }

  /// BR-BACKUP-03. [file] must be a private copy: it is changed (circle ids
  /// remapped, phone links dropped) before the merge. [withSettings]: the
  /// backup's settings too (BR-BACKUP-05); [withUsage]: its usage numbers
  /// instead of this phone's (BR-USAGE-05).
  Future<RestoreSummary> merge(
    File file,
    String password, {
    required String installId,
    bool withSettings = false,
    bool withUsage = false,
  }) => _restore(
    file,
    password,
    installId: installId,
    replace: false,
    withSettings: withSettings,
    withUsage: withUsage,
  );

  /// BR-BACKUP-04: all current data replaced by the backup's. [withSettings]:
  /// this phone's settings replaced too (BR-BACKUP-05); [withUsage]: its
  /// usage numbers too (BR-USAGE-05).
  Future<RestoreSummary> replace(
    File file,
    String password, {
    required String installId,
    bool withSettings = false,
    bool withUsage = false,
  }) => _restore(
    file,
    password,
    installId: installId,
    replace: true,
    withSettings: withSettings,
    withUsage: withUsage,
  );

  Future<RestoreSummary> _restore(
    File file,
    String password, {
    required String installId,
    required bool replace,
    required bool withSettings,
    required bool withUsage,
  }) async {
    final work = await _upgradedIfOld(file, password);
    await _attach(work, password, 'restore');
    try {
      final info = await _readInfo();
      final foreign = info.installId != installId;
      late RestoreSummary summary;
      await _db.transaction(() async {
        await _db.customStatement('PRAGMA defer_foreign_keys = ON');
        if (foreign) {
          // F-010 links point at another phone's contacts.
          await _db.customStatement(
            'UPDATE restore.people SET phone_contact_id = NULL, '
            'phone_contact_synced_at = NULL',
          );
        }
        summary = replace
            ? await _replaceAll()
            : await _mergeAll(keepPhoneLinks: foreign);
        if (withSettings) await _restoreSettings(replace: replace);
        if (withUsage && info.hasUsage) await _restoreUsage();
      });
      _db.markTablesUpdated(_db.allTables);
      return summary;
    } finally {
      await _detach('restore');
      if (work.path != file.path && work.existsSync()) work.deleteSync();
    }
  }

  Future<RestoreSummary> _replaceAll() async {
    for (final t in dataTables) {
      await _db.customStatement('DELETE FROM main.$t');
      final cols = await _columns(t);
      await _db.customStatement(
        'INSERT INTO main.$t ($cols) SELECT $cols FROM restore.$t',
      );
    }
    return RestoreSummary(
      peopleAdded: await _count('main', 'people'),
      peopleUpdated: 0,
    );
  }

  /// BR-BACKUP-05: the backup's settings, never this phone's security /
  /// device ones. Replace drops the other current settings first; Merge keeps
  /// those the backup doesn't have. Usage settings go with the usage numbers.
  Future<void> _restoreSettings({required bool replace}) async {
    final deviceOnly = _list({...deviceOnlySettingKeys, ...usageSettingKeys});
    if (replace) {
      await _db.customStatement(
        'DELETE FROM main.app_settings WHERE key NOT IN ($deviceOnly)',
      );
    }
    await _db.customStatement(
      'INSERT OR REPLACE INTO main.app_settings (key, value) '
      'SELECT key, value FROM restore.app_settings '
      'WHERE key NOT IN ($deviceOnly)',
    );
  }

  /// BR-USAGE-05: the backup's usage numbers replace this phone's, on Merge
  /// too (adding them up would double a phone's own backup).
  Future<void> _restoreUsage() async {
    final keys = _list(usageSettingKeys);
    await _db.customStatement('DELETE FROM main.usage_counts');
    await _db.customStatement(
      'INSERT INTO main.usage_counts SELECT * FROM restore.usage_counts',
    );
    await _db.customStatement(
      'DELETE FROM main.app_settings WHERE key IN ($keys)',
    );
    await _db.customStatement(
      'INSERT INTO main.app_settings (key, value) '
      'SELECT key, value FROM restore.app_settings WHERE key IN ($keys)',
    );
  }

  Future<RestoreSummary> _mergeAll({required bool keepPhoneLinks}) async {
    await _remapDefaultCircles();
    final defaultCard = await _db
        .customSelect('SELECT id FROM main.my_cards WHERE is_default = 1')
        .map((r) => r.read<String>('id'))
        .getSingleOrNull();

    var peopleAdded = 0;
    var peopleUpdated = 0;
    for (final t in dataTables) {
      // Goals are one per owner, whatever their ids (UNIQUE owner).
      final match = t == 'communication_goals'
          ? ['owner_type', 'owner_id']
          : ['id'];
      final on = match.map((c) => 'm.$c = r.$c').join(' AND ');
      final columns = await _columnList(t);
      final updatable = [
        for (final c in columns)
          if (!match.contains(c) &&
              c != 'id' &&
              !(t == 'people' &&
                  keepPhoneLinks &&
                  _phoneLinkColumns.contains(c)))
            c,
      ];
      final set = updatable.join(', ');
      final updated = await _db.customUpdate(
        'UPDATE main.$t AS m SET ($set) = '
        '(SELECT $set FROM restore.$t AS r WHERE $on) '
        'WHERE EXISTS (SELECT 1 FROM restore.$t AS r WHERE $on AND '
        '(julianday(r.updated_at) > julianday(m.updated_at) OR '
        // A row never changed here (e.g. a freshly seeded default circle or
        // goal) gives way to the backup's version (BR-BACKUP-03).
        '(m.updated_at = m.created_at AND r.updated_at <> m.updated_at)))',
      );
      final cols = columns.join(', ');
      final added = await _db.customUpdate(
        'INSERT INTO main.$t ($cols) SELECT $cols FROM restore.$t AS r '
        'WHERE NOT EXISTS (SELECT 1 FROM main.$t AS m WHERE $on)',
      );
      if (t == 'people') {
        peopleAdded = added;
        peopleUpdated = updated;
      }
    }
    if (defaultCard != null) {
      await _db.customStatement(
        'UPDATE main.my_cards SET is_default = (id = ?)',
        [defaultCard],
      );
    }
    return RestoreSummary(
      peopleAdded: peopleAdded,
      peopleUpdated: peopleUpdated,
    );
  }

  /// Each install seeds its own default circles; match them by key.
  Future<void> _remapDefaultCircles() async {
    final pairs = await _db
        .customSelect(
          'SELECT r.id AS rid, MIN(m.id) AS mid FROM restore.circles r '
          'JOIN main.circles m ON m.default_key = r.default_key '
          'WHERE r.default_key IS NOT NULL AND r.id <> m.id GROUP BY r.id',
        )
        .get();
    for (final p in pairs) {
      final args = [p.read<String>('mid'), p.read<String>('rid')];
      await _db.customStatement(
        'UPDATE restore.people SET circle_id = ? WHERE circle_id = ?',
        args,
      );
      await _db.customStatement(
        'UPDATE restore.communication_goals SET owner_id = ? '
        "WHERE owner_type = 'circle' AND owner_id = ?",
        args,
      );
      await _db.customStatement(
        'UPDATE restore.circles SET id = ? WHERE id = ?',
        args,
      );
    }
  }

  /// BR-BACKUP-06: an older backup is upgraded by the app's migrations on a
  /// temporary copy first.
  Future<File> _upgradedIfOld(File file, String password) async {
    final info = await inspect(file, password);
    if (info.schemaVersion == _db.schemaVersion) return file;
    final copy = await file.copy('${file.path}.upgrade');
    final old = AppDatabase(
      NativeDatabase(
        copy,
        setup: (db) => db.execute('PRAGMA key = ${_quote(password)}'),
      ),
    );
    try {
      await old.customSelect('SELECT 1').get(); // runs the migrations
    } finally {
      await old.close();
    }
    return copy;
  }

  Future<BackupInfo> _readInfo() async {
    final Map<String, String> map;
    try {
      final rows = await _db
          .customSelect('SELECT key, value FROM restore.backup_info')
          .get();
      map = {
        for (final r in rows) r.read<String>('key'): r.read<String>('value'),
      };
    } on SqliteException {
      throw const BackupException(BackupProblem.unreadable);
    }
    final format = int.tryParse(map['format_version'] ?? '');
    final schema = int.tryParse(map['schema_version'] ?? '');
    final created = DateTime.tryParse(map['created_at'] ?? '');
    if (format == null || schema == null || created == null) {
      throw const BackupException(BackupProblem.unreadable);
    }
    if (format > backupFormatVersion || schema > _db.schemaVersion) {
      throw const BackupException(BackupProblem.tooNew);
    }
    final counts = <String, int>{};
    try {
      (jsonDecode(map['counts'] ?? '{}') as Map<String, dynamic>).forEach(
        (k, v) => counts[k] = v is int ? v : 0,
      );
    } on FormatException {
      // Counts are only shown; a backup without them still restores.
    }
    return BackupInfo(
      formatVersion: format,
      schemaVersion: schema,
      createdAt: created.toUtc(),
      installId: map['install_id'] ?? '',
      counts: counts,
      hasUsage: await _hasUsage(),
    );
  }

  /// BR-USAGE-05: backups made before F-017 change 6 have no usage numbers
  /// (no `usage_since`; older schemas no usage table at all).
  Future<bool> _hasUsage() async {
    try {
      final row = await _db
          .customSelect(
            'SELECT 1 FROM restore.app_settings '
            "WHERE key = 'usage_since' LIMIT 1",
          )
          .getSingleOrNull();
      return row != null;
    } on SqliteException {
      return false;
    }
  }

  Future<void> _attach(File file, String password, String name) async {
    // A schema left attached by an earlier step makes ATTACH fail
    // ("already in use"), which looked like a bad backup (ISSUE-017).
    await _detach(name);
    try {
      await _db.customStatement(
        'ATTACH DATABASE ${_quote(file.path)} AS $name KEY ${_quote(password)}',
      );
    } on SqliteException catch (e) {
      // Not a database at all (e.g. a text file). Only the error's kind is
      // logged: its text holds the password.
      AppLogger.error('backup: attach failed (${e.extendedResultCode})');
      throw const BackupException(BackupProblem.unreadable);
    }
    try {
      // SQLCipher reads the first page only now: a wrong key fails here.
      await _db.customSelect('SELECT count(*) FROM $name.sqlite_master').get();
    } on SqliteException {
      await _detach(name);
      throw const BackupException(BackupProblem.unreadable);
    }
  }

  Future<void> _detach(String name) async {
    if (!await isAttached(name)) return;
    try {
      await _db.customStatement('DETACH DATABASE $name');
    } on SqliteException catch (e) {
      // Still attached: the next ATTACH would fail (ISSUE-017).
      AppLogger.error('backup: detach failed', error: e);
    }
  }

  /// Whether a backup schema ([name]) is attached to the app's connection.
  Future<bool> isAttached(String name) async {
    final rows = await _db.customSelect('PRAGMA database_list').get();
    return rows.any((r) => r.read<String>('name') == name);
  }

  /// Rows of [table] in the app's data, deleted ones not counted.
  Future<int> count(String table) => _count('main', table);

  Future<int> _count(String schema, String table) async {
    final row = await _db
        .customSelect(
          'SELECT count(*) AS n FROM $schema.$table WHERE deleted_at IS NULL',
        )
        .getSingle();
    return row.read<int>('n');
  }

  Future<List<String>> _columnList(String table) async => [
    for (final r
        in await _db.customSelect('PRAGMA main.table_info($table)').get())
      r.read<String>('name'),
  ];

  Future<String> _columns(String table) async =>
      (await _columnList(table)).join(', ');

  static String _quote(String s) => "'${s.replaceAll("'", "''")}'";

  static String _list(Iterable<String> values) => values.map(_quote).join(', ');
}
