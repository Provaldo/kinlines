import 'dart:ui';

import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'language_controller.g.dart';

/// The app language picked in Settings, or null for the phone's (ADR-0014).
@Riverpod(keepAlive: true)
Stream<String?> languageSetting(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchLanguage();

/// The setting as read at start-up (`bootstrap()`), so the first frame is
/// already in the picked language. null in tests and on a fresh install.
@Riverpod(keepAlive: true)
String? initialLanguage(Ref ref) => null;

/// The locale the app shows: the picked language, or null to follow the
/// phone (MaterialApp then picks the closest supported one, else English).
@Riverpod(keepAlive: true)
Locale? appLocaleSetting(Ref ref) {
  final setting = ref.watch(languageSettingProvider);
  final code = setting.hasValue
      ? setting.value
      : ref.watch(initialLanguageProvider);
  return code == null ? null : Locale(code);
}

/// Settings → Language.
@Riverpod(keepAlive: true)
class LanguageController extends _$LanguageController {
  @override
  void build() {}

  /// null = the phone's language.
  Future<void> set(String? languageCode) {
    ref.countUsage(UsageKey.settingLanguage);
    return ref.read(settingsRepositoryProvider).saveLanguage(languageCode);
  }
}
