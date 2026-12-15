import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_contact_methods_repository.dart';
import '../../../helpers/fake_contacts_source.dart';
import '../../../helpers/fake_dates_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-010 acceptance tests for importing phone contacts (AC2–AC6, AC8), on
/// a fake address book (no plugin in tests, ADR-0016).
void main() {
  late FakePeopleRepository people;
  late FakeContactMethodsRepository methods;
  late FakeDatesRepository dates;
  late FakeContactsSource phone;

  const maria = PhoneContact(
    id: '5',
    displayName: 'Maria Papadopoulou',
    firstName: 'Maria',
    lastName: 'Papadopoulou',
    numbers: [
      PhoneNumber('6912345678', label: PhoneLabel.mobile),
      PhoneNumber('+306912345678', label: PhoneLabel.mobile),
    ],
    emails: [PhoneEmail('maria@example.com', label: PhoneLabel.home)],
    apps: {PhoneApp.whatsapp: '+306912345678'},
    birthday: (month: 3, day: 14, year: 1990),
  );
  const nikos = PhoneContact(
    id: '6',
    displayName: 'Nikos Georgiou',
    firstName: 'Nikos',
    lastName: 'Georgiou',
    numbers: [PhoneNumber('6900000001', label: PhoneLabel.mobile)],
  );
  const eleni = PhoneContact(
    id: '7',
    displayName: 'Eleni K',
    firstName: 'Eleni',
    nickname: 'Lena',
    emails: [PhoneEmail('eleni@example.com')],
    birthday: (month: 12, day: 1, year: null),
  );
  const zoe = PhoneContact(id: '8', displayName: 'Zoe', firstName: 'Zoe');

  setUp(() {
    people = FakePeopleRepository();
    methods = FakeContactMethodsRepository();
    dates = FakeDatesRepository(people);
    phone = FakeContactsSource(contacts: [maria, nikos, eleni, zoe]);
  });

  Future<void> pump(WidgetTester tester) => pumpCirclesApp(
    tester,
    people: people,
    contactMethods: methods,
    dates: dates,
    contactsSource: phone,
  );

  Finder field(String id) => find.descendant(
    of: find.byKey(Key(id)),
    matching: find.byType(EditableText),
  );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    // Import and update do async work that doesn't schedule frames.
    await settleAsync(tester);
  }

  Future<void> openImport(WidgetTester tester) async {
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-import-contacts');
  }

  bool enabled(WidgetTester tester, String contactId) => tester
      .widget<CheckboxListTile>(
        find.descendant(
          of: find.byKey(Key('import-contact-$contactId')),
          matching: find.byType(CheckboxListTile),
        ),
      )
      .enabled!;

  testWidgets('AC2 explainer first; allowing shows the list', (tester) async {
    phone
      ..current = ContactsAccess.notAsked
      ..onRequest = ContactsAccess.granted;
    await pump(tester);
    await openImport(tester);

    expect(find.byKey(const Key('empty-contacts-explainer')), findsOneWidget);
    expect(phone.requests, 0, reason: 'no OS dialog before the explainer');
    expect(phone.listCalls, 0, reason: 'nothing read without access');
    await tapKey(tester, 'btn-allow-contacts');
    expect(phone.requests, 1);
    expect(find.byKey(const Key('import-contact-5')), findsOneWidget);
  });

  testWidgets('AC2 denied: explanation and Open settings; manual entry still '
      'works', (tester) async {
    phone
      ..current = ContactsAccess.denied
      ..onRequest = ContactsAccess.blocked;
    await pump(tester);
    await openImport(tester);
    await tapKey(tester, 'btn-allow-contacts');

    expect(find.byKey(const Key('empty-contacts-blocked')), findsOneWidget);
    await tapKey(tester, 'btn-open-settings');
    expect(phone.settingsOpened, 1);

    await pageBack(tester);
    await tester.pumpAndSettle();
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-add-person');
    await tester.enterText(field('field-first-name'), 'Ann');
    await tester.pump();
    await tapKey(tester, 'btn-save-person');
    expect(people.byName('Ann'), isNotNull);
  });

  testWidgets('AC3 BR-CONTACT-01 picking 3 contacts and a circle adds 3 '
      'people with numbers, emails, apps and birthdays', (tester) async {
    await pump(tester);
    await openImport(tester);
    for (final id in ['5', '6', '7']) {
      await tapKey(tester, 'import-contact-$id');
    }
    expect(find.text('Add 3 people'), findsOneWidget);
    await tapKey(tester, 'import-circle');
    await tapKey(tester, 'import-circle-family');
    await tapKey(tester, 'btn-import');

    expect(find.text('3 people added'), findsOneWidget);
    expect(
      people.all.map((p) => p.firstName),
      unorderedEquals(['Maria', 'Nikos', 'Eleni']),
    );
    expect(people.all.every((p) => p.circleId == 'family'), isTrue);

    final m = people.byName('Maria')!;
    expect(m.phoneContactId, '5');
    expect(methods.of(m.id).map((x) => (x.kind, x.value)), [
      (ContactKind.phone, '6912345678'),
      (ContactKind.email, 'maria@example.com'),
      (ContactKind.whatsapp, ''),
    ]);
    expect(dates.of(m.id).single.date, const StoredDate(3, 14, year: 1990));

    final e = people.byName('Eleni')!;
    expect(e.displayName, 'Lena');
    expect(dates.of(e.id).single.date, const StoredDate(12, 1));
    expect(dates.of(people.byName('Nikos')!.id), isEmpty);
  });

  testWidgets('AC3 BR-CONTACT-02 contacts already in Circles are marked and '
      "can't be picked; a deleted person frees the contact", (tester) async {
    people.seed('Maria', phoneContactId: '5');
    final gone = people.seed('Nikos', phoneContactId: '6');
    await people.delete(gone.id);
    await pump(tester);
    await openImport(tester);

    expect(enabled(tester, '5'), isFalse);
    expect(find.text('Already in Kinlines'), findsOneWidget);
    expect(enabled(tester, '6'), isTrue);
  });

  testWidgets('AC4 "Import from phone" fills the Add person form; saving '
      'stores the link and birthday', (tester) async {
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-add-person');
    await tapKey(tester, 'btn-import-from-phone');
    await tapKey(tester, 'import-contact-5');

    expect(
      tester.widget<EditableText>(field('field-first-name')).controller.text,
      'Maria',
    );
    expect(
      tester.widget<EditableText>(field('field-contact-0')).controller.text,
      '6912345678',
    );
    expect(
      find.text('The birthday from the phone will be added too'),
      findsOneWidget,
    );
    await tapKey(tester, 'btn-save-person');

    final m = people.byName('Maria')!;
    expect(m.phoneContactId, '5');
    expect(methods.of(m.id), hasLength(3));
    expect(dates.of(m.id).single.kind, DateKind.birthday);
  });

  testWidgets('AC5 BR-CONTACT-03 Update from phone adds new details and '
      'never removes or changes edited ones', (tester) async {
    final m = people.seed('Maria', phoneContactId: '5');
    methods
      ..seed(
        m.id,
        ContactKind.phone,
        '+30 691 234 5678',
        label: 'work',
        primary: true,
      )
      ..seed(m.id, ContactKind.instagram, 'maria.p');
    phone.contacts['5'] = const PhoneContact(
      id: '5',
      displayName: 'Maria Papadopoulou',
      firstName: 'Maria',
      numbers: [
        PhoneNumber('6912345678', label: PhoneLabel.mobile),
        PhoneNumber('210 555 0000', label: PhoneLabel.home),
      ],
      emails: [PhoneEmail('maria@example.com')],
      birthday: (month: 3, day: 14, year: 1990),
    );
    await pump(tester);
    await tapKey(tester, 'person-${m.id}');
    await tapKey(tester, 'btn-person-menu');
    await tapKey(tester, 'menu-update-from-phone');

    expect(find.text('3 new details added'), findsOneWidget);
    expect(methods.of(m.id).map((x) => (x.value, x.label, x.isPrimary)), [
      ('+30 691 234 5678', 'work', true),
      ('210 555 0000', 'home', false),
      ('maria@example.com', null, true),
      ('maria.p', null, false),
    ]);
    expect(dates.of(m.id), hasLength(1));

    await tapKey(tester, 'btn-person-menu');
    await tapKey(tester, 'menu-update-from-phone');
    expect(find.text('Already up to date'), findsOneWidget);
  });

  testWidgets('AC6 deleted contact or revoked access: the person and their '
      'details stay', (tester) async {
    final m = people.seed('Maria', phoneContactId: '5');
    methods.seed(m.id, ContactKind.phone, '691', primary: true);
    phone.contacts.remove('5');
    await pump(tester);
    await tapKey(tester, 'person-${m.id}');
    await tapKey(tester, 'btn-person-menu');
    await tapKey(tester, 'menu-update-from-phone');
    expect(find.text('This contact is no longer on the phone'), findsOneWidget);

    phone.current = ContactsAccess.blocked;
    await tapKey(tester, 'btn-person-menu');
    await tapKey(tester, 'menu-update-from-phone');
    expect(find.text('Allow contacts access to update'), findsOneWidget);
    await tester.tap(find.byKey(const Key('btn-open-settings')));
    await tester.pumpAndSettle();
    expect(phone.settingsOpened, 1);

    expect(people.byName('Maria'), isNotNull);
    expect(methods.of(m.id).single.value, '691');
    expect(find.text('691'), findsOneWidget);
  });

  testWidgets('people without a phone link have no Update from phone', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tapKey(tester, 'btn-person-menu');
    expect(find.byKey(const Key('menu-update-from-phone')), findsNothing);
  });

  testWidgets('AC8 1,200 contacts: lazy list and search by name or number', (
    tester,
  ) async {
    usePhoneViewport(tester);
    for (var i = 0; i < 1200; i++) {
      final id = 'bulk$i';
      phone.contacts[id] = PhoneContact(
        id: id,
        displayName: 'Bulk Person ${i.toString().padLeft(4, '0')}',
        numbers: [PhoneNumber('69${10000000 + i}')],
      );
    }
    await pump(tester);
    await openImport(tester);

    final built = tester.widgetList(find.byType(CheckboxListTile)).length;
    expect(built, lessThan(40), reason: 'rows are built lazily');

    await tester.enterText(field('field-import-search'), 'person 1199');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('import-contact-bulk1199')), findsOneWidget);

    await tester.enterText(field('field-import-search'), '6910000042');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('import-contact-bulk42')), findsOneWidget);

    await tester.enterText(field('field-import-search'), 'nobody');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('empty-import-search')), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC8 import screen and explainer meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      people.seed('Maria', phoneContactId: '5');
      phone.current = ContactsAccess.notAsked;
      await pump(tester);
      await openImport(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-allow-contacts');
      await tapKey(tester, 'import-contact-6');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC8 200% text: import screen does not overflow', (tester) async {
    usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester);
    await openImport(tester);
    await tapKey(tester, 'import-contact-5');
    expect(tester.takeException(), isNull);
    expect(find.byType(AppButton), findsWidgets);
  });
}
