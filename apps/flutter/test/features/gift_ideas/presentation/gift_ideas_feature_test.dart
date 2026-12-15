import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_facts_repository.dart';
import '../../../helpers/fake_gift_ideas_repository.dart';
import '../../../helpers/fake_notification_service.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';

/// F-022 acceptance tests; "now" is Saturday 5 December 2026, 10:00.
void main() {
  late FakePeopleRepository people;
  late FakeFactsRepository facts;
  late FakeGiftIdeasRepository gifts;
  late FakeDatesRepository dates;
  late FakeSettingsRepository settings;
  late FakeNotificationService notifications;
  final now = DateTime(2026, 12, 5, 10);

  setUp(() {
    people = FakePeopleRepository();
    facts = FakeFactsRepository();
    gifts = FakeGiftIdeasRepository();
    dates = FakeDatesRepository(people);
    settings = FakeSettingsRepository();
    notifications = FakeNotificationService(permitted: true);
  });

  Future<void> pump(WidgetTester tester) => pumpCirclesApp(
    tester,
    people: people,
    facts: facts,
    giftIdeas: gifts,
    dates: dates,
    settings: settings,
    notifications: notifications,
    now: now,
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
  }

  Finder field(String id) => find.descendant(
    of: find.byKey(Key(id)),
    matching: find.byType(EditableText),
  );

  Finder inSuggestions(Finder f) => find.descendant(
    of: find.byKey(const Key('gift-suggestions')),
    matching: f,
  );

  Future<void> openProfile(WidgetTester tester, String personId) =>
      tapKey(tester, 'person-$personId');

  Future<void> addIdea(WidgetTester tester, String text) async {
    await tapKey(tester, 'btn-add-gift-idea');
    await tester.enterText(field('field-gift-idea'), text);
    await tester.pump();
    await tapKey(tester, 'btn-save-gift-idea');
  }

  testWidgets('empty state invites a first idea', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    expect(
      find.text('No gift ideas yet. Note one whenever it comes to mind.'),
      findsOneWidget,
    );
  });

  testWidgets('AC1 add; tick Given moves it to the history with today; '
      'untick brings it back (BR-GIFT-01/02)', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    await addIdea(tester, '  Hiking boots ');

    final idea = gifts.of(ann.id).single;
    expect(idea.text, 'Hiking boots');
    expect(find.text('Hiking boots'), findsOneWidget);

    await tapKey(tester, 'gift-given-${idea.id}');
    expect(gifts.of(ann.id).single.givenOn, DateTime.utc(2026, 12, 5));
    expect(find.text('Hiking boots'), findsNothing); // collapsed
    final history = find.byKey(const Key('btn-gift-history'));
    expect(
      tester.getSemantics(history),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        hasExpandedState: true,
        isExpanded: false,
        label: 'Given (1)',
      ),
    );
    await tapKey(tester, 'btn-gift-history');
    expect(
      tester.getSemantics(history),
      isSemantics(hasExpandedState: true, isExpanded: true),
    );
    expect(find.text('Given (1)'), findsOneWidget);
    expect(find.text('Hiking boots'), findsOneWidget);
    expect(find.text('Given Dec 5, 2026'), findsOneWidget);

    await tapKey(tester, 'gift-given-${idea.id}');
    expect(gifts.of(ann.id).single.givenOn, isNull);
    expect(find.byKey(const Key('btn-gift-history')), findsNothing);
    expect(find.text('Hiking boots'), findsOneWidget);
  });

  testWidgets("change 1: a given gift's day can be changed, never to a "
      'future day; open ideas have no such item', (tester) async {
    final ann = people.seed('Ann');
    gifts
      ..seed(ann.id, 'Scarf', givenOn: DateTime.utc(2026, 12, 5))
      ..seed(ann.id, 'Book');
    final scarf = gifts.of(ann.id).firstWhere((g) => g.text == 'Scarf');
    final book = gifts.of(ann.id).firstWhere((g) => g.text == 'Book');
    await pump(tester);
    await openProfile(tester, ann.id);

    await tapKey(tester, 'gift-menu-${book.id}');
    expect(find.byKey(Key('gift-given-date-${book.id}')), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await tapKey(tester, 'btn-gift-history');
    await tapKey(tester, 'gift-menu-${scarf.id}');
    await tapKey(tester, 'gift-given-date-${scarf.id}');
    await tester.tap(find.text('20'), warnIfMissed: false); // future: disabled
    await tester.tap(find.text('1'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      gifts.of(ann.id).firstWhere((g) => g.id == scarf.id).givenOn,
      DateTime.utc(2026, 12),
    );
    expect(find.text('Given Dec 1, 2026'), findsOneWidget);
  });

  testWidgets('Save stays disabled for a blank idea', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-add-gift-idea');
    await tester.enterText(field('field-gift-idea'), '   ');
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn-save-gift-idea')));
    await tester.pumpAndSettle();
    expect(gifts.of(ann.id), isEmpty);
  });

  testWidgets('AC2 suggestions: fitting their interests first, then the '
      'rest; all 30 can be reached (BR-GIFT-03)', (tester) async {
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    final cleo = people.seed('Cleo');
    await facts.create(
      ann.id,
      const FactDraft(type: FactType.like, body: 'Hiking'),
    );
    gifts
      ..seed(bob.id, 'Hiking boots')
      ..seed(cleo.id, 'Board game');
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-add-gift-idea');

    expect(inSuggestions(find.text('Fits their interests')), findsOneWidget);
    expect(inSuggestions(find.text('Other ideas')), findsOneWidget);
    final fits = tester.getTopLeft(find.text('Fits their interests')).dy;
    final boots = tester.getTopLeft(find.text('Hiking boots')).dy;
    final other = tester.getTopLeft(find.text('Other ideas')).dy;
    final game = tester.getTopLeft(find.text('Board game')).dy;
    expect(fits < boots && boots < other && other < game, isTrue);
  });

  testWidgets('AC2 with 30 ideas in the pool, all 30 are listed', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    for (var i = 0; i < 30; i++) {
      gifts.seed(bob.id, 'Idea $i');
    }
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-add-gift-idea');
    await tester.ensureVisible(find.byKey(const Key('gift-suggestion-29')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gift-suggestion-29')), findsOneWidget);
    expect(find.text('Idea 0'), findsOneWidget); // oldest is last
  });

  testWidgets('AC3 typing filters (accents ignored); a tap fills the field '
      "and copies the text; Bob's idea is unchanged", (tester) async {
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    final cleo = people.seed('Cleo');
    final boots = gifts.seed(bob.id, 'Hiking boots');
    gifts
      ..seed(cleo.id, 'Scarf')
      ..seed(cleo.id, 'Βόρεια μουσική');
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-add-gift-idea');
    await tester.enterText(field('field-gift-idea'), 'BO');
    await tester.pump();
    expect(inSuggestions(find.text('Hiking boots')), findsOneWidget);
    expect(inSuggestions(find.text('Scarf')), findsNothing);

    await tester.enterText(field('field-gift-idea'), 'βορ');
    await tester.pump();
    expect(inSuggestions(find.text('Βόρεια μουσική')), findsOneWidget);

    await tester.enterText(field('field-gift-idea'), 'hik');
    await tester.pump();
    await tapKey(tester, 'gift-suggestion-0');
    expect(
      tester.widget<EditableText>(field('field-gift-idea')).controller.text,
      'Hiking boots',
    );
    await tapKey(tester, 'btn-save-gift-idea');
    expect(gifts.of(ann.id).single.text, 'Hiking boots');
    expect(gifts.of(bob.id).single, boots);
  });

  testWidgets('no ideas anywhere: no suggestions list', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-add-gift-idea');
    expect(find.byKey(const Key('gift-suggestions')), findsNothing);
  });

  testWidgets('edit from the menu; AC4 delete with Undo', (tester) async {
    final ann = people.seed('Ann');
    final idea = gifts.seed(ann.id, 'Boots');
    await pump(tester);
    await openProfile(tester, ann.id);

    await tapKey(tester, 'gift-menu-${idea.id}');
    await tapKey(tester, 'gift-edit-${idea.id}');
    expect(find.byKey(const Key('gift-suggestions')), findsNothing);
    await tester.enterText(field('field-gift-idea'), 'Hiking boots');
    await tester.pump();
    await tapKey(tester, 'btn-save-gift-idea');
    expect(gifts.of(ann.id).single.text, 'Hiking boots');

    await tapKey(tester, 'gift-menu-${idea.id}');
    await tapKey(tester, 'gift-delete-${idea.id}');
    expect(gifts.of(ann.id), isEmpty);
    expect(find.text('Gift idea deleted'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn-undo')));
    await tester.pumpAndSettle();
    expect(gifts.of(ann.id), hasLength(1));
  });

  testWidgets('Upcoming birthday shows the count of open ideas only, never '
      'the text (BR-GIFT-04)', (tester) async {
    final ann = people.seed('Ann');
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(12, 6)),
    );
    gifts
      ..seed(ann.id, 'Secret scarf')
      ..seed(ann.id, 'Secret tea')
      ..seed(ann.id, 'Old book', givenOn: DateTime.utc(2025, 12, 6));
    await pump(tester);
    await tapKey(tester, 'tab-upcoming');
    await tapKey(tester, 'day-2026-12-06');
    expect(find.textContaining('2 gift ideas'), findsOneWidget);
    expect(find.textContaining('Secret'), findsNothing);
  });

  testWidgets('AC5 nothing about gift ideas reaches notifications', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await dates.create(
      ann.id,
      const DateDraft(kind: DateKind.birthday, date: StoredDate(12, 6)),
    );
    gifts.seed(ann.id, 'Secret scarf');
    await pump(tester);
    final texts = [for (final n in notifications.scheduled) n.title];
    expect(texts.where((t) => t.contains('Secret')), isEmpty);
    expect(texts.where((t) => t.contains('gift')), isEmpty);
  });

  for (final dark in [false, true]) {
    testWidgets('AC6 profile and sheet meet a11y guidelines in Greek '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      usePhoneViewport(tester);
      settings.language = 'el';
      final eleni = people.seed('Ελένη');
      final maria = people.seed('Μαρία');
      await facts.create(
        eleni.id,
        const FactDraft(type: FactType.like, body: 'Χορός'),
      );
      gifts
        ..seed(eleni.id, 'Παπούτσια χορού')
        ..seed(eleni.id, 'Βιβλίο', givenOn: DateTime.utc(2026, 5, 12))
        ..seed(maria.id, 'Μαθήματα για χορός');
      await pump(tester);
      await openProfile(tester, eleni.id);
      expect(find.text('Ιδέες για δώρα'), findsOneWidget);
      await expectMeetsA11yGuidelines(tester);
      // The history rows, scrolled into the middle (a button half under the
      // app bar would fail the tap-size check, not a real problem).
      await tapKey(tester, 'btn-gift-history');
      await tester.dragUntilVisible(
        find.text('Βιβλίο'),
        find.byType(Scrollable).first,
        const Offset(0, -100),
      );
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
      await tester.pumpAndSettle();
      await expectMeetsA11yGuidelines(tester);

      await tapKey(tester, 'btn-add-gift-idea');
      expect(find.text('Ταιριάζει με τα ενδιαφέροντά τους'), findsOneWidget);
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC6 200% text: section and sheet do not overflow; Save stays '
      'above the suggestions', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    usePhoneViewport(tester);
    final ann = people.seed('Ann');
    final bob = people.seed('Bob');
    gifts
      ..seed(ann.id, 'A very long gift idea text ' * 6)
      ..seed(ann.id, 'Given one', givenOn: DateTime.utc(2026, 5, 12));
    for (var i = 0; i < 10; i++) {
      gifts.seed(bob.id, 'Idea number $i for someone');
    }
    await pump(tester);
    await openProfile(tester, ann.id);
    await tapKey(tester, 'btn-gift-history');
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-add-gift-idea');
    expect(tester.takeException(), isNull);
    expect(
      tester.getBottomLeft(find.byKey(const Key('btn-save-gift-idea'))).dy,
      lessThanOrEqualTo(
        tester.getTopLeft(find.byKey(const Key('gift-suggestions'))).dy,
      ),
    );
  });
}
