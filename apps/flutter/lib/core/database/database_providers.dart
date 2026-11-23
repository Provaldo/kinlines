import 'dart:io';

import 'package:circles/core/database/app_database.dart';
import 'package:circles/core/database/database_key_store.dart';
import 'package:circles/core/database/encrypted_executor.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'database_providers.g.dart';

const _databaseFileName = 'circles.db';

@Riverpod(keepAlive: true)
DatabaseKeyStore databaseKeyStore(Ref ref) =>
    DatabaseKeyStore(const FlutterSecureStorage());

/// The app database. Tests override this with
/// `AppDatabase(NativeDatabase.memory())`.
@Riverpod(keepAlive: true)
Future<AppDatabase> appDatabase(Ref ref) async {
  final key = await ref.watch(databaseKeyStoreProvider).getOrCreateKey();
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, _databaseFileName));

  final db = AppDatabase(openEncryptedExecutor(file, key));
  ref.onDispose(db.close);
  return db;
}
