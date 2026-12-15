import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/database_key_store.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage;

void main() {
  late _MockSecureStorage storage;
  late DatabaseKeyStore keyStore;

  setUp(() {
    storage = _MockSecureStorage();
    keyStore = DatabaseKeyStore(storage);
    when(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
  });

  test('creates and stores a 256-bit hex key on first launch', () async {
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((_) async => null);

    final key = await keyStore.getOrCreateKey();

    expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
    verify(() => storage.write(key: DatabaseKeyStore.storageKey, value: key))
        .called(1);
  });

  test('reuses the existing key', () async {
    const existing =
        '00112233445566778899aabbccddeeff00112233445566778899aabbccddeeff';
    when(() => storage.read(key: any(named: 'key')))
        .thenAnswer((_) async => existing);

    expect(await keyStore.getOrCreateKey(), existing);
    verifyNever(
      () => storage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    );
  });

  test(
    'BR-DATA-02: rotate saves the new key as pending before the rekey',
    () async {
      final values = <String, String>{};
      when(() => storage.read(key: any(named: 'key')))
          .thenAnswer((i) async => values[i.namedArguments[#key] as String]);
      when(
        () => storage.write(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenAnswer((i) async {
        values[i.namedArguments[#key] as String] =
            i.namedArguments[#value] as String;
      });
      when(() => storage.delete(key: any(named: 'key'))).thenAnswer((i) async {
        values.remove(i.namedArguments[#key] as String);
      });
      final old = await keyStore.getOrCreateKey();

      String? pendingDuringRekey;
      await keyStore.rotate((k) async {
        pendingDuringRekey = values[DatabaseKeyStore.pendingKey];
        expect(values[DatabaseKeyStore.storageKey], old);
      });
      final now = values[DatabaseKeyStore.storageKey]!;
      expect(now, isNot(old));
      expect(pendingDuringRekey, now);
      expect(await keyStore.pending(), isNull);
    },
  );
}
