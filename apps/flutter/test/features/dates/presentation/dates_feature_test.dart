import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-004 acceptance tests. "Today" is pinned with the injected clock.
void main() {
  late FakePeopleRepository people;
  late FakeDatesRepository dates;
  final march1 = DateTime(2027, 3, 1, 10);

  setUp(() {
    people = FakePeopleRepository();
    dates = FakeDatesRepository(people);
  });

  Future<void> pump(WidgetTester tester, {DateTime? now}) =>
      pumpCirclesApp(tester, people: people, dates: dates, now: now ?? march1);

  Finder field(String id) => find.descendant(
    of: find.byKey(Key(id)),
    matching: find.byType(EditableText),
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
  }

  /// Upcoming's list view (F-021: the calendar is the default).
  Future<void> openUpcoming(WidgetTester tester) async {
    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'btn-upcoming-view');
  }

  Future<void> enterDate(
    WidgetTester tester, {
    required int month,
    required String monthName,
    required int day,
    int? year,
  }) async {
    await tapKey(tester, 'field-date-month');
    await tester.tap(find.text(monthName).last);
    await tester.pumpAndSettle();
    await tester.enterText(field('field-date-day'), '$day');
    if (year != null) await tester.enterText(field('field-date-year'), '$year');
    await tester.pump();
  }

  Future<ImportantDate> seed(
    String personId,
    StoredDate date, {
    DateKind kind = DateKind.birthday,
    String? label,
    Recurrence recurrence = Recurrence.yearly,
  }) => dates.create(
    personId,
    DateDraft(kind: kind, date: date, label: label, recurrence: recurrence),
  );

  testWidgets('AC1 adding a birthday shows it on the profile and in '
      'Upcoming', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-date');
    await tapKey(tester, 'date-kind-birthday');
    await enterDate(tester, month: 3, monthName: 'March', day: 14, year: 1996);
    await tapKey(tester, 'btn-save-date');

    expect(dates.of(ann.id).single.date, const StoredDate(3, 14, year: 1996));
    expect(find.textContaining('Mar 14, 1996'), findsOneWidget);

    await pageBack(tester);
    await tester.pumpAndSettle();
    await openUpcoming(tester);
    expect(
      find.byKey(Key('upcoming-${dates.of(ann.id).single.id}')),
      findsOneWidget,
    );
  });

  testWidgets('AC2 a birthday without a year has no age', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-date');
    await tapKey(tester, 'date-kind-birthday');
    await enterDate(tester, month: 3, monthName: 'March', day: 14);
    await tapKey(tester, 'btn-save-date');

    expect(dates.of(ann.id).single.date, const StoredDate(3, 14));
    expect(find.textContaining('turns'), findsNothing);
    await pageBack(tester);
    await tester.pumpAndSettle();
    await openUpcoming(tester);
    expect(find.text('Ann'), findsOneWidget);
  });

  testWidgets('AC3 a second birthday is not offered', (tester) async {
    final ann = people.seed('Ann');
    await seed(ann.id, const StoredDate(3, 14));
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-date');
    expect(find.byKey(const Key('date-kind-birthday')), findsNothing);
    expect(find.byKey(const Key('date-kind-anniversary')), findsOneWidget);
  });

  testWidgets('AC4 AC9 countdown and age on the profile; Today on the day', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await seed(ann.id, const StoredDate(3, 14, year: 1996));
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.text('Birthday · In 13 days · turns 31'), findsOneWidget);
  });

  testWidgets('AC4 F-021: on the day it is on the calendar (today '
      'selected), not in the list (Reach out has it)', (tester) async {
    final ann = people.seed('Ann');
    final d = await seed(ann.id, const StoredDate(3, 14, year: 1996));
    await pump(tester, now: DateTime(2027, 3, 14, 8));
    await tapKey(tester, 'tab-upcoming');
    expect(find.byKey(Key('upcoming-${d.id}')), findsOneWidget);
    expect(find.textContaining('turns 31'), findsOneWidget);
    await tapKey(tester, 'btn-upcoming-view');
    expect(find.byKey(Key('upcoming-${d.id}')), findsNothing);
  });

  testWidgets('AC5 29 February shows on 28 February in a non-leap year', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await seed(ann.id, const StoredDate(2, 29, year: 2000));
    await pump(tester, now: DateTime(2027, 2, 1, 9));
    await openUpcoming(tester);
    expect(find.textContaining('Feb 28'), findsOneWidget);
  });

  testWidgets('AC6 a past one-off date is not upcoming and shows as past', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await seed(
      ann.id,
      const StoredDate(2, 1, year: 2027),
      kind: DateKind.custom,
      label: 'Exam',
      recurrence: Recurrence.none,
    );
    await pump(tester);
    await openUpcoming(tester);
    expect(find.text('No dates in the next 60 days'), findsOneWidget);
    await tapKey(tester, 'tab-people');
    await tapKey(tester, 'person-${ann.id}');
    expect(find.textContaining('Past'), findsOneWidget);
  });

  testWidgets('AC7 Upcoming: 60-day window, sorted, grouped', (tester) async {
    final zoe = people.seed('Zoe');
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    final eve = people.seed('Eve');
    await seed(zoe.id, const StoredDate(3, 14));
    await seed(ann.id, const StoredDate(3, 14));
    await seed(bob.id, const StoredDate(3, 1));
    await seed(eve.id, const StoredDate(4, 30)); // day 60: out
    await pump(tester);
    await openUpcoming(tester);

    double y(String t) => tester.getTopLeft(find.text(t).first).dy;
    expect(find.text('Bob'), findsNothing, reason: 'today: on Reach out');
    expect(y('Later'), lessThan(y('Ann')));
    expect(y('Ann'), lessThan(y('Zoe')));
    expect(find.text('Eve'), findsNothing);
    expect(find.textContaining('In 13 days'), findsNWidgets(2));
  });

  testWidgets('AC8 archived people are not in Upcoming', (tester) async {
    final ann = people.seed('Ann', archived: true);
    await seed(ann.id, const StoredDate(3, 5));
    await pump(tester);
    await openUpcoming(tester);
    expect(find.text('Ann'), findsNothing);
  });

  testWidgets('AC10 editing and deleting a date, with Undo', (tester) async {
    final ann = people.seed('Ann');
    final d = await seed(ann.id, const StoredDate(3, 14));
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');

    await tapKey(tester, 'date-${d.id}');
    await tester.enterText(field('field-date-day'), '20');
    await tapKey(tester, 'btn-save-date');
    expect(dates.of(ann.id).single.date.day, 20);

    await tapKey(tester, 'date-${d.id}');
    await tapKey(tester, 'btn-delete-date');
    expect(dates.of(ann.id), isEmpty);
    expect(find.text('Date deleted'), findsOneWidget);
    await tapKey(tester, 'btn-undo');
    expect(dates.of(ann.id), hasLength(1));
  });

  testWidgets('invalid day and missing label are explained', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-date');
    await tapKey(tester, 'date-kind-anniversary');
    await enterDate(tester, month: 2, monthName: 'February', day: 30);
    await tester.tap(find.byKey(const Key('btn-save-date')));
    await tester.pumpAndSettle();
    expect(find.text("This day doesn't exist in that month"), findsOneWidget);
    expect(dates.of(ann.id), isEmpty);
  });

  testWidgets('AC11 bottom navigation: … People · Upcoming · Settings', (
    tester,
  ) async {
    await pump(tester);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations, hasLength(4)); // F-009 put Reach out first
    final x = [
      for (final k in [
        'tab-reach-out',
        'tab-people',
        'tab-upcoming',
        'tab-settings',
      ])
        tester.getCenter(find.byKey(Key(k))).dx,
    ];
    expect(x, orderedEquals([...x]..sort()));
  });

  for (final dark in [false, true]) {
    testWidgets('AC13 Upcoming, profile and editor meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = people.seed('Ελένη');
      await seed(ann.id, const StoredDate(3, 1, year: 1990));
      await seed(ann.id, const StoredDate(3, 20), kind: DateKind.nameDay);
      await pump(tester);
      await openUpcoming(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'tab-people');
      await tapKey(tester, 'person-${ann.id}');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-add-date');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC13 200% text: Upcoming and editor do not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed('Αλεξάνδρα', lastName: 'Παπαδημητροπούλου');
    await seed(ann.id, const StoredDate(3, 14, year: 1996));
    await pump(tester);
    await openUpcoming(tester);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'tab-people');
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-date');
    expect(tester.takeException(), isNull);
  });
}
