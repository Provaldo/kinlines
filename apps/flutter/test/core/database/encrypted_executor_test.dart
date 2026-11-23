import 'dart:io';

import 'package:circles/core/database/app_database.dart';
import 'package:circles/core/database/encrypted_executor.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

const _key = 'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';
const _wrongKey =
    'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

void main() {
  late Directory tmp;
  late File file;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('circles_db_test');
    file = File(p.join(tmp.path, 'test.db'));
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  test('bundled SQLite is SQLCipher', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);

    expect(db.select('PRAGMA cipher_version;'), isNotEmpty);
  });

  test('the database file is encrypted at rest', () async {
    final db = AppDatabase(openEncryptedExecutor(file, _key));
    await db.customStatement('CREATE TABLE t (v TEXT)');
    await db.customInsert(
      'INSERT INTO t VALUES (?)',
      variables: [Variable.withString('plaintext-marker')],
    );
    await db.close();

    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes), isNot(contains('plaintext-marker')));
  });

  test('opening with the wrong key fails', () async {
    final db = AppDatabase(openEncryptedExecutor(file, _key));
    await db.customStatement('CREATE TABLE t (v TEXT)');
    await db.close();

    final raw = sqlite3.open(file.path);
    addTearDown(raw.close);
    expect(
      () => applyEncryptionKey(raw, _wrongKey),
      throwsA(isA<SqliteException>()),
    );
  });
}
