import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';
import 'package:kinlines/features/facts/domain/fact.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_app_lock.dart';
import '../../../helpers/fake_backup_files.dart';
import '../../../helpers/fake_settings_repository.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

final _t0 = DateTime.utc(2026);

Person _person(String id, String circleId) =>
    Person(id: id, circleId: circleId, firstName: id, createdAt: _t0);

ImportantDate _date(String id, String personId, DateKind kind) => ImportantDate(
  id: id,
  personId: personId,
  kind: kind,
  date: StoredDate.parse('1990-03-14'),
);

final _data = ExportData(
  circles: [
    const Circle(
      id: 'friends',
      name: 'Friends',
      color: CircleColor.sky,
      sortOrder: 0,
    ),
    const Circle(
      id: 'family',
      name: 'Family',
      color: CircleColor.rose,
      sortOrder: 1,
    ),
    Circle(
      id: 'old',
      name: 'Old',
      color: CircleColor.mint,
      sortOrder: 2,
      offAt: _t0,
    ),
  ],
  people: [
    _person('Ann', 'friends'),
    _person('Bob', 'family'),
    _person('Cid', 'old'),
  ],
  dates: [
    _date('d1', 'Ann', DateKind.birthday),
    _date('d2', 'Bob', DateKind.birthday),
    _date('d3', 'Cid', DateKind.birthday),
    _date('d4', 'Ann', DateKind.nameDay),
  ],
  facts: [
    Fact(
      id: 'f1',
      personId: 'Ann',
      type: FactType.health,
      body: 'Allergic',
      sensitive: true,
      createdAt: _t0,
    ),
  ],
);

