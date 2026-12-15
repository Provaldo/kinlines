import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_facts_repository.dart';
import '../../../helpers/fake_links_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-003 acceptance tests on the real app with fake repositories.
void main() {
  late FakePeopleRepository people;
  late FakeFactsRepository facts;
  late FakeLinksRepository links;

  setUp(() {
    people = FakePeopleRepository();
    facts = FakeFactsRepository();
    links = FakeLinksRepository(people);
  });

  Future<void> pump(WidgetTester tester) =>
      pumpCirclesApp(tester, people: people, facts: facts, links: links);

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

  Future<void> openProfile(WidgetTester tester, String personId) =>
      tapKey(tester, 'person-$personId');

  Future<void> addFact(
    WidgetTester tester, {
    required FactType type,
    required String body,
    bool pin = false,
  }) async {
    await tapKey(tester, 'btn-add-fact');
    await tapKey(tester, 'fact-type-${type.key}');
    await tester.enterText(field('field-fact-body'), body);
    await tester.pump();
    if (pin) await tapKey(tester, 'switch-fact-pin');
    await tapKey(tester, 'btn-save-fact');
  }

  testWidgets('AC1 adding a fact shows it with its type label', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    await addFact(tester, type: FactType.dream, body: 'Sail around Greece');

    expect(find.text('Sail around Greece'), findsOneWidget);
    expect(find.text('Dream'), findsWidgets);
    expect(facts.of(ann.id).single.type, FactType.dream);
  });

  testWidgets('AC2 Save is disabled while the text is empty', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-add-fact');
    await tester.enterText(field('field-fact-body'), '   ');
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn-save-fact')));
    await tester.pumpAndSettle();
    expect(facts.of(ann.id), isEmpty);
    expect(find.text('Write something'), findsOneWidget);
  });

  testWidgets('AC3 pinned first, then by type', (tester) async {
    final ann = people.seed('Ann');
    await facts.create(
      ann.id,
      const FactDraft(type: FactType.like, body: 'Tea'),
    );
    await facts.create(
      ann.id,
      const FactDraft(type: FactType.nickname, body: 'Annie'),
    );
    await facts.create(
      ann.id,
      const FactDraft(type: FactType.fear, body: 'Spiders', pinned: true),
    );
    await pump(tester);
    await openProfile(tester, ann.id);

    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('Spiders'), lessThan(y('Annie')));
    expect(y('Annie'), lessThan(y('Tea')));
  });

  testWidgets('AC4 sensitive facts are hidden until tapped, also from '
      'screen readers', (tester) async {
    final ann = people.seed('Ann');
    await facts.create(
      ann.id,
      const FactDraft(type: FactType.fear, body: 'Deep water', sensitive: true),
    );
    await pump(tester);
    await openProfile(tester, ann.id);

    expect(find.text('Deep water'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Deep water')), findsNothing);
    expect(find.text('Sensitive · tap to show'), findsOneWidget);

    await tester.ensureVisible(find.text('Sensitive · tap to show'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sensitive · tap to show'));
    await tester.pumpAndSettle();
    expect(find.text('Deep water'), findsOneWidget);

    // Leaving and coming back hides it again.
    await pageBack(tester);
    await tester.pumpAndSettle();
    await openProfile(tester, ann.id);
    expect(find.text('Deep water'), findsNothing);
  });

  testWidgets('AC5 Health facts default to sensitive', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    await addFact(tester, type: FactType.health, body: 'Asthma');
    expect(facts.of(ann.id).single.sensitive, isTrue);
    expect(find.text('Asthma'), findsNothing);
  });

  testWidgets('AC6 editing and deleting a fact, with Undo', (tester) async {
    final ann = people.seed('Ann');
    final f = await facts.create(
      ann.id,
      const FactDraft(type: FactType.like, body: 'Tea'),
    );
    await pump(tester);
    await openProfile(tester, ann.id);

    await tapKey(tester, 'fact-${f.id}');
    await tester.enterText(field('field-fact-body'), 'Green tea');
    await tapKey(tester, 'btn-save-fact');
    expect(find.text('Green tea'), findsOneWidget);

    await tapKey(tester, 'fact-${f.id}');
    await tapKey(tester, 'btn-delete-fact');
    expect(find.text('Green tea'), findsNothing);
    expect(find.text('Fact deleted'), findsOneWidget);
    await tapKey(tester, 'btn-undo');
    expect(find.text('Green tea'), findsOneWidget);
  });

  testWidgets('AC7 a link to someone in the app shows on both profiles and '
      'opens the other profile', (tester) async {
    final eleni = people.seed('Eleni');
    final maria = people.seed('Maria');
    await pump(tester);
    await openProfile(tester, eleni.id);

    await tapKey(tester, 'btn-add-link');
    await tapKey(tester, 'relation-sibling');
    await tester.enterText(field('field-link-search'), 'mar');
    await tester.pumpAndSettle();
    await tapKey(tester, 'link-target-${maria.id}');
    await tapKey(tester, 'btn-save-link');

    expect(find.text('Sibling · Maria'), findsOneWidget);
    await tester.tap(find.text('Sibling · Maria'));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('screen-person-${maria.id}')), findsOneWidget);
    expect(find.text('Sibling · Eleni'), findsOneWidget);
  });

  testWidgets('AC8 boss shows as employee on the other profile', (
    tester,
  ) async {
    final nikos = people.seed('Nikos');
    final anna = people.seed('Anna');
    await links.create(
      nikos.id,
      LinkDraft(relation: Relation.boss, relatedPersonId: anna.id),
    );
    await pump(tester);
    await openProfile(tester, anna.id);
    expect(find.text('Employee · Nikos'), findsOneWidget);
  });

  testWidgets('AC9 a free-text name is saved only on this profile', (
    tester,
  ) async {
    final eleni = people.seed('Eleni');
    await pump(tester);
    await openProfile(tester, eleni.id);
    await tapKey(tester, 'btn-add-link');
    await tapKey(tester, 'relation-partner');
    await tester.enterText(field('field-link-search'), 'Marco');
    await tester.pumpAndSettle();
    await tapKey(tester, 'link-use-name');
    await tapKey(tester, 'btn-save-link');

    expect(find.text('Partner · Marco'), findsOneWidget);
    expect((await links.linksTouching(eleni.id)).single.name, 'Marco');
  });

  testWidgets('AC10 you cannot pick yourself, nor add a duplicate', (
    tester,
  ) async {
    final eleni = people.seed('Eleni');
    final maria = people.seed('Maria');
    await links.create(
      eleni.id,
      LinkDraft(relation: Relation.sibling, relatedPersonId: maria.id),
    );
    await pump(tester);
    await openProfile(tester, eleni.id);
    await tapKey(tester, 'btn-add-link');
    await tester.enterText(field('field-link-search'), 'e');
    await tester.pumpAndSettle();
    expect(find.byKey(Key('link-target-${eleni.id}')), findsNothing);

    await tapKey(tester, 'relation-sibling');
    await tester.enterText(field('field-link-search'), 'mar');
    await tester.pumpAndSettle();
    await tapKey(tester, 'link-target-${maria.id}');
    await tester.tap(find.byKey(const Key('btn-save-link')));
    await tester.pumpAndSettle();
    expect(find.text('Already added with this relation'), findsOneWidget);
    expect(await links.linksTouching(eleni.id), hasLength(1));
  });

  testWidgets('AC11 links to a deleted person disappear; archived ones are '
      'marked', (tester) async {
    final eleni = people.seed('Eleni');
    final maria = people.seed('Maria');
    final zoe = people.seed('Zoe');
    await links.create(
      eleni.id,
      LinkDraft(relation: Relation.friend, relatedPersonId: maria.id),
    );
    await links.create(
      eleni.id,
      LinkDraft(relation: Relation.colleague, relatedPersonId: zoe.id),
    );
    await people.delete(maria.id);
    await people.setArchived(zoe.id, archived: true);
    await pump(tester);
    await openProfile(tester, eleni.id);

    expect(find.text('Friend · Maria'), findsNothing);
    expect(find.text('Colleague · Zoe'), findsOneWidget);
    expect(find.text('Archived'), findsOneWidget);
  });

  testWidgets('deleting a link offers Undo', (tester) async {
    final eleni = people.seed('Eleni');
    final l = await links.create(
      eleni.id,
      const LinkDraft(relation: Relation.pet, name: 'Luna'),
    );
    await pump(tester);
    await openProfile(tester, eleni.id);
    await tapKey(tester, 'link-menu-${l.id}');
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Pet · Luna'), findsNothing);
    await tapKey(tester, 'btn-undo');
    expect(find.text('Pet · Luna'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC13 profile and editors meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      usePhoneViewport(tester);
      final eleni = people.seed('Ελένη');
      final maria = people.seed('Μαρία');
      await facts.create(
        eleni.id,
        const FactDraft(type: FactType.like, body: 'Χορός', pinned: true),
      );
      await links.create(
        eleni.id,
        LinkDraft(relation: Relation.sibling, relatedPersonId: maria.id),
      );
      await pump(tester);
      await openProfile(tester, eleni.id);
      await expectMeetsA11yGuidelines(tester);

      await tapKey(tester, 'btn-add-fact');
      await expectMeetsA11yGuidelines(tester);
      await tester.tapAt(const Offset(10, 10)); // dismiss sheet
      await tester.pumpAndSettle();

      await tapKey(tester, 'btn-add-link');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC13 200% text: profile and editors do not overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final eleni = people.seed('Ελένη');
    await facts.create(
      eleni.id,
      FactDraft(
        type: FactType.importantInfo,
        title: 'Μεγάλος τίτλος',
        body: 'Πολύ μεγάλο κείμενο ' * 10,
      ),
    );
    await pump(tester);
    await openProfile(tester, eleni.id);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-add-fact');
    expect(tester.takeException(), isNull);
  });
}
