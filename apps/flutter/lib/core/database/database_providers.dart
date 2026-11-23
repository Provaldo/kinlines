import 'dart:io';

import 'package:circles/core/database/app_database.dart';
import 'package:circles/core/database/database_key_store.dart';
import 'package:circles/core/database/encrypted_executor.dart';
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
  await db.customSelect('SELECT 1').get();
  return db;
}

/// The open app database. Overridden in `bootstrap()` with the result of
/// [openAppDatabase], and in tests with `AppDatabase(NativeDatabase.memory())`.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) =>
    throw UnimplementedError('appDatabaseProvider must be overridden');