/// F-023 acceptance tests on the whole app (files: export_service_test).
void main() {
  late FakeBackupFiles files;
  late FakeLockRepository lock;

  setUp(() {
    files = FakeBackupFiles();
    lock = FakeLockRepository();
  });
  tearDown(() => files.dispose());

  Finder key(String k) => find.byKey(Key(k));

  Future<void> tapKey(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.tap(key(k));
    await settleAsync(tester);
  }

  Future<void> openBackup(WidgetTester tester, {String language = 'en'}) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      settings: FakeSettingsRepository()..language = language,
      backupFiles: files,
      lock: lock,
      authenticator: FakeAuthenticator(),
      exportData: _data,
      now: DateTime(2026, 12, 13, 10),
      initialLocation: RoutePaths.settings,
    );
    if (lock.stored.enabled) {
      for (final d in '2580'.split('')) {
        await tester.tap(key('pin-$d'));
        await tester.pump();
      }
      await tapKey(tester, 'pin-ok');
    }
    await tapKey(tester, 'settings-backup');
  }

  Future<void> openExport(WidgetTester tester, {String language = 'en'}) async {
    await openBackup(tester, language: language);
    await tapKey(tester, 'settings-export');
  }

  bool exportEnabled(WidgetTester tester) =>
      tester
          .widget<ButtonStyleButton>(
            find.descendant(
              of: key('btn-export'),
              matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
            ),
          )
          .onPressed !=
      null;

  bool workDirEmpty() {
    final work = Directory('${files.dir.path}/work');
    return !work.existsSync() || work.listSync().isEmpty;
  }

  testWidgets('AC1 + AC2: opens without a lock; six kinds, none ticked, '
      'with counts; Export disabled', (tester) async {
    await openExport(tester);
    expect(key('screen-export'), findsOneWidget);
    for (final id in [
      'birthdays',
      'name-days',
      'dates',
      'contacts',
      'notes',
      'interactions',
    ]) {
      final box = tester.widget<CheckboxListTile>(
        find.descendant(
          of: key('export-kind-$id'),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(box.value, isFalse, reason: id);
    }
    // All circles: Cid's circle is off, so 2 of 3 birthdays.
    expect(find.text('2 birthdays'), findsOneWidget);
    expect(find.text('1 name day'), findsOneWidget);
    expect(find.text('No dates'), findsOneWidget);
    expect(find.text('2 people'), findsOneWidget);
    expect(find.text('No notes or facts'), findsOneWidget);
    expect(
      find.text(
        'These files are not encrypted. Anyone with the file can read it.',
      ),
      findsOneWidget,
    );
    expect(exportEnabled(tester), isFalse);

    // A kind with nothing in it doesn't enable Export.
    await tapKey(tester, 'export-kind-dates');
    expect(exportEnabled(tester), isFalse);
    await tapKey(tester, 'export-kind-birthdays');
    expect(exportEnabled(tester), isTrue);
  });

  testWidgets('AC1: with the lock on it asks first', (tester) async {
    lock = FakeLockRepository.locked();
    await openBackup(tester);
    await tapKey(tester, 'settings-export');
    expect(key('screen-confirm-identity'), findsOneWidget);
    await tapKey(tester, 'btn-close');
    expect(key('screen-export'), findsNothing);
  });

  testWidgets('AC3 + AC12: circles change the counts; an off circle only '
      'when chosen', (tester) async {
    await openExport(tester);
    expect(find.text('Old (off)'), findsOneWidget);

    await tapKey(tester, 'export-circle-family');
    expect(find.text('1 birthday'), findsOneWidget);
    expect(find.text('No name days'), findsOneWidget);

    await tapKey(tester, 'export-circle-old');
    expect(find.text('2 birthdays'), findsOneWidget);

    await tapKey(tester, 'export-circle-all');
    expect(find.text('2 birthdays'), findsOneWidget);
    expect(find.text('1 name day'), findsOneWidget);
  });

  testWidgets('AC6: sensitive facts only when ticked', (tester) async {
    await openExport(tester);
    expect(key('export-notes-sensitive'), findsNothing);
    await tapKey(tester, 'export-kind-notes');
    expect(exportEnabled(tester), isFalse);
    await tapKey(tester, 'export-notes-sensitive');
    expect(find.text('1 note or fact'), findsOneWidget);
    expect(exportEnabled(tester), isTrue);
  });

  group('AC8 save, share, cancel', () {
    Future<void> exportBirthdaysAndContacts(WidgetTester tester) async {
      await openExport(tester);
      await tapKey(tester, 'export-kind-birthdays');
      await tapKey(tester, 'export-kind-contacts');
      await tapKey(tester, 'btn-export');
      expect(key('sheet-export-ready'), findsOneWidget);
    }

    testWidgets('Save to device asks for each file in turn', (tester) async {
      await exportBirthdaysAndContacts(tester);
      await tapKey(tester, 'btn-export-save');
      expect(files.savedNames, [
        'kinlines-dates-2026-12-13.ics',
        'kinlines-contacts-2026-12-13.vcf',
      ]);
      expect(find.text('Export done'), findsOneWidget);
      expect(key('screen-backup'), findsOneWidget);
      expect(workDirEmpty(), isTrue);
    });

    testWidgets('a cancelled save offers the choice again', (tester) async {
      files.saveSucceeds = false;
      await exportBirthdaysAndContacts(tester);
      await tapKey(tester, 'btn-export-save');
      expect(key('sheet-export-ready'), findsOneWidget);
      await tapKey(tester, 'btn-export-cancel');
      expect(key('screen-export'), findsOneWidget);
      expect(workDirEmpty(), isTrue);
    });

    testWidgets('Share sends every file at once, with its type', (
      tester,
    ) async {
      await exportBirthdaysAndContacts(tester);
      await tapKey(tester, 'btn-export-share');
      expect(files.shared, hasLength(2));
      expect(files.sharedTypes, ['text/calendar', 'text/x-vcard']);
      expect(find.text('Export done'), findsOneWidget);
      expect(workDirEmpty(), isTrue);
    });

    testWidgets('Cancel exports nothing', (tester) async {
      await exportBirthdaysAndContacts(tester);
      await tapKey(tester, 'btn-export-cancel');
      expect(files.saved, isEmpty);
      expect(files.shared, isEmpty);
      expect(key('screen-export'), findsOneWidget);
      expect(workDirEmpty(), isTrue);
    });
  });

  group('AC9 accessibility', () {
    for (final language in ['en', 'el']) {
      for (final brightness in Brightness.values) {
        testWidgets('$language, ${brightness.name}', (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          await openExport(tester, language: language);
          await tapKey(tester, 'export-kind-notes');
          await expectMeetsA11yGuidelines(tester);
        });
      }
    }

    testWidgets('200 % text: no overflow', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openExport(tester, language: 'el');
      await tapKey(tester, 'export-kind-notes');
      await tester.scrollUntilVisible(
        key('btn-export'),
        200,
        scrollable: find
            .descendant(
              of: key('screen-export'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('TalkBack reads each checkbox with its count', (tester) async {
      final semantics = tester.ensureSemantics();
      await openExport(tester);
      expect(
        tester.getSemantics(
          find.descendant(
            of: key('export-kind-birthdays'),
            matching: find.byType(CheckboxListTile),
          ),
        ),
        isSemantics(
          label: 'Birthdays\n2 birthdays',
          hasCheckedState: true,
          isChecked: false,
        ),
      );
      semantics.dispose();
    });
  });
}
