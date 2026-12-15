import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/weekly_plan/domain/weekly_plan.dart';

/// App settings storage (ADR-0015: encrypted `app_settings` table).
abstract interface class SettingsRepository {
  /// Current reminder settings (defaults when never saved). Reactive.
  Stream<ReminderSettings> watchReminderSettings();

  Future<void> saveReminderSettings(ReminderSettings settings);

  /// The country picked for phone numbers (ISO code), or null for Automatic
  /// (ADR-0018). Reactive.
  Stream<String?> watchPhoneRegion();

  /// null = Automatic.
  Future<void> savePhoneRegion(String? region);

  /// The app language picked in Settings (language code, e.g. `el`), or null
  /// for the phone's language (ADR-0014). Reactive.
  Stream<String?> watchLanguage();

  /// null = the phone's language.
  Future<void> saveLanguage(String? languageCode);

  /// Weekly planning settings (F-016; defaults when never saved). Reactive.
  Stream<WeeklyPlanSettings> watchWeeklyPlanSettings();

  Future<void> saveWeeklyPlanSettings(WeeklyPlanSettings settings);

  /// Upcoming's view (F-021): true = the calendar (default), false = list.
  /// Reactive.
  Stream<bool> watchUpcomingCalendar();

  Future<void> saveUpcomingCalendar({required bool calendar});
}
