import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/database/encrypted_executor.dart';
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

  test('BR-DATA-02: rekey moves the file to a new key', () async {
    final db = AppDatabase(openEncryptedExecutor(file, _key));
    await db.customStatement('CREATE TABLE t (v TEXT)');
    await db.customStatement("INSERT INTO t VALUES ('kept')");
    await rekeyDatabase(db, _wrongKey);
    await db.close();

    final reopened = AppDatabase(openEncryptedExecutor(file, _wrongKey));
    final rows = await reopened.customSelect('SELECT v FROM t').get();
    expect(rows.single.read<String>('v'), 'kept');
    await reopened.close();

    final old = AppDatabase(openEncryptedExecutor(file, _key));
    await expectLater(old.customSelect('SELECT 1').get(), throwsA(anything));
    await old.close();
  });
}
