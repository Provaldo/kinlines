import 'package:circles/core/l10n/l10n.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:circles/features/reminders/presentation/reminders_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  String text(ReminderSubject subject) => toNotification(
    PlannedReminder(
      id: 1,
      sourceId: 's',
      personId: 'p',
      personLabel: 'Ann',
      when: DateTime(2027, 3, 1, 9),
      subject: subject,
    ),
    l10n,
  ).title;

  test('BR-REM-03 texts: name + type (custom: its label)', () {
    expect(
      text(const ReminderSubject.date(kind: DateKind.nameDay, daysBefore: 0)),
      "Ann's name day today",
    );
    expect(
      text(
        const ReminderSubject.date(kind: DateKind.anniversary, daysBefore: 7),
      ),
      "Ann's anniversary in 1 week",
    );
    expect(
      text(const ReminderSubject.date(kind: DateKind.birthday, daysBefore: 3)),
      "Ann's birthday in 3 days",
    );
    expect(
      text(
        const ReminderSubject.date(
          kind: DateKind.custom,
          daysBefore: 1,
          label: 'Exam',
        ),
      ),
      'Ann: Exam tomorrow',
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
