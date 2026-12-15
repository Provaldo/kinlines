import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'phone_region_controller.g.dart';

/// The country picked in Settings, or null for Automatic (ADR-0018).
@Riverpod(keepAlive: true)
Stream<String?> phoneRegionSetting(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchPhoneRegion();

/// BR-CONTACT-04: the region for numbers without a country code: the picked
/// country, else the device's (SIM / network on Android, else the locale).
@Riverpod(keepAlive: true)
Future<String?> phoneRegion(Ref ref) async {
  final picked = await ref.watch(phoneRegionSettingProvider.future);
  return (picked ?? await ref.watch(deviceRegionProvider.future))
      ?.toUpperCase();
}

/// Settings → Country for phone numbers.
@Riverpod(keepAlive: true)
class PhoneRegionController extends _$PhoneRegionController {
  @override
  void build() {}

  /// The region now, for one-off work (import, update). Reads the sources
  /// directly: `ref.read(phoneRegionProvider.future)` would wait forever when
  /// nothing listens to it (Riverpod 3 pauses unlistened providers).
  Future<String?> current() async {
    final picked = await ref
        .read(settingsRepositoryProvider)
        .watchPhoneRegion()
        .first;
    return (picked ?? await ref.read(deviceRegionProvider.future))
        ?.toUpperCase();
  }

  /// null = Automatic.
  Future<void> set(String? region) {
    ref.countUsage(UsageKey.settingPhoneRegion);
    return ref.read(settingsRepositoryProvider).savePhoneRegion(region);
  }
}
