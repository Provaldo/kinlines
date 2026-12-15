import 'dart:async';
import 'dart:io';

import 'package:kinlines/features/backup/data/backup_service.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';

/// In-memory [BackupService] for widget tests (no real files or database;
/// the engine has its own tests on real SQLCipher files).
class FakeBackupService implements BackupService {
  new({this.password = 'correct horse', BackupInfo? info})
    : info =
          info ??
          BackupInfo(
            formatVersion: 1,
            schemaVersion: 11,
            createdAt: DateTime.utc(2026, 11, 20, 18, 40),
            installId: 'other-phone',
            counts: const {
              'people': 312,
              'interactions': 1204,
              'follow_ups': 87,
            },
          );

  /// The password backups "have".
  final String password;
  final BackupInfo info;

  /// When set, inspect throws this.
  BackupProblem? openProblem;

  static String _call(String name, bool settings, bool usage) =>
      '$name${settings ? '+settings' : ''}${usage ? '+usage' : ''}';

  /// When true, merge / replace fail (and change nothing).
  bool restoreFails = false;

  final calls = <String>[];
  String? createdWith;
  DateTime? last;
  final _last = StreamController<DateTime?>.broadcast();

  ({int people, int interactions}) current = (people: 5, interactions: 20);

  @override
  Future<String> installId() async => 'this-phone';

  @override
  Stream<DateTime?> watchLastBackup() async* {
    yield last;
    yield* _last.stream;
  }

  @override
  Future<File> create(String password) async {
    calls.add('create');
    createdWith = password;
    // A real (tiny) file, written with sync IO (testWidgets' fake time).
    final dir = Directory.systemTemp.createTempSync('fake_backup');
    return File('${dir.path}/kinlines-backup-2026-11-25.kinlinesbackup')
      ..writeAsStringSync('encrypted');
  }

  @override
  Future<void> recordBackup(File file) async {
    calls.add('record');
    last = DateTime.utc(2026, 11, 25, 9);
    _last.add(last);
  }

  @override
  Future<BackupInfo> inspect(File file, String password) async {
    calls.add('inspect');
    if (openProblem case final p?) throw BackupException(p);
    if (password != this.password) {
      throw const BackupException(BackupProblem.unreadable);
    }
    return info;
  }

  @override
  Future<RestoreSummary> merge(
    File file,
    String password, {
    required bool withSettings,
    bool withUsage = false,
  }) async {
    calls.add(_call('merge', withSettings, withUsage));
    if (restoreFails) throw StateError('boom');
    return const RestoreSummary(peopleAdded: 120, peopleUpdated: 4);
  }

  @override
  Future<RestoreSummary> replace(
    File file,
    String password, {
    required bool withSettings,
    bool withUsage = false,
  }) async {
    calls.add(_call('replace', withSettings, withUsage));
    if (restoreFails) throw StateError('boom');
    return const RestoreSummary(peopleAdded: 312, peopleUpdated: 0);
  }

  @override
  Future<({int people, int interactions})> currentCounts() async => current;

  @override
  Future<void> deleteAll() async => calls.add('deleteAll');

  @override
  Future<void> cleanUp() async => calls.add('cleanUp');

  @override
  Future<void> discard(File file) async => calls.add('discard');
}
