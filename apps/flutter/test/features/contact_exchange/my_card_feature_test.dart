import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_contact_methods_repository.dart';
import '../../helpers/fake_my_cards_repository.dart';
import '../../helpers/fake_people_repository.dart';
import '../../helpers/fake_sharer.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// F-015 part 1 acceptance tests: my cards, QR, share, share a person, met
/// at / on (AC1–AC4, AC9–AC11). Receiving cards is part 2.
void main() {
  late FakePeopleRepository people;
  late FakeContactMethodsRepository methods;
  late FakeMyCardsRepository cards;
  late FakeSharer sharer;

  setUp(() {
    people = FakePeopleRepository();
    methods = FakeContactMethodsRepository();
    cards = FakeMyCardsRepository();
    sharer = FakeSharer();
  });

  Future<void> pump(WidgetTester tester, {String? at}) => pumpCirclesApp(
    tester,
    people: people,
    contactMethods: methods,
    myCards: cards,
    sharer: sharer,
    now: DateTime(2026, 11, 24, 12),
    initialLocation: at ?? RoutePaths.people,
  );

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

  Future<void> type(WidgetTester tester, String id, String text) async {
    await tester.ensureVisible(field(id));
    await tester.enterText(field(id), text);
    await tester.pump();
  }

  Future<MyCard> seedWork() => cards.create(
    const MyCardDraft(
      label: 'Work',
      firstName: 'Ann',
      lastName: 'Lee',
      title: 'Engineer',
      company: 'Acme',
      methods: [
        ContactMethodDraft(
          kind: ContactKind.phone,
          value: '+30 691 234 5678',
          label: 'mobile',
          isPrimary: true,
        ),
        ContactMethodDraft(kind: ContactKind.linkedin, value: 'ann-lee'),
      ],
    ),
  );

  String qrData(WidgetTester tester) =>
      tester.widget<QrCode>(find.byType(QrCode)).data;

  testWidgets('AC1 create two cards; the first is the default; edit one', (
    tester,
  ) async {
    await pump(tester, at: RoutePaths.settings);
    await tapKey(tester, 'settings-my-cards');
    expect(find.byKey(const Key('empty-cards')), findsOneWidget);

    await tapKey(tester, 'btn-empty-add-card');
    await type(tester, 'field-card-label', 'Work');
    await type(tester, 'field-card-first', 'Ann');
    await type(tester, 'field-card-company', 'Acme');
    await tapKey(tester, 'btn-add-phone');
    await type(tester, 'field-contact-0', '691 234 5678');
    await tapKey(tester, 'btn-save-card');

    await tapKey(tester, 'btn-add-card');
    await type(tester, 'field-card-label', 'Personal');
    await type(tester, 'field-card-first', 'Ann');
    await tapKey(tester, 'btn-save-card');

    expect(cards.all.map((c) => (c.label, c.isDefault)), [
      ('Work', true),
      ('Personal', false),
    ]);
    expect(cards.all.first.methods.single.value, '691 234 5678');
    expect(find.text('Default'), findsOneWidget);

    await tapKey(tester, 'card-${cards.all.last.id}');
    await tapKey(tester, 'btn-card-menu');
    await tapKey(tester, 'menu-card-default');
    expect(cards.all.first.label, 'Personal');
  });

  testWidgets('AC1 label and first name are required', (tester) async {
    await pump(tester, at: RoutePaths.settings);
    await tapKey(tester, 'settings-my-cards');
    await tapKey(tester, 'btn-empty-add-card');
    AppButton save() => tester.widget<AppButton>(
      find.ancestor(
        of: find.byKey(const Key('btn-save-card')),
        matching: find.byType(AppButton),
      ),
    );
    expect(save().onPressed, isNull);
    await type(tester, 'field-card-label', 'Work');
    expect(save().onPressed, isNull);
    await type(tester, 'field-card-first', 'Ann');
    expect(save().onPressed, isNotNull);
  });

  testWidgets('AC2 the QR code holds the card as a vCard; AC3 Share sends '
      'the .vcf and a text version', (tester) async {
    final work = await seedWork();
    await pump(tester, at: RoutePaths.settings);
    await tapKey(tester, 'settings-my-cards');
    await tapKey(tester, 'card-${work.id}');

    final card = const VCardCodec().decode(qrData(tester)).single;
    expect(card.fullName, 'Ann Lee');
    expect(card.company, 'Acme');
    expect(
      card.methods.map((m) => m.value),
      containsAll(['+30 691 234 5678', 'ann-lee']),
    );

    await tapKey(tester, 'btn-share-card');
    final shared = sharer.shared.single;
    expect(shared.fileName, 'Ann Lee.vcf');
    expect(shared.vcard, contains('BEGIN:VCARD'));
    expect(shared.text, contains('Engineer · Acme'));
    expect(shared.text, contains('+30 691 234 5678'));
  });

  testWidgets('People + → Share my card shows the default card', (
    tester,
  ) async {
    await seedWork();
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-share-my-card');
    expect(find.byKey(const Key('screen-card')), findsOneWidget);
    expect(find.byType(QrCode), findsOneWidget);
  });

  testWidgets('People + → Share my card without a card offers to create '
      'one', (tester) async {
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-share-my-card');
    expect(find.byKey(const Key('empty-cards')), findsOneWidget);
  });

  testWidgets('AC10 BR-CARD-05 a card too big for a QR says so; Share still '
      'works', (tester) async {
    await cards.create(
      MyCardDraft(
        label: 'Big',
        firstName: 'Ann',
        note: 'x' * 140,
        methods: [
          for (var i = 0; i < 20; i++)
            ContactMethodDraft(
              kind: ContactKind.other,
              value: 'https://example.com/a-long-link-number-$i',
              label: 'Link $i',
            ),
        ],
      ),
    );
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-share-my-card');
    expect(find.byKey(const Key('card-qr-too-big')), findsOneWidget);
    expect(find.byType(QrCode), findsNothing);
    await tapKey(tester, 'btn-share-card');
    expect(sharer.shared, hasLength(1));
  });

  group('AC4 share a person', () {
    late String ann;
    late String phone;
    setUp(() {
      ann = people.seed('Ann', lastName: 'Lee', notes: 'secret notes').id;
      phone = methods
          .seed(ann, ContactKind.phone, '+30 691 111 1111', primary: true)
          .id;
      methods.seed(ann, ContactKind.email, 'ann@example.com', primary: true);
    });

    Future<void> openShare(WidgetTester tester) async {
      await tapKey(tester, 'person-$ann');
      await tapKey(tester, 'btn-person-menu');
      await tapKey(tester, 'menu-share-contact');
    }

    testWidgets('BR-CARD-06 asks first; only ticked details and the name '
        'are shared, never notes', (tester) async {
      await pump(tester);
      await openShare(tester);
      await tapKey(tester, 'share-method-$phone'); // untick the phone
      await tapKey(tester, 'btn-share-sheet');
      expect(find.text('Share Ann Lee’s details?'), findsOneWidget);
      await tapKey(tester, 'btn-share-confirm');

      final card = const VCardCodec().decode(sharer.shared.single.vcard).single;
      expect(card.fullName, 'Ann Lee');
      expect(card.methods.map((m) => m.value), ['ann@example.com']);
      expect(sharer.shared.single.vcard, isNot(contains('secret')));
    });

    testWidgets('BR-CARD-06 cancelling shares nothing; QR only after '
        'confirming', (tester) async {
      await pump(tester);
      await openShare(tester);
      await tapKey(tester, 'btn-share-sheet');
      await tapKey(tester, 'btn-share-cancel');
      expect(sharer.shared, isEmpty);

      await tapKey(tester, 'btn-share-qr');
      expect(find.byType(QrCode), findsNothing);
      await tapKey(tester, 'btn-share-confirm');
      expect(find.byType(QrCode), findsOneWidget);
    });

    testWidgets('nothing ticked: nothing can be shared', (tester) async {
      await pump(tester);
      await openShare(tester);
      for (final m in methods.of(ann)) {
        await tapKey(tester, 'share-method-${m.id}');
      }
      expect(find.text('Tick at least one detail to share.'), findsOneWidget);
      final share = tester.widget<AppButton>(
        find.ancestor(
          of: find.byKey(const Key('btn-share-sheet')),
          matching: find.byType(AppButton),
        ),
      );
      expect(share.onPressed, isNull);
    });
  });

  testWidgets('AC9 Met at / Met on are saved from the form and shown on '
      'the page', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-add-contact'); // opens the person form
    await type(tester, 'field-met-where', 'Web Summit');
    await tapKey(tester, 'btn-met-on');
    await tester.tap(find.text('12'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-save-person');

    final saved = people.byName('Ann')!;
    expect(saved.metWhere, 'Web Summit');
    expect(saved.metOn, DateTime.utc(2026, 11, 12));
    expect(find.text('Met at Web Summit · Nov 12, 2026'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC11 card, editor and share screen meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final work = await seedWork();
      final ann = people.seed('Ann');
      methods.seed(ann.id, ContactKind.phone, '691', primary: true);
      await pump(tester, at: RoutePaths.settings);
      await tapKey(tester, 'settings-my-cards');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'card-${work.id}');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-card-menu');
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC11 200% text: card, editor and share screen fit', (
    tester,
  ) async {
    usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final work = await seedWork();
    final ann = people.seed('Ann');
    methods.seed(ann.id, ContactKind.phone, '691', primary: true);
    await pump(tester, at: RoutePaths.settings);
    await tapKey(tester, 'settings-my-cards');
    await tapKey(tester, 'card-${work.id}');
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-card-menu');
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'tab-people');
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-person-menu');
    await tapKey(tester, 'menu-share-contact');
    expect(tester.takeException(), isNull);
  });
}
