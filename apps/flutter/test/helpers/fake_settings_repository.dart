import 'dart:async';

import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/reminders/domain/settings_repository.dart';

class FakeSettingsRepository implements SettingsRepository {
  new([this.settings = const ReminderSettings()]);

  ReminderSettings settings;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<ReminderSettings> watchReminderSettings() async* {
    yield settings;
    await for (final _ in _changes.stream) {
      yield settings;
    }
  }

  String? phoneRegion;

  /// App language (ADR-0014); null = the phone's.
  String? language;

  @override
  Stream<String?> watchLanguage() async* {
    yield language;
    await for (final _ in _changes.stream) {
      yield language;
    }
  }

  @override
  Future<void> saveLanguage(String? languageCode) async {
    language = languageCode;
    _changes.add(null);
  }

  @override
  Stream<String?> watchPhoneRegion() async* {
    yield phoneRegion;
    await for (final _ in _changes.stream) {
      yield phoneRegion;
    }
  }

  @override
  Future<void> savePhoneRegion(String? region) async {
    phoneRegion = region;
    _changes.add(null);
  }

  @override
  Future<void> saveReminderSettings(ReminderSettings s) async {
    settings = s;
    _changes.add(null);
  }
}
