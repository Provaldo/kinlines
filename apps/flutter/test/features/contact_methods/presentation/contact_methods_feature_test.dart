import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_contact_methods_repository.dart';
import '../../../helpers/fake_people_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-010 acceptance tests for contact methods (AC1, AC7, AC8). Import from
/// phone contacts is tested in `contacts_import_feature_test.dart`.
void main() {
  late FakePeopleRepository people;
  late FakeContactMethodsRepository methods;

  setUp(() {
    people = FakePeopleRepository();
    methods = FakeContactMethodsRepository();
  });

  Future<void> pump(WidgetTester tester) =>
      pumpCirclesApp(tester, people: people, contactMethods: methods);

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

  Future<void> type(WidgetTester tester, String id, String text) async {
    await tester.ensureVisible(field(id));
    await tester.enterText(field(id), text);
    await tester.pumpAndSettle();
  }

  AppButton saveButton(WidgetTester tester) => tester.widget<AppButton>(
    find.ancestor(
      of: find.byKey(const Key('btn-save-person')),
      matching: find.byType(AppButton),
    ),
  );

  Future<void> openEdit(WidgetTester tester, String personId) async {
    await tapKey(tester, 'person-$personId');
    await tapKey(tester, 'btn-add-contact');
  }

  testWidgets('AC1 a new person is saved with a number, an email and '
      'WhatsApp on the mobile number', (tester) async {
    await pump(tester);
    await tapKey(tester, 'btn-add-person');
    await tapKey(tester, 'menu-add-person');
    await type(tester, 'field-first-name', 'Ann');
    await tapKey(tester, 'btn-add-phone');
    await type(tester, 'field-contact-0', '69 1234 5678');
    await tapKey(tester, 'btn-add-email');
    await type(tester, 'field-contact-1', 'ann@example.com');
    await tapKey(tester, 'btn-add-app');
    await tapKey(tester, 'app-option-whatsapp');
    await tapKey(tester, 'btn-save-person');

    final ann = people.byName('Ann')!;
    final saved = methods.of(ann.id);
    expect(saved.map((m) => (m.kind, m.value, m.label, m.isPrimary)), [
      (ContactKind.phone, '69 1234 5678', 'mobile', true),
      (ContactKind.email, 'ann@example.com', 'home', true),
      (ContactKind.whatsapp, '', null, false),
    ]);
    // AC7: shown as entered; the app shows the number it uses.
    expect(find.text('69 1234 5678'), findsOneWidget);
    expect(find.text('Mobile · Primary'), findsOneWidget);
    expect(find.text('Uses 69 1234 5678'), findsOneWidget);
  });

  testWidgets('AC1 edit: relabel, add a second number as primary, remove '
      'the email', (tester) async {
    final ann = people.seed('Ann');
    methods
      ..seed(ann.id, ContactKind.phone, '691', label: 'mobile', primary: true)
      ..seed(ann.id, ContactKind.email, 'ann@example.com', primary: true);
    await pump(tester);
    await openEdit(tester, ann.id);

    await tapKey(tester, 'contact-label-0');
    await tapKey(tester, 'label-option-work');
    await tapKey(tester, 'btn-add-phone');
    await type(tester, 'field-contact-1', '699 000');
    await tapKey(tester, 'contact-primary-1');
    await tapKey(tester, 'btn-remove-contact-2');
    await tapKey(tester, 'btn-save-person');

    expect(methods.of(ann.id).map((m) => (m.value, m.label, m.isPrimary)), [
      ('699 000', 'mobile', true),
      ('691', 'work', false),
    ]);
  });

  testWidgets('AC1 invalid values block Save and say why; empty rows are '
      'ignored', (tester) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openEdit(tester, ann.id);

    await tapKey(tester, 'btn-add-email');
    await type(tester, 'field-contact-0', 'ann@example');
    expect(saveButton(tester).onPressed, isNull);
    expect(
      find.text('Enter an email address like name@example.com'),
      findsOneWidget,
    );

    await type(tester, 'field-contact-0', '');
    await tapKey(tester, 'btn-add-app');
    await tapKey(tester, 'app-option-other');
    await type(tester, 'field-contact-1', 'ann.example.com');
    expect(saveButton(tester).onPressed, isNull);
    expect(find.text('Say what it is'), findsOneWidget);
    await type(tester, 'field-contact-label-1', 'Blog');
    await tapKey(tester, 'btn-save-person');

    expect(methods.of(ann.id).map((m) => (m.kind, m.value, m.label)), [
      (ContactKind.other, 'ann.example.com', 'Blog'),
    ]);
    expect(find.text('Blog'), findsOneWidget);
  });

  testWidgets('leaving with only contact changes asks to discard', (
    tester,
  ) async {
    final ann = people.seed('Ann');
    await pump(tester);
    await openEdit(tester, ann.id);
    await tapKey(tester, 'btn-add-phone');
    await type(tester, 'field-contact-0', '691');
    await pageBack(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('btn-discard')), findsOneWidget);
  });

  testWidgets('long-press copies a number', (tester) async {
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    final ann = people.seed('Ann');
    final phone = methods.seed(ann.id, ContactKind.phone, '+30 691 234');
    await pump(tester);
    await tapKey(tester, 'person-${ann.id}');
    await tester.ensureVisible(find.byKey(Key('contact-${phone.id}')));
    await tester.longPress(find.byKey(Key('contact-${phone.id}')));
    await tester.pumpAndSettle();
    expect(copied, ['+30 691 234']);
    expect(find.text('Copied'), findsOneWidget);
  });

  for (final dark in [false, true]) {
    testWidgets('AC8 person page and form meet a11y guidelines '
        '(${dark ? 'dark' : 'light'})', (tester) async {
      usePhoneViewport(tester);
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final ann = people.seed('Ελένη');
      methods
        ..seed(ann.id, ContactKind.phone, '691', label: 'mobile', primary: true)
        ..seed(ann.id, ContactKind.phone, '210', label: 'home')
        ..seed(ann.id, ContactKind.telegram, 'eleni_k');
      await pump(tester);
      await tapKey(tester, 'person-${ann.id}');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-add-contact');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC8 200% text: the form with contact rows does not overflow', (
    tester,
  ) async {
    usePhoneViewport(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final ann = people.seed('Αλεξάνδρα');
    methods
      ..seed(ann.id, ContactKind.phone, '691', label: 'mobile', primary: true)
      ..seed(ann.id, ContactKind.phone, '210', label: 'home')
      ..seed(ann.id, ContactKind.whatsapp, '');
    await pump(tester);
    await openEdit(tester, ann.id);
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'btn-add-app');
    expect(tester.takeException(), isNull);
  });
}
