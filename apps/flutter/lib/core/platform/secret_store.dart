import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small secrets kept in the platform keystore (Android Keystore / iOS
/// Keychain), outside the database and never in backups (ADR-0020).
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureStorageSecretStore implements SecretStore {
  const new(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
