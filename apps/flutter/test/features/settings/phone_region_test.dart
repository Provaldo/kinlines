import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/reminders/data/drift_settings_repository.dart';
import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/settings/presentation/phone_region_controller.dart';

import '../../helpers/fake_settings_repository.dart';

/// ADR-0018 / BR-CONTACT-04: where the region for phone numbers comes from.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('phoneRegionProvider', () {
    Future<String?> regionWith({String? picked, String? device}) {
      final settings = FakeSettingsRepository()..phoneRegion = picked;
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          deviceRegionProvider.overrideWith((ref) async => device),
        ],
      );
      addTearDown(container.dispose);
      container.listen(phoneRegionProvider, (_, _) {});
      return container.read(phoneRegionProvider.future);
    }

    test('a picked country wins over the device', () async {
      expect(await regionWith(picked: 'GR', device: 'US'), 'GR');
    });

    test('Automatic: the device region, upper-cased', () async {
      expect(await regionWith(device: 'gr'), 'GR');
    });

    test('nothing known: null (numbers compared by digits)', () async {
      expect(await regionWith(), isNull);
    });

    test('changing the setting updates the region', () async {
      final settings = FakeSettingsRepository();
      final container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(settings),
          deviceRegionProvider.overrideWith((ref) async => 'US'),
        ],
      );
      addTearDown(container.dispose);
      container.listen(phoneRegionProvider, (_, _) {});
      expect(await container.read(phoneRegionProvider.future), 'US');
      await container.read(phoneRegionControllerProvider.notifier).set('GR');
      await Future<void>.delayed(Duration.zero);
      expect(await container.read(phoneRegionProvider.future), 'GR');
    });
  });

  test('current() works without listeners (one-off reads)', () async {
    final settings = FakeSettingsRepository()..phoneRegion = 'gr';
    final container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settings),
        deviceRegionProvider.overrideWith((ref) async => 'US'),
      ],
    );
    addTearDown(container.dispose);
    final controller = container.read(phoneRegionControllerProvider.notifier);
    expect(await controller.current(), 'GR');
    settings.phoneRegion = null;
    expect(await controller.current(), 'US');
  });

  group('readSimCountry (Android channel)', () {
    const channel = MethodChannel('app.kinlines/device');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('returns the ISO code from the platform', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (call) async => call.method == 'simCountry' ? 'GR' : null,
      );
      expect(await readSimCountry(), 'GR');
    });

    test('no handler (iOS): null', () async {
      expect(await readSimCountry(), isNull);
    });
  });

  group('storage (app_settings phone_region)', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase(NativeDatabase.memory()));
    tearDown(() => db.close());

    test('absent = Automatic; saved; cleared; reminders untouched', () async {
      final repo = DriftSettingsRepository(db);
      expect(await repo.watchPhoneRegion().first, isNull);
      await repo.savePhoneRegion('GR');
      expect(await repo.watchPhoneRegion().first, 'GR');
      await repo.savePhoneRegion(null);
      expect(await repo.watchPhoneRegion().first, isNull);
      expect(
        await repo.watchReminderSettings().first,
        const ReminderSettings(),
      );
    });
  });
}
