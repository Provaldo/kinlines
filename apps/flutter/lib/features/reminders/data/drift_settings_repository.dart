import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/utils/day_time.dart';
import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/reminders/domain/settings_repository.dart';
import 'package:kinlines/features/settings/domain/appearance.dart';
import 'package:kinlines/features/weekly_plan/domain/weekly_plan.dart';

/// [SettingsRepository] on the `app_settings` key-value table.
class DriftSettingsRepository implements SettingsRepository {
  new(this._db);

  final AppDatabase _db;

  static const _enabled = 'reminders_enabled';
  static const _time = 'reminder_time';
  static const _asked = 'reminder_permission_asked';
  static const _summary = 'reach_out_summary';
  static const _region = 'phone_region';
  static const _language = 'app_language';
  static const _upcomingView = 'upcoming_view';
  static const _themeMode = 'theme_mode';
  static const _colorTheme = 'color_theme';
  static const _planEnabled = 'weekly_plan_enabled';
  static const _planDay = 'weekly_plan_day';
  static const _planTime = 'weekly_plan_time';
  static const _planSaved = 'weekly_plan_last_saved';
  static const _planDismissed = 'weekly_plan_card_dismissed';
  static const List<String> _planKeys = [
    _planEnabled,
    _planDay,
    _planTime,
    _planSaved,
    _planDismissed,
  ];

  static String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static DateTime? _parseDay(String? s) {
    final p = s?.split('-').map(int.tryParse).toList();
    if (p == null || p.length != 3 || p.contains(null)) return null;
    return DateTime.utc(p[0]!, p[1]!, p[2]!);
  }

  @override
  Stream<WeeklyPlanSettings> watchWeeklyPlanSettings() =>
      (_db.select(
        _db.appSettings,
      )..where((s) => s.key.isIn(_planKeys))).watch().map((rows) {
        final map = {for (final r in rows) r.key: r.value};
        const defaults = WeeklyPlanSettings();
        final day = int.tryParse(map[_planDay] ?? '');
        return WeeklyPlanSettings(
          enabled: map[_planEnabled] != 'false',
          weekday: day != null && day >= 1 && day <= 7 ? day : defaults.weekday,
          time: DayTime.tryParse(map[_planTime]) ?? defaults.time,
          lastSavedWeek: _parseDay(map[_planSaved]),
          cardDismissedWeek: _parseDay(map[_planDismissed]),
        );
      });

  @override
  Future<void> saveWeeklyPlanSettings(WeeklyPlanSettings s) => _db.transaction(
    () async {
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(_db.appSettings, [
          AppSettingsCompanion.insert(key: _planEnabled, value: '${s.enabled}'),
          AppSettingsCompanion.insert(key: _planDay, value: '${s.weekday}'),
          AppSettingsCompanion.insert(key: _planTime, value: s.time.format()),
          if (s.lastSavedWeek case final w?)
            AppSettingsCompanion.insert(key: _planSaved, value: _day(w)),
          if (s.cardDismissedWeek case final w?)
            AppSettingsCompanion.insert(key: _planDismissed, value: _day(w)),
        ]);
        if (s.lastSavedWeek == null) {
          b.deleteWhere(_db.appSettings, (t) => t.key.equals(_planSaved));
        }
        if (s.cardDismissedWeek == null) {
          b.deleteWhere(_db.appSettings, (t) => t.key.equals(_planDismissed));
        }
      });
    },
  );

  @override
  Stream<ReminderSettings> watchReminderSettings() =>
      _db.select(_db.appSettings).watch().map((rows) {
        final map = {for (final r in rows) r.key: r.value};
        final time = (map[_time] ?? '09:00').split(':');
        return ReminderSettings(
          enabled: map[_enabled] != 'false',
          hour: int.tryParse(time.first) ?? 9,
          minute: int.tryParse(time.last) ?? 0,
          permissionAsked: map[_asked] == 'true',
          reachOutSummary: map[_summary] != 'false',
        );
      });

  @override
  Stream<String?> watchPhoneRegion() =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(_region)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  @override
  Stream<String?> watchLanguage() =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(_language)))
          .watchSingleOrNull()
          .map((row) => row?.value);

  @override
  Future<void> saveLanguage(String? languageCode) => languageCode == null
      ? (_db.delete(
          _db.appSettings,
        )..where((s) => s.key.equals(_language))).go()
      : _db
            .into(_db.appSettings)
            .insertOnConflictUpdate(
              AppSettingsCompanion.insert(key: _language, value: languageCode),
            );

  @override
  Stream<bool> watchUpcomingCalendar() =>
      (_db.select(_db.appSettings)..where((s) => s.key.equals(_upcomingView)))
          .watchSingleOrNull()
          .map((row) => row?.value != 'list');

  @override
  Future<void> saveUpcomingCalendar({required bool calendar}) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(
          key: _upcomingView,
          value: calendar ? 'calendar' : 'list',
        ),
      );

  @override
  Future<void> savePhoneRegion(String? region) => region == null
      ? (_db.delete(_db.appSettings)..where((s) => s.key.equals(_region))).go()
      : _db
            .into(_db.appSettings)
            .insertOnConflictUpdate(
              AppSettingsCompanion.insert(key: _region, value: region),
            );

  @override
  Future<void> saveReminderSettings(ReminderSettings s) => _db.batch((b) {
    String two(int n) => n.toString().padLeft(2, '0');
    b.insertAllOnConflictUpdate(_db.appSettings, [
      AppSettingsCompanion.insert(key: _enabled, value: '${s.enabled}'),
      AppSettingsCompanion.insert(
        key: _time,
        value: '${two(s.hour)}:${two(s.minute)}',
      ),
      AppSettingsCompanion.insert(key: _asked, value: '${s.permissionAsked}'),
      AppSettingsCompanion.insert(key: _summary, value: '${s.reachOutSummary}'),
    ]);
  });

  @override
  Stream<AppearanceSettings> watchAppearance() =>
      (_db.select(_db.appSettings)
            ..where((s) => s.key.isIn([_themeMode, _colorTheme])))
          .watch()
          .map((rows) {
            final values = {for (final r in rows) r.key: r.value};
            return (
              mode: AppearanceMode.parse(values[_themeMode]),
              colorTheme: values[_colorTheme],
            );
          });

  @override
  Future<void> saveAppearanceMode(AppearanceMode mode) =>
      _saveOrRemove(_themeMode, mode.stored);

  @override
  Future<void> saveColorTheme(String? themeId) =>
      _saveOrRemove(_colorTheme, themeId);

  Future<void> _saveOrRemove(String key, String? value) => value == null
      ? (_db.delete(_db.appSettings)..where((s) => s.key.equals(key))).go()
      : _db
            .into(_db.appSettings)
            .insertOnConflictUpdate(
              AppSettingsCompanion.insert(key: key, value: value),
            );
}
