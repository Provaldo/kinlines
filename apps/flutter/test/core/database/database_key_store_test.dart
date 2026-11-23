import 'package:circles/core/database/database_key_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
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
}
