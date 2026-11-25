import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Creates and keeps the SQLCipher key (ADR-0009).
///
/// A random 256-bit key is generated on first launch and stored in the
/// platform keystore (Android Keystore / iOS Keychain). It never leaves the
/// device and is never logged.
class DatabaseKeyStore {
  new(this._storage, {Random? random}) : _random = random ?? Random.secure();

  static const storageKey = 'circles.db.key.v1';

  /// A new key being applied (BR-DATA-02); see [rotate].
  static const pendingKey = 'circles.db.key.pending';
  static const _keyLengthBytes = 32;

  final FlutterSecureStorage _storage;
  final Random _random;

  /// Returns the key as 64 lowercase hex characters, creating it if needed.
  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final key = _newKey();
    await _storage.write(key: storageKey, value: key);
    return key;
  }

  /// A key saved by an interrupted [rotate], if any.
  Future<String?> pending() => _storage.read(key: pendingKey);

  /// Makes [key] the current one (start-up found the database under it).
  Future<void> promote(String key) async {
    await _storage.write(key: storageKey, value: key);
    await _storage.delete(key: pendingKey);
  }

  /// BR-DATA-02: re-encrypts the database under a new random key, so the old
  /// key (and anything left on flash under it) is useless. The new key is
  /// saved as pending first, so an interruption can be recovered at start-up.
  Future<void> rotate(Future<void> Function(String newKey) rekey) async {
    final key = _newKey();
    await _storage.write(key: pendingKey, value: key);
    await rekey(key);
    await promote(key);
  }

  String _newKey() => List.generate(
    _keyLengthBytes,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}
