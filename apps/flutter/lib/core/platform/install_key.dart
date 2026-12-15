import 'package:flutter/services.dart';

/// This install's signing key for usage reports (ADR-0024): ECDSA P-256 made
/// in the phone's secure hardware, never shown, exported or backed up.
/// Overridden in tests with a fake.
abstract interface class InstallKey {
  /// The public key: X.509 SubjectPublicKeyInfo DER, base64. Makes the key
  /// on first use.
  Future<String> publicKey();

  /// ECDSA with SHA-256 over [data], DER-encoded, base64.
  Future<String> sign(Uint8List data);

  /// Forgets the key (Delete all data); the next report makes a new one.
  Future<void> delete();
}

/// Thrown when the key can't be made or used.
class InstallKeyException implements Exception {
  const new(this.reason);

  /// The platform's error class name only: never data or key material.
  final String reason;

  @override
  String toString() => 'InstallKeyException($reason)';
}

/// Android Keystore (`InstallKey.kt`), iOS Secure Enclave
/// (`SceneDelegate.swift`).
class ChannelInstallKey implements InstallKey {
  const new();

  static const _channel = MethodChannel('app.kinlines/device');

  Future<T> _call<T>(String method, [Object? arguments]) async {
    try {
      final value = await _channel.invokeMethod<T>(method, arguments);
      if (value == null && null is! T) throw const InstallKeyException('null');
      return value as T;
    } on MissingPluginException {
      throw const InstallKeyException('unsupported');
    } on PlatformException catch (e) {
      throw InstallKeyException(e.message ?? e.code);
    }
  }

  @override
  Future<String> publicKey() => _call<String>('installKeyPublic');

  @override
  Future<String> sign(Uint8List data) => _call<String>('installKeySign', data);

  @override
  Future<void> delete() => _call<void>('installKeyDelete');
}
