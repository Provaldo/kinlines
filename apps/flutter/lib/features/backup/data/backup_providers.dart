import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/backup/data/backup_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'backup_providers.g.dart';

@Riverpod(keepAlive: true)
BackupService backupService(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final keyStore = ref.watch(databaseKeyStoreProvider);
  return BackupService(
    db: db,
    files: ref.watch(backupFilesProvider),
    clock: ref.watch(clockProvider),
    rotateKey: () => keyStore.rotate((key) => rekeyDatabase(db, key)),
    forgetInstallKey: ref.watch(installKeyProvider).delete,
  );
}

/// When the last backup was made (F-013), or null.
@Riverpod(keepAlive: true)
Stream<DateTime?> lastBackup(Ref ref) =>
    ref.watch(backupServiceProvider).watchLastBackup();
