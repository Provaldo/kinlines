import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/domain/reminder_offset.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  String text(
    DateKind kind,
    ReminderOffset offset,
    int daysUntil, {
    String? label,
  }) => toNotification(
    PlannedReminder(
      id: 1,
      sourceId: 's',
      personId: 'p',
      personLabel: 'Ann',
      when: DateTime(2027, 3, 1, 9),
      subject: ReminderSubject.date(
        kind: kind,
        offset: offset,
        daysUntil: daysUntil,
        label: label,
      ),
    ),
    l10n,
  ).title;

  const d = ReminderUnit.day;

  test('BR-REM-03 texts: name + type (custom: its label) + when', () {
    expect(
      text(DateKind.nameDay, ReminderOffset.onTheDay, 0),
      "Ann's name day today",
    );
    expect(
      text(DateKind.anniversary, ReminderOffset.oneWeek, 7),
      "Ann's anniversary in 1 week",
    );
    expect(
      text(DateKind.birthday, const ReminderOffset(n: 3, unit: d), 3),
      "Ann's birthday in 3 days",
    );
    expect(
      text(
        DateKind.custom,
        const ReminderOffset(n: 1, unit: d),
        1,
        label: 'Exam',
      ),
      'Ann: Exam tomorrow',
    );
  });

  test('custom units: hours → tomorrow, months, weeks', () {
    expect(
      text(
        DateKind.birthday,
        const ReminderOffset(n: 2, unit: ReminderUnit.hour),
        1,
      ),
      "Ann's birthday tomorrow",
    );
    expect(
      text(
        DateKind.birthday,
        const ReminderOffset(n: 2, unit: ReminderUnit.month),
        59,
      ),
      "Ann's birthday in 2 months",
    );
    expect(
      text(
        DateKind.birthday,
        const ReminderOffset(n: 2, unit: ReminderUnit.week),
        14,
      ),
      "Ann's birthday in 2 weeks",
    );
  });

  test('payload is the person id; id is kept', () {
    final n = toNotification(
      PlannedReminder(
        id: 42,
        sourceId: 's',
        personId: 'p',
        personLabel: 'Ann',
        when: DateTime(2027, 3, 1, 9),
        subject: const ReminderSubject.followUp(),
      ),
      l10n,
    );
    expect((n.id, n.payload), (42, 'p'));
  });
}
