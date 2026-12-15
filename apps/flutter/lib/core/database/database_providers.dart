import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/database/database_key_store.dart';
import 'package:kinlines/core/database/encrypted_executor.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'database_providers.g.dart';

const _databaseFileName = 'circles.db';

/// Opens the encrypted app database and verifies the key with one query
/// (drift opens lazily). Called once by `bootstrap()`.
Future<AppDatabase> openAppDatabase(DatabaseKeyStore keyStore) async {
  final key = await keyStore.getOrCreateKey();
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, _databaseFileName));
  final db = AppDatabase(openEncryptedExecutor(file, key));
  try {
    await db.customSelect('SELECT 1').get();
    return db;
  } on Object {
    // A key change (delete all data) was interrupted after the rekey.
    final pending = await keyStore.pending();
    if (pending == null) rethrow;
    await db.close();
    final retry = AppDatabase(openEncryptedExecutor(file, pending));
    await retry.customSelect('SELECT 1').get();
    await keyStore.promote(pending);
    return retry;
  }
}

/// Re-encrypts the open database under [hexKey] (SQLCipher `rekey`).
Future<void> rekeyDatabase(AppDatabase db, String hexKey) =>
    db.customStatement("PRAGMA rekey = \"x'$hexKey'\";");

/// The keystore entry of the database key (ADR-0009). Overridden in tests.
@Riverpod(keepAlive: true)
DatabaseKeyStore databaseKeyStore(Ref ref) =>
    DatabaseKeyStore(const FlutterSecureStorage());

/// The open app database. Overridden in `bootstrap()` with the result of
/// [openAppDatabase], and in tests with `AppDatabase(NativeDatabase.memory())`.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) =>
    throw UnimplementedError('appDatabaseProvider must be overridden');
