import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/dates/domain/reminder_offset.dart';
import 'package:circles/features/follow_ups/domain/follow_up.dart';
import 'package:circles/features/reminders/domain/reminder_rules.dart';
import 'package:circles/features/reminders/domain/reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_circles_repository.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_follow_ups_repository.dart';
import '../../../helpers/fake_notification_service.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-007 acceptance tests; "now" is pinned (10 March 2027, 12:00 local).
void main() {
  late FakePeopleRepository people;
  late FakeCirclesRepository circles;
  late FakeDatesRepository dates;
  late FakeFollowUpsRepository followUps;
  late FakeSettingsRepository settings;
  late FakeNotificationService notifications;
  final now = DateTime(2027, 3, 10, 12);

  setUp(() {
    people = FakePeopleRepository();
    circles = FakeCirclesRepository();
    dates = FakeDatesRepository(people);
    followUps = FakeFollowUpsRepository(people);
    // Daily summaries (F-009) are tested on their own.
    settings = FakeSettingsRepository(
      const ReminderSettings(reachOutSummary: false),
    );
    notifications = FakeNotificationService(permitted: true);
  });

  Future<void> pump(WidgetTester tester) async {
    await pumpCirclesApp(
      tester,
      people: people,
      circles: circles,
      dates: dates,
      followUps: followUps,
      settings: settings,
      notifications: notifications,
      now: now,
    );
    await settleAsync(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  Future<void> birthday(String personId, int month, int day) => dates.create(
    personId,
    DateDraft(kind: DateKind.birthday, date: StoredDate(month, day)),
  );

  List<(DateTime, String)> scheduled() => [
    for (final n in notifications.scheduled) (n.when, n.title),
  ];

  testWidgets('AC1 AC5 a birthday is scheduled 1 week before and on the day, '
      'with only the name and the type', (tester) async {
    final ann = people.seed('Ann', notes: 'secret note');
    await birthday(ann.id, 3, 20);
    await pump(tester);

    expect(scheduled(), [
      (DateTime(2027, 3, 13, 9), "Ann's birthday in 1 week"),
      (DateTime(2027, 3, 20, 9), "Ann's birthday today"),
    ]);
    expect(notifications.scheduled.map((n) => n.payload).toSet(), {ann.id});
    expect(
      notifications.scheduled.any((n) => n.title.contains('secret')),
      isFalse,
    );
  });

  testWidgets('AC2 a follow-up notifies on its day', (tester) async {
    final ann = people.seed('Ann');
    await followUps.create(
      ann.id,
      FollowUpDraft(dueDate: DateTime.utc(2027, 3, 12), topics: 'the exam'),
    );
    await pump(tester);
    expect(scheduled(), [
      (DateTime(2027, 3, 12, 9), 'Follow up with Ann today'),
    ]);
  });

  testWidgets('AC3 archiving a person and changing the time re-schedule', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    final bo = people.seed('Bo');
    await birthday(ann.id, 3, 12);
    await birthday(bo.id, 3, 14);
    await pump(tester);
    expect(scheduled(), hasLength(2));

    await settings.saveReminderSettings(
      const ReminderSettings(hour: 18, minute: 30, reachOutSummary: false),
    );
    await settleAsync(tester);
    expect(scheduled().first.$1, DateTime(2027, 3, 12, 18, 30));

    await people.setArchived(ann.id, archived: true);
    await settleAsync(tester);
    expect(notifications.scheduled.map((n) => n.payload).toSet(), {bo.id});
  });

  testWidgets('AC6 tapping a notification opens the person', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    notifications.tap(ann.id);
    await settleAsync(tester);
    expect(find.byKey(Key('screen-person-${ann.id}')), findsOneWidget);
  });

  testWidgets('AC7 the explainer appears once, on the first saved date', (
    tester,
  ) async {
    notifications.permitted = false;
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    Future<void> addAnniversary(int day) async {
      await tapKey(tester, 'btn-add-date');
      await tapKey(tester, 'date-kind-anniversary');
      await tapKey(tester, 'field-date-month');
      await tester.tap(find.text('May').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('field-date-day')),
          matching: find.byType(EditableText),
        ),
        '$day',
      );
      await tapKey(tester, 'btn-save-date');
    }

    await addAnniversary(1);
    expect(find.text('Get reminders?'), findsOneWidget);
    await tapKey(tester, 'btn-permission-not-now');
    expect(notifications.permissionRequests, 0);
    expect(settings.settings.permissionAsked, isTrue);

    await addAnniversary(2);
    expect(find.text('Get reminders?'), findsNothing, reason: 'only once');
  });

  testWidgets('AC7 "Allow" asks the system; denied → Settings explains', (
    tester,
  ) async {
    notifications
      ..permitted = false
      ..grantOnRequest = false;
    final ann = people.seed('Ann');
    await followUps.create(
      ann.id,
      FollowUpDraft(dueDate: DateTime.utc(2027, 3, 12)),
    );
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-follow-up');
    await tapKey(tester, 'follow-up-day-tomorrow');
    await tapKey(tester, 'btn-save-follow-up');
    await tapKey(tester, 'btn-permission-allow');
    expect(notifications.permissionRequests, 1);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-reminders');
    expect(find.byKey(const Key('card-permission-off')), findsOneWidget);
  });

  testWidgets('AC8 the master switch cancels and re-schedules', (tester) async {
    final ann = people.seed('Ann');
    await birthday(ann.id, 3, 12);
    await pump(tester);
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-reminders');

    await tapKey(tester, 'switch-reminders');
    expect(settings.settings.enabled, isFalse);
    expect(notifications.scheduled, isEmpty);

    await tapKey(tester, 'switch-reminders');
    expect(notifications.scheduled, hasLength(1));
    expect(notifications.permissionRequests, 1);
  });

  testWidgets('AC11 AC13 circle rules turn birthdays off; reset restores', (
    tester,
  ) async {
    final bo = people.seed('Bo', circleId: 'business');
    await birthday(bo.id, 3, 12);
    await dates.create(
      bo.id,
      const DateDraft(kind: DateKind.anniversary, date: StoredDate(3, 14)),
    );
    await pump(tester);
    expect(scheduled(), hasLength(2));

    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-circles');
    await tapKey(tester, 'circle-menu-business');
    await tester.tap(find.text('Reminders').last);
    await tester.pumpAndSettle();
    // Off = no pill selected.
    await tapKey(tester, 'rule-birthday-week');
    await tapKey(tester, 'rule-birthday-day');
    await tapKey(tester, 'rule-follow-up-off');
    await tapKey(tester, 'btn-save-circle-reminders');

    final rules = circles.byId('business')!.reminderRules;
    expect(rules.offsetsFor(DateKind.birthday), isEmpty);
    expect(rules.followUpsOn, isFalse);
    expect(scheduled(), [(DateTime(2027, 3, 14, 9), "Bo's anniversary today")]);

    await tapKey(tester, 'circle-menu-business');
    await tester.tap(find.text('Reminders').last);
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-reset-circle-reminders');
    await tapKey(tester, 'btn-save-circle-reminders');
    expect(circles.byId('business')!.reminderRules, const ReminderRules());
    expect(scheduled(), hasLength(2));
  });

  testWidgets('AC12 a date\'s "Remind me" wins over the circle rule', (
    tester,
  ) async {
    await circles.setReminderRules(
      'business',
      const ReminderRules(dateOffsets: {DateKind.birthday: []}),
    );
    final bo = people.seed('Bo', circleId: 'business');
    await birthday(bo.id, 3, 12);
    await pump(tester);
    expect(notifications.scheduled, isEmpty);

    await tapKey(tester, 'person-${bo.id}');
    await tapKey(tester, 'date-${dates.of(bo.id).single.id}');
    expect(
      tester
          .widget<Semantics>(
            find
                .descendant(
                  of: find.byKey(const Key('date-remind-circle')),
                  matching: find.byType(Semantics),
                )
                .first,
          )
          .properties
          .selected,
      isTrue,
    );
    await tapKey(tester, 'date-remind-day');
    await tapKey(tester, 'btn-save-date');

    expect(dates.of(bo.id).single.reminders, [ReminderOffset.onTheDay]);
    expect(scheduled(), [(DateTime(2027, 3, 12, 9), "Bo's birthday today")]);
  });

  for (final dark in [false, true]) {
    testWidgets('AC10 Reminders settings and circle sheet meet a11y '
        'guidelines (${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      notifications.permitted = false;
      await pump(tester);
      await tapKey(tester, 'tab-settings');
      await tapKey(tester, 'settings-reminders');
      await expectMeetsA11yGuidelines(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapKey(tester, 'settings-circles');
      await tapKey(tester, 'circle-menu-business');
      await tester.tap(find.text('Reminders').last);
      await tester.pumpAndSettle();
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC10 200% text: settings, circle sheet and date editor do '
      'not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    notifications.permitted = false;
    final ann = people.seed('Αλεξάνδρα');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-date');
    expect(tester.takeException(), isNull);
    await tester.tapAt(const Offset(10, 10)); // close the sheet
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapKey(tester, 'tab-settings');
    await tapKey(tester, 'settings-reminders');
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapKey(tester, 'settings-circles');
    await tapKey(tester, 'circle-menu-close_friends');
    await tester.tap(find.text('Reminders').last);
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-save-circle-reminders');
    expect(tester.takeException(), isNull);
  });

  group('F-007 change 1: custom reminder times', () {
    Future<void> openNewBirthday(WidgetTester tester, String personId) async {
      await tapKey(tester, 'person-$personId');
      await tapKey(tester, 'btn-add-date');
      await tapKey(tester, 'date-kind-birthday');
      await tapKey(tester, 'field-date-month');
      await tester.tap(find.text('March').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('field-date-day')),
          matching: find.byType(EditableText),
        ),
        '20',
      );
      await tester.pump();
    }

    Future<void> addCustom(WidgetTester tester, int n, String unit) async {
      await tapKey(tester, 'date-remind-custom');
      await tapKey(tester, 'field-reminder-amount');
      await tester.tap(find.text('$n').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'reminder-unit-$unit');
      await tapKey(tester, 'btn-add-reminder');
    }

    testWidgets('AC15 the quick pills toggle independently; none = off', (
      tester,
    ) async {
      final ann = people.seed('Ann');
      await pump(tester);
      await openNewBirthday(tester, ann.id);
      // Circle default (Friends) = 1 week before + on the day.
      await tapKey(tester, 'date-remind-week');
      await tapKey(tester, 'date-remind-day');
      expect(find.text('No reminders'), findsOneWidget);
      await tapKey(tester, 'btn-save-date');
      expect(dates.of(ann.id).single.reminders, isEmpty);
      expect(notifications.scheduled, isEmpty);
    });

    testWidgets('AC16 a custom "3 days before" is saved and scheduled', (
      tester,
    ) async {
      final ann = people.seed('Ann');
      await pump(tester);
      await openNewBirthday(tester, ann.id);
      await addCustom(tester, 3, 'day');
      expect(find.text('3 days before'), findsOneWidget);
      await tapKey(tester, 'btn-save-date');

      expect(dates.of(ann.id).single.reminders, const [
        ReminderOffset.oneWeek,
        ReminderOffset.onTheDay,
        ReminderOffset(n: 3, unit: ReminderUnit.day),
      ]);
      expect(
        scheduled(),
        contains((DateTime(2027, 3, 17, 9), "Ann's birthday in 3 days")),
      );
    });

    testWidgets('AC17 choosing Hours explains midnight', (tester) async {
      final ann = people.seed('Ann');
      await pump(tester);
      await openNewBirthday(tester, ann.id);
      await tapKey(tester, 'date-remind-custom');
      expect(find.textContaining('daily reminder time'), findsOneWidget);
      await tapKey(tester, 'reminder-unit-hour');
      expect(find.textContaining('count back from midnight'), findsOneWidget);
      expect(find.text('1 hour before'), findsOneWidget);
    });

    testWidgets('AC18 circle rules take custom reminders too', (tester) async {
      final bo = people.seed('Bo', circleId: 'business');
      await birthday(bo.id, 3, 20);
      await pump(tester);
      await tapKey(tester, 'tab-settings');
      await tapKey(tester, 'settings-circles');
      await tapKey(tester, 'circle-menu-business');
      await tester.tap(find.text('Reminders').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'rule-birthday-custom');
      await tapKey(tester, 'field-reminder-amount');
      await tester.tap(find.text('2').last);
      await tester.pumpAndSettle();
      await tapKey(tester, 'btn-add-reminder');
      await tapKey(tester, 'btn-save-circle-reminders');

      expect(
        circles.byId('business')!.reminderRules.offsetsFor(DateKind.birthday),
        const [
          ReminderOffset.oneWeek,
          ReminderOffset.onTheDay,
          ReminderOffset(n: 2, unit: ReminderUnit.day),
        ],
      );
      expect(scheduled().map((x) => x.$1), contains(DateTime(2027, 3, 18, 9)));
    });

    testWidgets('AC20 at most 5: + Custom disappears', (tester) async {
      final ann = people.seed('Ann');
      await pump(tester);
      await openNewBirthday(tester, ann.id);
      await addCustom(tester, 1, 'day');
      await addCustom(tester, 2, 'day');
      await addCustom(tester, 3, 'day');
      expect(find.byKey(const Key('date-remind-custom')), findsNothing);
      expect(find.text('Up to 5 reminders'), findsOneWidget);
      // Removing one (tap the pill) brings it back.
      await tapKey(tester, 'date-remind-2day');
      expect(find.byKey(const Key('date-remind-custom')), findsOneWidget);
    });
  });
}
