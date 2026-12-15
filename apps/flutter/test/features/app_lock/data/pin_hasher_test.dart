import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/app_lock/data/pin_hasher.dart';

void main() {
  group('pbkdf2Sha256 (known vectors)', () {
    String run(int c) => [
      for (final b in pbkdf2Sha256('password', utf8.encode('salt'), c))
        b.toRadixString(16).padLeft(2, '0'),
    ].join();

    test('c = 1, 2, 4096', () {
      expect(
        run(1),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        run(2),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
      expect(
        run(4096),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
      );
    });
  });

  group('PinHasher (BR-LOCK-03)', () {
    final hasher = PinHasher(iterations: 10, random: Random(1));

    test('verifies the right PIN only', () async {
      final stored = await hasher.hash('2580');
      expect(stored, startsWith(r'pbkdf2-sha256$10$'));
      expect(stored, isNot(contains('2580')));
      expect(await hasher.verify('2580', stored), isTrue);
      expect(await hasher.verify('2581', stored), isFalse);
      expect(await hasher.verify('25800', stored), isFalse);
    });

    test('salts every hash', () async {
      expect(await hasher.hash('2580'), isNot(await hasher.hash('2580')));
    });

    test('keeps working when the iteration count changes later', () async {
      final stored = await hasher.hash('2580');
      expect(await PinHasher(iterations: 99).verify('2580', stored), isTrue);
    });

    test('rejects malformed stored values', () async {
      for (final bad in [
        '',
        'x',
        r'md5$1$a$b',
        r'pbkdf2-sha256$0$AA==$AA==',
        r'pbkdf2-sha256$5$!!$AA==',
      ]) {
        expect(await hasher.verify('2580', bad), isFalse, reason: bad);
      }
    });
  });
}
