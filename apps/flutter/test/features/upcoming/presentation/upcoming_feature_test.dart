import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/follow_ups/domain/follow_up.dart';
import 'package:kinlines/features/upcoming/domain/upcoming.dart';
import 'package:kinlines/features/upcoming/presentation/upcoming_calendar.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_follow_ups_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-021 acceptance tests; "now" is Wednesday 10 March 2027, 12:00.
void main() {
  late FakePeopleRepository people;
  late FakeFollowUpsRepository followUps;
  late FakeDatesRepository dates;
  late FakeSettingsRepository settings;
  final now = DateTime(2027, 3, 10, 12);
  DateTime day(int m, int d) => DateTime.utc(2027, m, d);

  setUp(() {
    people = FakePeopleRepository();
    followUps = FakeFollowUpsRepository(people);
    dates = FakeDatesRepository(people);
    settings = FakeSettingsRepository();
  });

  Future<void> pump(WidgetTester tester) async {
    await pumpCirclesApp(
      tester,
      people: people,
      followUps: followUps,
      dates: dates,
      settings: settings,
      now: now,
    );
    await tapKey(tester, 'tab-upcoming');
  }

  Future<FollowUp> reconnect(String personId, DateTime due) =>
      followUps.create(personId, FollowUpDraft(dueDate: due));

  Finder within(String key, Finder f) =>
      find.descendant(of: find.byKey(Key(key)), matching: f);

  testWidgets('AC1 the list choice opens straight on the list: no calendar '
      'first', (tester) async {
    settings.upcomingCalendar = false;
    await pumpCirclesApp(
      tester,
      people: people,
      followUps: followUps,
      dates: dates,
      settings: settings,
      now: now,
    );
    await tester.tap(find.byKey(const Key('tab-upcoming')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const Key('upcoming-calendar')), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('upcoming-calendar')), findsNothing);
    expect(find.byKey(const Key('upcoming-content')), findsOneWidget);
  });

  testWidgets('AC1 opens on the calendar, this month, today selected; the '
      'list choice is remembered', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('upcoming-calendar')), findsOneWidget);
    expect(find.text('March 2027'), findsOneWidget);
    expect(find.text('Wednesday, March 10'), findsOneWidget);
    await tapKey(tester, 'btn-upcoming-view');
    expect(find.byKey(const Key('upcoming-calendar')), findsNothing);
    expect(settings.upcomingCalendar, isFalse);
    await tapKey(tester, 'btn-upcoming-view');
    expect(settings.upcomingCalendar, isTrue);
  });

  testWidgets('AC2 a birthday and 3 reconnects: only "3+", no dots, in the '
      'reconnect colour; tapping '
      'the day lists all 4', (tester) async {
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    final cy = people.seed('Cy');
    final eve = people.seed('Eve');
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 19)),
    );
    for (final p in [bob, cy, eve]) {
      await reconnect(p.id, day(3, 19));
    }
    await pump(tester);
    expect(within('day-2027-03-19', find.text('3+')), findsOneWidget);
    expect(
      within(
        'day-2027-03-19',
        find.byWidgetPredicate(
          (w) =>
              w is SizedBox &&
              w.width == AppSizes.calendarDot &&
              w.height == AppSizes.calendarDot,
        ),
      ),
      findsNothing,
    );
    final plus = tester.widget<Text>(within('day-2027-03-19', find.text('3+')));
    final context = tester.element(find.byKey(const Key('day-2027-03-19')));
    expect(
      plus.style?.color,
      context.tokens.accents.of(dotHue(DotKind.reconnect)).accent,
    );
    expect(
      find.bySemanticsLabel('Friday, March 19: 3 reconnects, 1 birthday'),
      findsOneWidget,
    );
    await tapKey(tester, 'day-2027-03-19');
    for (final p in [ann, bob, cy, eve]) {
      expect(
        within('upcoming-day-list', find.text(p.firstName)),
        findsOneWidget,
      );
    }
  });

  testWidgets('AC3 next month shows its yearly dates and reconnects; Today '
      'comes back', (tester) async {
    final ann = people.seed('Ann');
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.nameDay, date: StoredDate(4, 2)),
    );
    final f = await reconnect(ann.id, day(4, 20));
    await pump(tester);
    expect(find.byKey(const Key('day-2027-04-02')), findsNothing);
    await tapKey(tester, 'btn-month-next');
    expect(find.text('April 2027'), findsOneWidget);
    await tapKey(tester, 'day-2027-04-20');
    expect(find.byKey(Key('upcoming-follow-up-${f.id}')), findsOneWidget);
    await tapKey(tester, 'day-2027-04-02');
    expect(
      within('upcoming-day-list', find.textContaining('Name day')),
      findsOneWidget,
    );
    await tapKey(tester, 'btn-month-today');
    expect(find.text('March 2027'), findsOneWidget);
    expect(find.byKey(const Key('upcoming-day-empty')), findsOneWidget);
  });

  testWidgets('AC8 rows look like Reach out headers; ⋮ has Αναβολή, Edit '
      'and Open profile', (tester) async {
    final ann = people.seed('Ann');
    final f = await reconnect(ann.id, day(3, 12));
    await pump(tester);
    await tapKey(tester, 'btn-upcoming-view');
    expect(
      find.byKey(Key('upcoming-${ann.id}-2027-03-12-avatar')),
      findsOneWidget,
    );
    await tapKey(tester, 'upcoming-menu-${ann.id}-2027-03-12');
    expect(find.byKey(Key('upcoming-reschedule-${f.id}')), findsOneWidget);
    expect(find.byKey(Key('upcoming-edit-${f.id}')), findsOneWidget);
    await tapKey(tester, 'upcoming-open-2027-03-12');
    expect(find.byKey(Key('screen-person-${ann.id}')), findsOneWidget);
  });

  testWidgets('change 3: ⋮ → Remove takes the reconnect off Upcoming; Undo '
      'brings it back', (tester) async {
    final ann = people.seed('Ann');
    final f = await reconnect(ann.id, day(3, 12));
    await pump(tester);
    await tapKey(tester, 'btn-upcoming-view');
    await tapKey(tester, 'upcoming-menu-${ann.id}-2027-03-12');
    await tapKey(tester, 'upcoming-remove-${f.id}');
    expect(find.text('Reconnect removed'), findsOneWidget);
    expect(find.byKey(Key('upcoming-follow-up-${f.id}')), findsNothing);
    expect(followUps.openOf(ann.id), isEmpty);

    await tapKey(tester, 'btn-undo');
    expect(find.byKey(Key('upcoming-follow-up-${f.id}')), findsOneWidget);
    expect(followUps.openOf(ann.id), hasLength(1));
  });

  testWidgets('a person opened from Upcoming: Back returns to Upcoming', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await reconnect(ann.id, day(3, 12));
    await pump(tester);
    await tapKey(tester, 'btn-upcoming-view');
    await tapKey(tester, 'upcoming-${ann.id}-2027-03-12');
    expect(find.byKey(Key('screen-person-${ann.id}')), findsOneWidget);
    await pageBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen-upcoming')), findsOneWidget);
    expect(find.byKey(const Key('screen-people')), findsNothing);

    // The People tab never showed this person.
    await tapKey(tester, 'tab-people');
    expect(find.byKey(Key('screen-person-${ann.id}')), findsNothing);
  });

  testWidgets('change 1 AC10: "+" on 19 March → Birthday → Ann: the date '
      'sheet has Birthday, 19 March and no year; saved, the 19th gets a dot', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'day-2027-03-19');
    await tapKey(tester, 'btn-upcoming-add');
    expect(find.text('What would you like to add?'), findsOneWidget);
    expect(find.text('Friday, March 19'), findsWidgets);
    await tapKey(tester, 'add-birthday');
    expect(find.text('Who is it for?'), findsOneWidget);
    await tapKey(tester, 'picker-${ann.id}');
    await tapKey(tester, 'btn-save-date');
    final d = dates.of(ann.id).single;
    expect(d.kind, DateKind.birthday);
    expect(d.date, const StoredDate(3, 19));
    expect(find.text('Date added'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Friday, March 19: 1 birthday'),
      findsOneWidget,
    );
  });

  testWidgets('change 1: "Another important date" gets the year too', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'day-2027-03-19');
    await tapKey(tester, 'btn-upcoming-add');
    await tapKey(tester, 'add-other');
    await tapKey(tester, 'picker-${ann.id}');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('field-date-label')),
        matching: find.byType(EditableText),
      ),
      'Exam',
    );
    await tapKey(tester, 'btn-save-date');
    final d = dates.of(ann.id).single;
    expect(d.kind, DateKind.custom);
    expect(d.date, const StoredDate(3, 19, year: 2027));
  });

  testWidgets('AC8 ⋮ Edit on a date opens the date sheet', (tester) async {
    final ann = people.seed('Ann');
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 12)),
    );
    await pump(tester);
    await tapKey(tester, 'btn-upcoming-view');
    await tapKey(tester, 'upcoming-menu-${ann.id}-2027-03-12');
    await tapKey(tester, 'upcoming-edit-${dates.of(ann.id).single.id}');
    expect(find.byKey(const Key('btn-save-date')), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC9 calendar and list meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = people.seed('Ελένη');
      await reconnect(ann.id, day(3, 10));
      await reconnect(ann.id, day(3, 12));
      await dates.create(
        ann.id,
        const DateDraft(kind: DateKind.birthday, date: StoredDate(3, 12)),
      );
      await pump(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-upcoming-view');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC9 200% text in Greek: calendar and list fit', (tester) async {
    settings.language = 'el';
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed('Αλεξάνδρα');
    for (var i = 0; i < 4; i++) {
      await reconnect(ann.id, day(3, 10));
    }
    await reconnect(ann.id, day(3, 12));
    await pump(tester);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-upcoming-view');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ISSUE-015: "+" is named for what it adds, by a label (not a '
      'tooltip), in English and Greek', (tester) async {
    await pump(tester);
    expect(find.bySemanticsLabel('Add a reconnect or date'), findsOneWidget);
    await expectMeetsA11yGuidelines(tester);

    await settings.saveLanguage('el');
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel('Προσθήκη επανασύνδεσης ή ημερομηνίας'),
      findsOneWidget,
    );
  });

  testWidgets('ISSUE-016: a row shows "Mon, Mar 15" but reads the day in '
      'full', (tester) async {
    final ann = people.seed('Ann');
    await reconnect(ann.id, day(3, 15));
    await pump(tester);
    await tapKey(tester, 'day-2027-03-15');
    expect(
      within('upcoming-day-list', find.textContaining('Mon, Mar 15')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('Monday, March 15')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Mon, Mar 15')), findsNothing);
  });
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key(key)).first);
  await tester.pumpAndSettle();
  await settleAsync(tester);
}
