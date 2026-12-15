import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/app/flavor.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-001 acceptance tests: one or more per AC, on the real app + fakes.
void main() {
  late FakePeopleRepository people;

  setUp(() => people = FakePeopleRepository());

  Finder field(String id) => find.descendant(
    of: find.byKey(Key(id)),
    matching: find.byType(EditableText),
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  List<String> listedNames(WidgetTester tester) => tester
      .widgetList<PersonTile>(find.byType(PersonTile))
      .map((t) => t.name)
      .toList();

  // F-005: + opens a small menu (Add person / Log interaction).
  Future<void> openAddForm(WidgetTester tester) async {
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-add-person');
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(field('field-people-search'), text);
    await tester.pumpAndSettle();
  }

  testWidgets('AC1 adding a person puts them in the chosen circle', (
    tester,
  ) async {
    await pumpCirclesApp(tester, people: people);
    await openAddForm(tester);
    await tester.enterText(field('field-first-name'), 'Ann');
    await tapKey(tester, 'form-circle-family');
    await tapKey(tester, 'btn-save-person');

    final ann = people.byName('Ann')!;
    expect(ann.circleId, 'family');
    // Lands on the new person's page (ux-flows Flow 3).
    expect(find.byKey(Key('screen-person-${ann.id}')), findsOneWidget);
  });

  testWidgets('polish #21: Save is in sight without scrolling', (tester) async {
    await pumpCirclesApp(tester, people: people);
    await openAddForm(tester);
    expect(
      find.byKey(const Key('btn-save-person')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('AC2 first name is required; names are saved trimmed', (
    tester,
  ) async {
    await pumpCirclesApp(tester, people: people);
    await openAddForm(tester);

    AppButton save() => tester.widget<AppButton>(
      find.ancestor(
        of: find.byKey(const Key('btn-save-person')),
        matching: find.byType(AppButton),
      ),
    );
    expect(save().onPressed, isNull);

    await tester.enterText(field('field-first-name'), '   ');
    await tester.pump();
    expect(save().onPressed, isNull);
    expect(find.text('Enter a first name'), findsOneWidget);

    await tester.enterText(field('field-first-name'), '  Eleni ');
    await tester.enterText(field('field-last-name'), ' Papa ');
    await tester.pump();
    await tapKey(tester, 'btn-save-person');
    final eleni = people.byName('Eleni')!;
    expect(eleni.lastName, 'Papa');
  });

  testWidgets('AC3 nickname is shown instead of the full name', (tester) async {
    people
      ..seed('Eleni', lastName: 'Papa', displayName: 'Lena')
      ..seed('Nikos', lastName: 'Lee');
    await pumpCirclesApp(tester, people: people);
    expect(listedNames(tester), ['Lena', 'Nikos Lee']);
  });

  testWidgets('AC4 list is A–Z ignoring case and accents', (tester) async {
    ['Zoe', 'Ελένη', 'ana', 'Ádám'].forEach(people.seed);
    await pumpCirclesApp(tester, people: people);
    expect(listedNames(tester), ['Ádám', 'ana', 'Zoe', 'Ελένη']);
  });

  testWidgets('AC5 search ignores case and accents and updates as you type', (
    tester,
  ) async {
    people
      ..seed('Ελένη', lastName: 'Παππά')
      ..seed('Nikos');
    await pumpCirclesApp(tester, people: people);

    await search(tester, 'ελενη');
    expect(listedNames(tester), ['Ελένη Παππά']);
    await search(tester, 'ΕΛΕΝΗ');
    expect(listedNames(tester), ['Ελένη Παππά']);
    await search(tester, 'pap');
    expect(listedNames(tester), isEmpty);
    expect(find.text('No one matches “pap”'), findsOneWidget);
    await search(tester, 'παπ');
    expect(listedNames(tester), ['Ελένη Παππά']);
  });

  testWidgets('AC6 circle filter, and search within it', (tester) async {
    people
      ..seed('Ann', circleId: 'family')
      ..seed('Anton')
      ..seed('Bob', circleId: 'family');
    await pumpCirclesApp(tester, people: people);

    await tapKey(tester, 'circle-filter-family');
    expect(listedNames(tester), ['Ann', 'Bob']);
    await search(tester, 'an');
    expect(listedNames(tester), ['Ann']);
  });

  testWidgets('AC18 BR-PERSON-08 every filter chip shows how many people', (
    tester,
  ) async {
    people
      ..seed('Ann', circleId: 'family', favorite: true)
      ..seed('Bob', circleId: 'family')
      ..seed('Cy')
      ..seed('Dee', circleId: 'family', archived: true);
    await pumpCirclesApp(tester, people: people);

    String label(String key) => tester
        .widget<Text>(
          find
              .descendant(of: find.byKey(Key(key)), matching: find.byType(Text))
              .first,
        )
        .data!;
    expect(label('filter-all'), 'All (3)');
    expect(label('filter-favorites'), 'Favorites (1)');
    expect(label('circle-filter-family'), 'Family (2)');
    expect(label('circle-filter-friends'), 'Friends (1)');
    expect(label('circle-filter-business'), 'Business (0)');
    await tester.ensureVisible(find.byKey(const Key('filter-archived')));
    expect(label('filter-archived'), 'Archived (1)');

    // Counts ignore the search; they follow archiving.
    await search(tester, 'bo');
    expect(label('filter-all'), 'All (3)');
  });

  testWidgets('BR-PERSON-08 Favorites waits before Archived until someone '
      'is a favorite', (tester) async {
    final ann = people.seed('Ann');
    await pumpCirclesApp(tester, people: people);
    double x(String key) => tester.getTopLeft(find.byKey(Key(key))).dx;
    expect(x('filter-favorites'), greaterThan(x('circle-filter-friends')));
    expect(x('filter-favorites'), lessThan(x('filter-archived')));

    await people.setFavorite(ann.id, favorite: true);
    await tester.pumpAndSettle();
    expect(x('filter-favorites'), lessThan(x('circle-filter-friends')));
    expect(x('filter-favorites'), greaterThan(x('filter-all')));
  });

  group('change 2 A–Z bar (BR-PERSON-09)', () {
    // 26 letters × 4 people: far more than a screen.
    void seedAlphabet() {
      for (final l in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('')) {
        for (var i = 1; i <= 4; i++) {
          people.seed('$l${'a' * i}');
        }
      }
    }

    testWidgets('dragging to a letter shows it big and brings its first '
        'person to the top', (tester) async {
      usePhoneViewport(tester);
      seedAlphabet();
      final ann = people.seed('Ann', favorite: true);
      await pumpCirclesApp(tester, people: people);
      final bar = find.byKey(const Key('letter-bar'));
      expect(bar, findsOneWidget);

      // Letters from the top: A … Z, each a 26th of the bar.
      final box = tester.getRect(bar);
      final slot = box.height / 26;
      final gesture = await tester.startGesture(
        Offset(box.center.dx, box.top + slot / 2),
      );
      await gesture.moveTo(Offset(box.center.dx, box.top + slot * 12.5));
      await tester.pump();
      expect(find.byKey(const Key('letter-bar-bubble')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('letter-bar-bubble')),
          matching: find.text('M'),
        ),
        findsOneWidget,
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('letter-bar-bubble')), findsNothing);

      final ma = people.all.firstWhere((p) => p.firstName == 'Ma');
      final listTop = tester.getTopLeft(find.byKey(const Key('filter-all'))).dy;
      final row = tester.getTopLeft(find.byKey(Key('person-${ma.id}'))).dy;
      expect(row, greaterThan(listTop));
      expect(row, lessThan(listTop + 120), reason: 'Ma is at the top');
      // Favorites stay above everyone and aren't on the bar's letters.
      expect(find.byKey(Key('person-${ann.id}')), findsNothing);
      await expectMeetsA11yGuidelines(tester);
    });

    testWidgets('no bar when sorted by longest since contact', (tester) async {
      seedAlphabet();
      await pumpCirclesApp(tester, people: people);
      expect(find.byKey(const Key('letter-bar')), findsOneWidget);
      await tapKey(tester, 'btn-sort');
      await tester.tap(find.text('Longest since contact'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('letter-bar')), findsNothing);
    });

    testWidgets('a screen reader steps letter by letter', (tester) async {
      final semantics = tester.ensureSemantics();
      seedAlphabet();
      await pumpCirclesApp(tester, people: people);
      final node = tester.getSemantics(find.byKey(const Key('letter-bar')));
      expect(node.label, 'Jump to letter');
      expect(node.value, 'A');
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(const Key('letter-bar'))).value,
        'B',
      );
      semantics.dispose();
    });
  });

  testWidgets('AC6 an empty circle filter says so', (tester) async {
    people.seed('Ann');
    await pumpCirclesApp(tester, people: people);
    await tapKey(tester, 'circle-filter-business');
    expect(find.text('No one in Business yet'), findsOneWidget);
  });

  testWidgets('AC7 editing a person updates the list immediately', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pumpCirclesApp(tester, people: people);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-person-menu');
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    await tester.enterText(field('field-nickname'), 'Annie');
    await tapKey(tester, 'btn-save-person');
    expect(find.text('Annie'), findsWidgets); // person page title

    await pageBack(tester);
    await tester.pumpAndSettle();
    expect(listedNames(tester), ['Annie']);
  });

  testWidgets('AC8 leaving the form with changes asks to discard', (
    tester,
  ) async {
    await pumpCirclesApp(tester, people: people);
    await openAddForm(tester);
    await tester.enterText(field('field-first-name'), 'Ann');
    await tester.pump();

    await pageBack(tester);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen-person-form')), findsOneWidget);

    await pageBack(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('screen-people')), findsOneWidget);
    expect(people.all, isEmpty);
  });

  testWidgets('AC9 archiving hides a person; Archived filter and Unarchive '
      'bring them back', (tester) async {
    final ann = people.seed('Ann');
    people.seed('Bob');
    await pumpCirclesApp(tester, people: people);

    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-person-menu');
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('screen-people')), findsOneWidget);
    expect(listedNames(tester), ['Bob']);
    expect(find.text('Ann archived'), findsOneWidget);

    await search(tester, 'ann');
    expect(listedNames(tester), isEmpty);
    await search(tester, '');

    await tapKey(tester, 'filter-archived');
    expect(listedNames(tester), ['Ann']);
    await tapKey(tester, 'person-${ann.id}');
    expect(find.text('Archived'), findsWidgets);
    await tapKey(tester, 'btn-person-menu');
    await tester.tap(find.text('Unarchive'));
    await tester.pumpAndSettle();
    expect(people.byName('Ann')!.isArchived, isFalse);
  });

  testWidgets('AC9 archive can be undone from the snackbar', (tester) async {
    final ann = people.seed('Ann');
    await pumpCirclesApp(tester, people: people);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-person-menu');
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-undo');
    expect(listedNames(tester), ['Ann']);
  });

  testWidgets('AC10 deleting removes a person; Undo restores them', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pumpCirclesApp(tester, people: people);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-person-menu');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(listedNames(tester), isEmpty);
    expect(find.text('Ann deleted'), findsOneWidget);
    await tapKey(tester, 'btn-undo');
    expect(listedNames(tester), ['Ann']);
  });

  testWidgets('AC11 empty People tab invites to add the first person', (
    tester,
  ) async {
    await pumpCirclesApp(tester, people: people);
    expect(find.byKey(const Key('empty-people')), findsOneWidget);
    expect(find.text('Add your first person'), findsWidgets);
    await tapKey(tester, 'btn-empty-add-person');
    expect(find.byKey(const Key('screen-person-form')), findsOneWidget);
  });

  testWidgets('AC12 two people may share a name', (tester) async {
    people
      ..seed('Maria')
      ..seed('Maria');
    await pumpCirclesApp(tester, people: people);
    expect(listedNames(tester), ['Maria', 'Maria']);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('AC14 list, form and person page meet a11y guidelines '
        '(${mode.name})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue =
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      usePhoneViewport(tester);
      final ann = people.seed('Ελένη', lastName: 'Παππά', notes: 'Likes jazz');
      people.seed('Bob', favorite: true);
      await pumpCirclesApp(tester, people: people);
      await expectMeetsA11yGuidelines(tester);

      await tapKey(tester, 'person-${ann.id}');
      await expectMeetsA11yGuidelines(tester);

      await pageBack(tester);
      await tester.pumpAndSettle();
      await openAddForm(tester);
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC14 200% text: no overflow in list, form, person page', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed(
      'Αλεξάνδρα-Μαρία',
      lastName: 'Παπαδημητροπούλου',
      notes: 'Long notes ' * 20,
    );
    await pumpCirclesApp(tester, people: people);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'person-${ann.id}');
    expect(tester.takeException(), isNull);
    await pageBack(tester);
    await tester.pumpAndSettle();
    await openAddForm(tester);
    expect(tester.takeException(), isNull);
  });

  group('AC15 dev seed data', () {
    testWidgets('the dev build can add 200 fake people', (tester) async {
      await pumpCirclesApp(tester, people: people, flavor: Flavor.dev);
      await tapKey(tester, 'tab-settings');
      await tapKey(tester, 'btn-seed-people');
      expect(people.all, hasLength(200));
      expect(find.text('200 fake people added'), findsOneWidget);
    });

    testWidgets('the prod build has no seed button', (tester) async {
      await pumpCirclesApp(tester, people: people);
      await tapKey(tester, 'tab-settings');
      expect(find.byKey(const Key('btn-seed-people')), findsNothing);
    });
  });

  testWidgets('AC16 favorites are pinned on top and filterable', (
    tester,
  ) async {
    people.seed('Ann');
    final zoe = people.seed('Zoe');
    await pumpCirclesApp(tester, people: people);

    await tapKey(tester, 'person-${zoe.id}');
    expect(find.bySemanticsLabel('Add to favorites'), findsOneWidget);
    await tapKey(tester, 'btn-favorite');
    expect(find.bySemanticsLabel('Remove from favorites'), findsOneWidget);
    await pageBack(tester);
    await tester.pumpAndSettle();

    expect(listedNames(tester), ['Zoe', 'Ann']);
    expect(find.text('Favorites'), findsWidgets); // section header + chip
    await tapKey(tester, 'filter-favorites');
    expect(listedNames(tester), ['Zoe']);
  });

  testWidgets('AC16 empty favorites filter explains how to add one', (
    tester,
  ) async {
    people.seed('Ann');
    await pumpCirclesApp(tester, people: people);
    await tapKey(tester, 'filter-favorites');
    expect(find.text('No favorites yet'), findsOneWidget);
  });

  testWidgets('test plan: 1,000 people build lazily and scroll to the end', (
    tester,
  ) async {
    for (var i = 0; i < 1000; i++) {
      people.seed('Person ${i.toString().padLeft(4, '0')}');
    }
    await pumpCirclesApp(tester, people: people);
    // Lazy list: only the visible rows exist.
    expect(find.byType(PersonTile).evaluate().length, lessThan(30));
    await tester.scrollUntilVisible(
      find.text('Person 0999'),
      2000,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Person 0999'), findsOneWidget);
  });

  testWidgets('AC3 the person page shows the full name under a nickname, '
      'but not when they are the same', (tester) async {
    final lena = people.seed('Eleni', lastName: 'Papa', displayName: 'Lena');
    final ada = people.seed('Ada', displayName: 'Ada');
    await pumpCirclesApp(tester, people: people);

    await tapKey(tester, 'person-${lena.id}');
    expect(find.text('Lena'), findsOneWidget);
    expect(find.text('Eleni Papa'), findsOneWidget);
    await pageBack(tester);
    await tester.pumpAndSettle();

    await tapKey(tester, 'person-${ada.id}');
    expect(find.text('Ada'), findsOneWidget);
  });
}
