import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/domain/reminder_offset.dart';
import 'package:kinlines/features/reminders/domain/reminders.dart';
import 'package:kinlines/features/reminders/presentation/reminders_controller.dart';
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

  test('BR-REM-03 texts: type + when, never the name or label', () {
    expect(
      text(DateKind.nameDay, ReminderOffset.onTheDay, 0),
      'A name day today',
    );
    expect(
      text(DateKind.anniversary, ReminderOffset.oneWeek, 7),
      'An anniversary in 1 week',
    );
    expect(
      text(DateKind.birthday, const ReminderOffset(n: 3, unit: d), 3),
      'A birthday in 3 days',
    );
    expect(
      text(
        DateKind.custom,
        const ReminderOffset(n: 1, unit: d),
        1,
        label: 'Exam',
      ),
      'An important date tomorrow',
    );
  });

  test('custom units: hours → tomorrow, months, weeks', () {
    expect(
      text(
        DateKind.birthday,
        const ReminderOffset(n: 2, unit: ReminderUnit.hour),
        1,
      ),
      'A birthday tomorrow',
    );
    expect(
      text(
        DateKind.birthday,
        const ReminderOffset(n: 2, unit: ReminderUnit.month),
        59,
      ),
      'A birthday in 2 months',
    );
    expect(
      text(
        DateKind.birthday,
        const ReminderOffset(n: 2, unit: ReminderUnit.week),
        14,
      ),
      'A birthday in 2 weeks',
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
    expect(n.title, 'A reconnect for today');
    expect(n.title, isNot(contains('Ann')));
  });
}
