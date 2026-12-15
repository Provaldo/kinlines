import 'dart:io';

import 'package:clock/clock.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/backup_files.dart';
import 'package:kinlines/features/backup/data/backup_engine.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

/// F-013 use cases on top of [BackupEngine]: temporary files, the install
/// id, the last-backup time and the key change of "delete all data".
class BackupService {
  new({
    required AppDatabase db,
    required this._files,
    required this._clock,
    required this._rotateKey,
    this._forgetInstallKey,
  }) : _db = db,
       _engine = BackupEngine(db);

  final AppDatabase _db;
  final BackupFiles _files;
  final Clock _clock;
  final Future<void> Function() _rotateKey;
  final Future<void> Function()? _forgetInstallKey;
  final BackupEngine _engine;

  static const _installKey = 'install_id';
  static const _lastBackupKey = 'last_backup_at';

  /// Tells whether a backup came from this install (BR-BACKUP-03).
  Future<String> installId() async {
    final existing = await _setting(_installKey);
    if (existing != null) return existing;
    final id = const Uuid().v4();
    await _put(_installKey, id);
    return id;
  }

  /// BR-BACKUP-02. Reactive.
  Stream<DateTime?> watchLastBackup() =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(_lastBackupKey)))
          .watchSingleOrNull()
          .map((r) => r == null ? null : DateTime.tryParse(r.value));

  /// AC1: an encrypted backup in the work folder, ready to save or share.
  Future<File> create(String password) async {
    final dir = await _files.workDir();
    final now = _clock.now();
    final file = File(p.join(dir.path, backupFileName(now)));
    await _engine.export(
      file,
      password,
      installId: await installId(),
      now: now,
    );
    return file;
  }

  /// BR-BACKUP-02: after a save or share.
  Future<void> recordBackup(File file) async {
    await _put(_lastBackupKey, _clock.now().toUtc().toIso8601String());
    await _delete(file);
  }

  Future<BackupInfo> inspect(File file, String password) =>
      _engine.inspect(file, password);

  Future<RestoreSummary> merge(
    File file,
    String password, {
    required bool withSettings,
    bool withUsage = false,
  }) async {
    final id = await installId();
    return await _engine.merge(
      file,
      password,
      installId: id,
      withSettings: withSettings,
      withUsage: withUsage,
    );
  }

  Future<RestoreSummary> replace(
    File file,
    String password, {
    required bool withSettings,
    bool withUsage = false,
  }) async {
    final id = await installId();
    return await _engine.replace(
      file,
      password,
      installId: id,
      withSettings: withSettings,
      withUsage: withUsage,
    );
  }

  /// What Replace would erase (the warning names it, F-013).
  Future<({int people, int interactions})> currentCounts() async => (
    people: await _engine.count('people'),
    interactions: await _engine.count('interactions'),
  );

  /// BR-DATA-02 (data part): a fresh, seeded database under a new key.
  Future<void> deleteAll() async {
    await _db.resetToFreshInstall();
    await _rotateKey();
    await cleanUp();
    // ADR-0024: the usage-report signing key goes too; the next report is
    // a new install. Failing here never stops Delete all data.
    try {
      await _forgetInstallKey?.call();
    } on Exception catch (e) {
      AppLogger.error('backup: forgetting the install key failed', error: e);
    }
  }

  /// BR-BACKUP-02: no backup copy is left behind.
  Future<void> cleanUp() async {
    try {
      final dir = await _files.workDir();
      for (final f in dir.listSync()) {
        f.deleteSync(recursive: true);
      }
    } on FileSystemException catch (e) {
      AppLogger.error('backup: cleaning temporary files failed', error: e);
    }
  }

  Future<void> discard(File file) => _delete(file);

  Future<void> _delete(File file) async {
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException catch (e) {
      AppLogger.error('backup: deleting a temporary file failed', error: e);
    }
  }

  Future<String?> _setting(String key) async => (await (_db.select(
    _db.appSettings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> _put(String key, String value) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );
}
