import 'dart:async';

import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/reminders/domain/settings_repository.dart';
import 'package:kinlines/features/settings/domain/appearance.dart';
import 'package:kinlines/features/weekly_plan/domain/weekly_plan.dart';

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

  /// Weekly planning (F-016). Off here so tests of other features don't
  /// see its card or notifications; F-016 tests turn it on (the app's
  /// default is on, see the repository test).
  WeeklyPlanSettings weeklyPlan = const WeeklyPlanSettings(enabled: false);

  @override
  Stream<WeeklyPlanSettings> watchWeeklyPlanSettings() async* {
    yield weeklyPlan;
    await for (final _ in _changes.stream) {
      yield weeklyPlan;
    }
  }

  @override
  Future<void> saveWeeklyPlanSettings(WeeklyPlanSettings s) async {
    weeklyPlan = s;
    _changes.add(null);
  }

  /// App language (ADR-0014); null = the phone's.
  String? language;

  /// Upcoming's view (F-021).
  bool upcomingCalendar = true;

  @override
  Stream<bool> watchUpcomingCalendar() async* {
    yield upcomingCalendar;
    await for (final _ in _changes.stream) {
      yield upcomingCalendar;
    }
  }

  @override
  Future<void> saveUpcomingCalendar({required bool calendar}) async {
    upcomingCalendar = calendar;
    _changes.add(null);
  }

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

  /// Settings → Appearance (F-026).
  AppearanceSettings appearance = defaultAppearance;

  @override
  Stream<AppearanceSettings> watchAppearance() async* {
    yield appearance;
    await for (final _ in _changes.stream) {
      yield appearance;
    }
  }

  @override
  Future<void> saveAppearanceMode(AppearanceMode mode) async {
    appearance = (mode: mode, colorTheme: appearance.colorTheme);
    _changes.add(null);
  }

  @override
  Future<void> saveColorTheme(String? themeId) async {
    appearance = (mode: appearance.mode, colorTheme: themeId);
    _changes.add(null);
  }
}
