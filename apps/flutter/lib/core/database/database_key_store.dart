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
  static const _keyLengthBytes = 32;

  final FlutterSecureStorage _storage;
  final Random _random;

  /// Returns the key as 64 lowercase hex characters, creating it if needed.
  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final key = List.generate(
      _keyLengthBytes,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await _storage.write(key: storageKey, value: key);
    return key;
  }
}
