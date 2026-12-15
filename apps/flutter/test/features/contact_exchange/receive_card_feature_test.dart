import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_card_scanner.dart';
import '../../helpers/fake_contact_methods_repository.dart';
import '../../helpers/fake_facts_repository.dart';
import '../../helpers/fake_follow_ups_repository.dart';
import '../../helpers/fake_people_repository.dart';
import '../../helpers/fake_settings_repository.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// F-015 part 2 acceptance tests: scan a card, open a `.vcf`, New contact
/// (AC5–AC8, AC11) on a fake scanner and fake incoming files.
void main() {
  late FakePeopleRepository people;
  late FakeContactMethodsRepository methods;
  late FakeFactsRepository facts;
  late FakeFollowUpsRepository followUps;
  late FakeCardScanner scanner;
  late FakeIncomingCards incoming;
  final now = DateTime(2026, 11, 24, 18);

  const codec = VCardCodec();
  final maria = codec.encode(
    const SharedCard(
      firstName: 'Maria',
      lastName: 'Papadopoulou',
      title: 'Engineer',
      company: 'Acme',
      methods: [
        ContactMethodDraft(
          kind: ContactKind.phone,
          value: '+30 691 234 5678',
          label: 'mobile',
        ),
        ContactMethodDraft(kind: ContactKind.email, value: 'maria@example.com'),
        ContactMethodDraft(kind: ContactKind.linkedin, value: 'maria-p'),
      ],
    ),
  );

  setUp(() {
    people = FakePeopleRepository();
    methods = FakeContactMethodsRepository();
    facts = FakeFactsRepository();
    followUps = FakeFollowUpsRepository(people);
    scanner = FakeCardScanner()..next = maria;
    incoming = FakeIncomingCards();
  });

  Future<void> pump(WidgetTester tester) async {
    await pumpCirclesApp(
      tester,
      people: people,
      contactMethods: methods,
      facts: facts,
      followUps: followUps,
      settings: FakeSettingsRepository(),
      scanner: scanner,
      incoming: incoming,
      now: now,
    );
    await settleAsync(tester);
  }

  Finder field(String id) => find.descendant(
    of: find.byKey(Key(id)),
    matching: find.byType(EditableText),
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await settleAsync(tester);
  }

  Future<void> scan(WidgetTester tester) async {
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-scan-card');
    await tapKey(tester, 'btn-start-camera');
    await tapKey(tester, 'fake-scan');
  }

  testWidgets('AC5 explainer before the camera; a contact QR opens New '
      'contact', (tester) async {
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-scan-card');
    expect(find.byKey(const Key('empty-camera-explainer')), findsOneWidget);
    expect(find.byKey(const Key('fake-scan')), findsNothing);
    await tapKey(tester, 'btn-start-camera');
    await tapKey(tester, 'fake-scan');
    expect(find.byKey(const Key('screen-received-card')), findsOneWidget);
    expect(find.text('Maria Papadopoulou'), findsOneWidget);
    expect(find.text('Engineer · Acme'), findsOneWidget);
  });

  testWidgets('AC5 a QR that is not a contact says so and keeps scanning', (
    tester,
  ) async {
    scanner.next = 'https://example.com';
    await pump(tester);
    await scan(tester);
    expect(find.text('This QR code isn’t a contact card'), findsOneWidget);
    expect(find.byKey(const Key('fake-scan')), findsOneWidget);
  });

  testWidgets('AC5 camera refused: explanation and Open settings', (
    tester,
  ) async {
    scanner.denied = true;
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-scan-card');
    await tapKey(tester, 'btn-start-camera');
    expect(find.byKey(const Key('empty-camera-denied')), findsOneWidget);
    expect(find.byKey(const Key('btn-open-settings')), findsOneWidget);
  });

  testWidgets('AC7 BR-CARD-03/04 Add creates the person with circle, met '
      'at / on, methods and an occupation fact', (tester) async {
    await pump(tester);
    await scan(tester);
    await tapKey(tester, 'received-circle-business');
    await tester.enterText(field('field-received-met-where'), 'Web Summit');
    await tester.pump();
    await tapKey(tester, 'received-method-2'); // untick LinkedIn
    await tapKey(tester, 'btn-received-add');

    final m = people.byName('Maria')!;
    expect(m.circleId, 'business');
    expect(m.metWhere, 'Web Summit');
    expect(m.metOn, DateTime.utc(2026, 11, 24));
    expect(methods.of(m.id).map((x) => x.value), [
      '+30 691 234 5678',
      'maria@example.com',
    ]);
    expect(facts.of(m.id).single.type, FactType.occupation);
    expect(facts.of(m.id).single.body, 'Engineer · Acme');
    expect(find.byKey(Key('screen-person-${m.id}')), findsOneWidget);
    expect(find.text('Met at Web Summit · Nov 24, 2026'), findsOneWidget);
  });

  testWidgets('Flow 5: the next card the same day gets the same "Met at"', (
    tester,
  ) async {
    await pump(tester);
    await scan(tester);
    await tester.enterText(field('field-received-met-where'), 'Web Summit');
    await tester.pump();
    await tapKey(tester, 'btn-received-add');
    await pageBack(tester);
    await tester.pumpAndSettle();

    scanner.next = codec.encode(const SharedCard(firstName: 'Nikos'));
    await scan(tester);
    expect(
      tester
          .widget<EditableText>(field('field-received-met-where'))
          .controller
          .text,
      'Web Summit',
    );
  });

  testWidgets('AC7 "Add a follow-up next" opens the follow-up sheet', (
    tester,
  ) async {
    await pump(tester);
    await scan(tester);
    await tapKey(tester, 'switch-received-follow-up');
    await tapKey(tester, 'btn-received-add');
    expect(find.byKey(const Key('btn-save-follow-up')), findsOneWidget);
  });

  testWidgets('AC8 BR-CARD-03 a matching number offers Update, which adds '
      'only what is new', (tester) async {
    final m = people.seed('Maria');
    methods.seed(m.id, ContactKind.phone, '691 234 5678', primary: true);
    await pump(tester);
    await scan(tester);
    expect(find.text('Maria is already in Kinlines'), findsOneWidget);
    await tapKey(tester, 'btn-received-update');

    expect(people.all, hasLength(1));
    expect(methods.of(m.id).map((x) => x.value), [
      '691 234 5678',
      'maria@example.com',
      'maria-p',
    ]);
    expect(find.text('2 new details for Maria'), findsOneWidget);
  });

  testWidgets('AC8 a deleted person is not a match', (tester) async {
    final m = people.seed('Maria');
    methods.seed(m.id, ContactKind.email, 'maria@example.com');
    methods.deletedPeople.add(m.id);
    await pump(tester);
    await scan(tester);
    expect(find.byKey(const Key('card-received-match')), findsNothing);
  });

  testWidgets('AC6 a .vcf opened while running opens New contact; several '
      'cards → pick one', (tester) async {
    await pump(tester);
    incoming.open(maria + codec.encode(const SharedCard(firstName: 'Nikos')));
    await settleAsync(tester);
    expect(find.text('Which contact?'), findsOneWidget);
    await tapKey(tester, 'received-pick-1');
    expect(find.text('Nikos'), findsOneWidget);
    expect(find.byKey(const Key('btn-received-add')), findsOneWidget);
  });

  testWidgets('AC6 a .vcf that launched the app opens New contact', (
    tester,
  ) async {
    incoming.atStart = maria;
    await pump(tester);
    expect(find.byKey(const Key('screen-received-card')), findsOneWidget);
  });

  testWidgets('AC6 an unreadable file says so', (tester) async {
    await pump(tester);
    incoming.open('not a card');
    await settleAsync(tester);
    expect(
      find.text('This file isn’t a contact card Kinlines can read'),
      findsOneWidget,
    );
  });

  for (final dark in [false, true]) {
    testWidgets('AC11 scan explainer and New contact meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pump(tester);
      await tapKey(tester, 'btn-add-person');
      await tapKey(tester, 'menu-scan-card');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-start-camera');
      await tapKey(tester, 'fake-scan');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC11 200% text: New contact fits', (tester) async {
    usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final m = people.seed('Maria');
    methods.seed(m.id, ContactKind.email, 'maria@example.com');
    await pump(tester);
    await scan(tester);
    expect(tester.takeException(), isNull);
  });
}
