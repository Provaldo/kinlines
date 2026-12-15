import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/a11y.dart';
import '../../helpers/fake_contact_methods_repository.dart';
import '../../helpers/fake_contacts_source.dart';
import '../../helpers/fake_people_repository.dart';
import '../../helpers/fake_settings_repository.dart';
import '../../helpers/pump_circles_app.dart';
import '../../helpers/settle.dart';

/// F-010 AC9 (ADR-0018, BR-CONTACT-04): Settings → Country for phone numbers.
void main() {
  late FakePeopleRepository people;
  late FakeContactMethodsRepository methods;
  late FakeSettingsRepository settings;
  late FakeContactsSource phone;

  // The emulator case: a Greek number saved twice, with and without +30.
  const maria = PhoneContact(
    id: '5',
    displayName: 'Maria',
    firstName: 'Maria',
    numbers: [
      PhoneNumber('6912345678', label: PhoneLabel.mobile),
      PhoneNumber('+306912345678', label: PhoneLabel.mobile),
    ],
    apps: {PhoneApp.whatsapp: '+306912345678'},
  );

  setUp(() {
    people = FakePeopleRepository();
    methods = FakeContactMethodsRepository();
    settings = FakeSettingsRepository();
    phone = FakeContactsSource(contacts: [maria]);
  });

  Future<void> pump(WidgetTester tester, {String? device = 'US'}) =>
      pumpCirclesApp(
        tester,
        people: people,
        contactMethods: methods,
        settings: settings,
        contactsSource: phone,
        deviceRegion: device,
        initialLocation: RoutePaths.settings,
      );

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(key)).first);
    await settleAsync(tester);
  }

  Future<void> importMaria(WidgetTester tester) async {
    await tapKey(tester, 'tab-people');
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-import-contacts');
    await tapKey(tester, 'import-contact-5');
    await tapKey(tester, 'btn-import');
  }

  List<String> phonesOf(String first) => [
    for (final m in methods.of(people.byName(first)!.id))
      if (m.kind == ContactKind.phone) m.value,
  ];

  testWidgets('AC9 Settings shows Automatic with the detected country', (
    tester,
  ) async {
    await pump(tester);
    await tapKey(tester, 'settings-phone-region-info');
    expect(find.text('Now: Automatic (United States)'), findsOneWidget);
    await tapKey(tester, 'settings-phone-region-info-close');
    await tapKey(tester, 'settings-phone-region');
    expect(find.byKey(const Key('screen-phone-region')), findsOneWidget);
    expect(find.text('Automatic (United States)'), findsOneWidget);
  });

  testWidgets('AC9 with the US region, 69… and +30 69… stay two numbers', (
    tester,
  ) async {
    await pump(tester);
    await importMaria(tester);
    expect(phonesOf('Maria'), ['6912345678', '+306912345678']);
  });

  testWidgets('AC9 picking Greece makes them one number; WhatsApp follows '
      'it', (tester) async {
    await pump(tester);
    await tapKey(tester, 'settings-phone-region');
    // The list is lazy: scroll to Greece first.
    await tester.scrollUntilVisible(
      find.byKey(const Key('region-GR')),
      300,
      // The page's list, not the tabs' pager (F-024).
      scrollable: find
          .descendant(
            of: find.byKey(const Key('screen-phone-region')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tapKey(tester, 'region-GR');
    expect(settings.phoneRegion, 'GR');
    await pageBack(tester);
    await tester.pumpAndSettle();
    await tapKey(tester, 'settings-phone-region-info');
    expect(find.text('Now: Greece'), findsOneWidget);
    await tapKey(tester, 'settings-phone-region-info-close');

    await importMaria(tester);
    final saved = methods.of(people.byName('Maria')!.id);
    expect(saved.map((m) => (m.kind, m.value)), [
      (ContactKind.phone, '6912345678'),
      (ContactKind.whatsapp, ''),
    ]);
  });

  testWidgets('AC9 Automatic again clears the picked country', (tester) async {
    settings.phoneRegion = 'GR';
    await pump(tester);
    await tapKey(tester, 'settings-phone-region');
    await tapKey(tester, 'region-auto');
    expect(settings.phoneRegion, isNull);
  });

  testWidgets('no country detected: "Automatic"', (tester) async {
    await pump(tester, device: null);
    await tapKey(tester, 'settings-phone-region-info');
    expect(find.text('Now: Automatic'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC8 country screen meets a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await pump(tester);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'settings-phone-region');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC8 200% text: Settings and the country screen fit', (
    tester,
  ) async {
    usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester);
    await tapKey(tester, 'settings-phone-region');
    expect(tester.takeException(), isNull);
  });
}
