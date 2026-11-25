import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// PIN hashing for the app lock (ADR-0020, BR-LOCK-03): salted
/// PBKDF2-HMAC-SHA256, run off the UI thread. The stored form is
/// `pbkdf2-sha256$<iterations>$<salt base64>$<hash base64>`, so the
/// iteration count can change later without breaking saved PINs.
class PinHasher {
  new({this.iterations = defaultIterations, Random? random})
    : _random = random ?? Random.secure();

  /// Tuned to roughly a quarter of a second on the Pixel 8 emulator.
  static const defaultIterations = 60000;
  static const _scheme = 'pbkdf2-sha256';
  static const _saltBytes = 16;

  final int iterations;
  final Random _random;

  Future<String> hash(String pin) async {
    final salt = Uint8List.fromList(
      List.generate(_saltBytes, (_) => _random.nextInt(256)),
    );
    final n = iterations;
    final digest = await Isolate.run(() => pbkdf2Sha256(pin, salt, n));
    return [
      _scheme,
      '$n',
      base64.encode(salt),
      base64.encode(digest),
    ].join(r'$');
  }

  /// Whether [pin] matches [stored]; false for anything malformed.
  Future<bool> verify(String pin, String stored) async {
    final parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != _scheme) return false;
    final n = int.tryParse(parts[1]);
    if (n == null || n < 1) return false;
    final Uint8List salt;
    final Uint8List expected;
    try {
      salt = base64.decode(parts[2]);
      expected = base64.decode(parts[3]);
    } on FormatException {
      return false;
    }
    final actual = await Isolate.run(() => pbkdf2Sha256(pin, salt, n));
    return _equal(actual, expected);
  }

  /// Compares without stopping at the first difference.
  static bool _equal(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// PBKDF2-HMAC-SHA256 with a 32-byte result (one block, RFC 8018).
Uint8List pbkdf2Sha256(String password, List<int> salt, int iterations) {
  final hmac = Hmac(sha256, utf8.encode(password));
  var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final out = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out;
}
