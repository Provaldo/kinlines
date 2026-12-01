import 'package:circles/core/database/app_database.dart';
import 'package:circles/core/utils/day_time.dart';
import 'package:circles/features/circles/data/drift_circles_repository.dart';
import 'package:circles/features/dates/data/drift_dates_repository.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/domain/reminder_offset.dart';
import 'package:circles/features/people/data/drift_people_repository.dart';
import 'package:circles/features/people/domain/person.dart';
import 'package:circles/features/reminders/data/drift_settings_repository.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/weekly_plan/domain/weekly_plan.dart';
import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('settings (app_settings table)', () {
    test('defaults: on, 09:00, permission not asked', () async {
      final repo = DriftSettingsRepository(db);
      expect(
        await repo.watchReminderSettings().first,
        const ReminderSettings(),
      );
    });

    test('saves and emits changes', () async {
      final repo = DriftSettingsRepository(db);
      final done = expectLater(
        repo.watchReminderSettings(),
        emitsInOrder([
          const ReminderSettings(),
          const ReminderSettings(
            enabled: false,
            hour: 18,
            minute: 30,
            permissionAsked: true,
          ),
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await repo.saveReminderSettings(
        const ReminderSettings(
          enabled: false,
          hour: 18,
          minute: 30,
          permissionAsked: true,
        ),
      );
      await done;
    });
  });

  group('circle rules (circles.reminder_rules)', () {
    test('set, read back, reset to defaults', () async {
      final repo = DriftCirclesRepository(db, const Clock());
      final business = (await repo.watchCircles().first)
          .firstWhere((c) => c.circle.defaultKey?.key == 'business')
          .circle;
      expect(business.reminderRules, const ReminderRules());

      const rules = ReminderRules(
        dateOffsets: {
          DateKind.birthday: <ReminderOffset>[],
          DateKind.nameDay: [ReminderOffset(n: 3, unit: ReminderUnit.day)],
        },
        followUps: false,
      );
      await repo.setReminderRules(business.id, rules);
      final read = (await repo.watchCircles().first).firstWhere(
        (c) => c.circle.id == business.id,
      );
      expect(read.circle.reminderRules, rules);

      await repo.setReminderRules(business.id, const ReminderRules());
      final row = await (db.select(
        db.circles,
      )..where((c) => c.id.equals(business.id))).getSingle();
      expect(row.reminderRules, isNull, reason: 'defaults stored as NULL');
    });
  });

  group('date reminders (important_dates.reminders)', () {
    test('null = circle default, [] = off, explicit {n, unit} items', () async {
      final circle = (await db.select(db.circles).get()).first.id;
      final ann = (await DriftPeopleRepository(
        db,
        const Clock(),
      ).create(PersonDraft(firstName: 'Ann', circleId: circle))).id;
      final repo = DriftDatesRepository(db, const Clock());

      final a = await repo.create(
        ann,
        const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 14)),
      );
      final b = await repo.create(
        ann,
        const DateDraft(
          kind: DateKind.anniversary,
          date: StoredDate(5, 1),
          reminders: [],
        ),
      );
      await repo.update(
        a.id,
        const DateDraft(
          kind: DateKind.birthday,
          date: StoredDate(3, 14),
          reminders: [
            ReminderOffset.oneWeek,
            ReminderOffset(n: 2, unit: ReminderUnit.hour),
          ],
        ),
      );
      final dates = {for (final d in await repo.watchDates(ann).first) d.id: d};
      expect(dates[a.id]!.reminders, const [
        ReminderOffset.oneWeek,
        ReminderOffset(n: 2, unit: ReminderUnit.hour),
      ]);
      expect(dates[b.id]!.reminders, isEmpty);

      final rows = {
        for (final r in await db.select(db.importantDates).get())
          r.id: r.reminders,
      };
      expect(rows, {
        a.id: '[{"n":1,"unit":"week"},{"n":2,"unit":"hour"}]',
        b.id: '[]',
      });
    });
  });

  group('F-016 weekly planning settings', () {
    test('defaults: on, Sunday 19:00, never saved', () async {
      final repo = DriftSettingsRepository(db);
      expect(
        await repo.watchWeeklyPlanSettings().first,
        const WeeklyPlanSettings(),
      );
    });

    test('round trip, and clearing the week markers', () async {
      final repo = DriftSettingsRepository(db);
      final s = WeeklyPlanSettings(
        enabled: false,
        weekday: DateTime.saturday,
        time: const DayTime(10, 15),
        lastSavedWeek: DateTime.utc(2027, 3, 8),
        cardDismissedWeek: DateTime.utc(2027, 3, 15),
      );
      await repo.saveWeeklyPlanSettings(s);
      expect(await repo.watchWeeklyPlanSettings().first, s);
      await repo.saveWeeklyPlanSettings(
        s.copyWith(lastSavedWeek: null, cardDismissedWeek: null),
      );
      final after = await repo.watchWeeklyPlanSettings().first;
      expect(after.lastSavedWeek, isNull);
      expect(after.cardDismissedWeek, isNull);
      // Reminder settings are unaffected.
      expect(
        await repo.watchReminderSettings().first,
        const ReminderSettings(),
      );
    });
  });
}
