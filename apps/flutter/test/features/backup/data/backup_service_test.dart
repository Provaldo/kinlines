import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/platform/install_key.dart';
import 'package:kinlines/features/backup/data/backup_service.dart';

import '../../../helpers/fake_backup_files.dart';

/// BR-DATA-02 with ADR-0024: Delete all data also forgets the usage-report
/// signing key, so the next report starts a new install.
void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  BackupService service(Future<void> Function() forget) => BackupService(
    db: db,
    files: FakeBackupFiles(),
    clock: const Clock(),
    rotateKey: () async {},
    forgetInstallKey: forget,
  );

  test('Delete all data forgets the install key', () async {
    var forgotten = 0;
    await service(() async => forgotten++).deleteAll();
    expect(forgotten, 1);
  });

  test('a key that cannot be forgotten never stops Delete all data', () async {
    await expectLater(
      service(() async => throw const InstallKeyException('KeyStoreException'))
          .deleteAll(),
      completes,
    );
  });
}
