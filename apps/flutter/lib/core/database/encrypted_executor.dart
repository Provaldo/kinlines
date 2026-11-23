import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

/// Thrown when the bundled SQLite is not SQLCipher, so we never silently
/// write an unencrypted database.
class EncryptionUnavailableException implements Exception {
  const new();

  @override
  String toString() => 'EncryptionUnavailableException: SQLCipher not linked';
}

/// Applies the SQLCipher key to a freshly opened connection and checks that
/// encryption is really active. [hexKey] must be 64 hex characters.
void applyEncryptionKey(Database db, String hexKey) {
  final cipher = db.select('PRAGMA cipher_version;');
  if (cipher.isEmpty) throw const EncryptionUnavailableException();

  db
    ..execute("PRAGMA key = \"x'$hexKey'\";")
    // Fails fast with "file is not a database" if the key is wrong.
    ..select('SELECT count(*) FROM sqlite_master;');
}

/// Opens the encrypted database file on a background isolate.
QueryExecutor openEncryptedExecutor(File file, String hexKey) =>
    NativeDatabase.createInBackground(
      file,
      setup: (db) => applyEncryptionKey(db, hexKey),
    );
