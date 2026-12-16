import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/domain/crash_rules.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_app_lock.dart';
import '../../../helpers/fake_backup_files.dart';
import '../../../helpers/fake_backup_service.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-013 acceptance tests on the whole app (engine: backup_engine_test).
void main() {
  late FakeBackupService service;
  late FakeBackupFiles files;
  late FakeLockRepository lock;
  late FakeAuthenticator auth;
  CrashLog? crashLog;

  setUp(() {
    crashLog = null;
    service = FakeBackupService();
    files = FakeBackupFiles();
    lock = FakeLockRepository();
    auth = FakeAuthenticator();
  });
  tearDown(() => files.dispose());

  Finder key(String k) => find.byKey(Key(k));

  Future<void> tapKey(WidgetTester tester, String k) async {
    await tester.ensureVisible(key(k));
    await tester.tap(key(k));
    await settleAsync(tester);
  }

  Future<void> type(WidgetTester tester, String field, String text) async {
    await tester.enterText(
      find.descendant(of: key(field), matching: find.byType(EditableText)),
      text,
    );
    await tester.pump();
  }

  Future<void> enterPin(WidgetTester tester, String pin) async {
    for (final d in pin.split('')) {
      await tester.tap(key('pin-$d'));
      await tester.pump();
    }
    await tapKey(tester, 'pin-ok');
  }

  Future<void> openBackupScreen(WidgetTester tester) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      backup: service,
      backupFiles: files,
      lock: lock,
      authenticator: auth,
      crashLog: crashLog,
      initialLocation: RoutePaths.settings,
    );
    if (lock.stored.enabled) await enterPin(tester, '2580');
    await tapKey(tester, 'settings-backup');
  }

  File pickable() =>
      File('${files.dir.path}/from-drive.circlesbackup')
        ..writeAsStringSync('backup');

  testWidgets('Settings row and screen; a11y', (tester) async {
    await openBackupScreen(tester);
    expect(key('screen-backup'), findsOneWidget);
    expect(find.textContaining('No backup yet'), findsOneWidget);
    await expectMeetsA11yGuidelines(tester);
  });

  group('AC1 back up now', () {
    testWidgets('password rules, then save to device', (tester) async {
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-now');
      expect(key('screen-backup-password'), findsOneWidget);
      expect(
        find.text(
          "This password can't be recovered. Without it the backup can't "
          'be opened.',
        ),
        findsOneWidget,
      );
      await expectMeetsA11yGuidelines(tester);

      await type(tester, 'field-backup-password', 'short');
      await type(tester, 'field-backup-password-repeat', 'short');
      await tapKey(tester, 'btn-create-backup');
      expect(find.text('Use at least 8 characters'), findsOneWidget);

      await type(tester, 'field-backup-password', 'long enough');
      await type(tester, 'field-backup-password-repeat', 'long enough!');
      await tapKey(tester, 'btn-create-backup');
      expect(find.text("The passwords don't match"), findsOneWidget);
      expect(service.calls, isNot(contains('create')));

      await type(tester, 'field-backup-password-repeat', 'long enough');
      await tapKey(tester, 'btn-create-backup');
      expect(service.createdWith, 'long enough');
      expect(key('sheet-backup-ready'), findsOneWidget);

      await tapKey(tester, 'btn-backup-save');
      expect(files.saved, hasLength(1));
      expect(service.calls, contains('record'));
      expect(key('screen-backup'), findsOneWidget);
      expect(find.text('Backup saved'), findsOneWidget);
      expect(find.textContaining('Last backup: Nov 25, 2026'), findsOneWidget);
    });

    testWidgets('a cancelled save offers the choice again; share works', (
      tester,
    ) async {
      files.saveSucceeds = false;
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-now');
      await type(tester, 'field-backup-password', 'long enough');
      await type(tester, 'field-backup-password-repeat', 'long enough');
      await tapKey(tester, 'btn-create-backup');
      await tapKey(tester, 'btn-backup-save');
      expect(key('sheet-backup-ready'), findsOneWidget);
      expect(service.calls, isNot(contains('record')));

      await tapKey(tester, 'btn-backup-share');
      expect(files.shared, hasLength(1));
      expect(service.calls, contains('record'));
    });

    testWidgets('the password toggle shows the text', (tester) async {
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-now');
      EditableText field() => tester.widget<EditableText>(
        find.descendant(
          of: key('field-backup-password'),
          matching: find.byType(EditableText),
        ),
      );
      expect(field().obscureText, isTrue);
      await tapKey(tester, 'field-backup-password-toggle');
      expect(field().obscureText, isFalse);
    });

    testWidgets('AC12: with the lock on it asks first', (tester) async {
      lock = FakeLockRepository.locked();
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-now');
      expect(key('screen-confirm-identity'), findsOneWidget);
      await tapKey(tester, 'btn-close');
      expect(key('screen-backup-password'), findsNothing);
    });
  });

  group('restore', () {
    Future<void> openRestore(WidgetTester tester) async {
      files.nextPick = pickable();
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-restore');
      expect(key('dialog-backup-password'), findsOneWidget);
    }

    testWidgets('AC3: wrong password says so; the right one shows the '
        'backup', (tester) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'nope nope');
      await tapKey(tester, 'btn-restore-open');
      expect(
        find.text('Wrong password or not a Kinlines backup'),
        findsOneWidget,
      );

      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      expect(key('screen-restore'), findsOneWidget);
      expect(find.textContaining('Backup from Nov 20, 2026'), findsOneWidget);
      expect(
        find.text('312 people · 1204 interactions · 87 reconnects'),
        findsOneWidget,
      );
      await expectMeetsA11yGuidelines(tester);
    });

    testWidgets('AC9: a backup from a newer app says update first', (
      tester,
    ) async {
      service.openProblem = BackupProblem.tooNew;
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      expect(find.textContaining('Update the app'), findsOneWidget);
    });

    testWidgets('AC5: Merge restores and says what changed', (tester) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-merge');
      expect(key('dialog-restore-settings'), findsOneWidget);
      await tapKey(tester, 'btn-restore-go');
      expect(service.calls, containsAllInOrder(['merge', 'discard']));
      expect(key('screen-backup'), findsOneWidget);
      expect(find.text('Restored: 120 added, 4 updated'), findsOneWidget);
    });

    testWidgets('change 1: the settings question — data and settings, or '
        'dismissed (nothing restored)', (tester) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-merge');
      expect(find.text('What else to restore?'), findsOneWidget);
      // An older backup has no usage numbers to offer (F-017 AC17).
      expect(key('check-restore-usage'), findsNothing);
      await expectMeetsA11yGuidelines(tester);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();
      expect(service.calls, isNot(contains(startsWith('merge'))));
      expect(key('screen-restore'), findsOneWidget);

      await tapKey(tester, 'btn-restore-merge');
      await tapKey(tester, 'check-restore-settings');
      await tapKey(tester, 'btn-restore-go');
      expect(service.calls, contains('merge+settings'));
    });

    testWidgets('F-017 change 6: Usage numbers, when the backup has them', (
      tester,
    ) async {
      service = FakeBackupService(
        info: BackupInfo(
          formatVersion: 1,
          schemaVersion: 17,
          createdAt: DateTime.utc(2026, 12, 7, 9),
          installId: 'other-phone',
          counts: const {'people': 312},
          hasUsage: true,
        ),
      );
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-merge');
      expect(find.text('Usage numbers'), findsOneWidget);
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'check-restore-usage');
      await tapKey(tester, 'btn-restore-go');
      expect(service.calls, contains('merge+usage'));
    });

    testWidgets('change 2: Cancel restores nothing', (tester) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-merge');
      await tapKey(tester, 'btn-restore-extras-cancel');
      expect(service.calls, isNot(contains(startsWith('merge'))));
      expect(key('screen-restore'), findsOneWidget);
    });

    testWidgets('ISSUE-018: the message shows once, after the screen closes', (
      tester,
    ) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-merge');
      await tester.tap(key('btn-restore-go'));
      final done = find.text('Restored: 120 added, 4 updated');
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 25));
        expect(done.evaluate().length, lessThanOrEqualTo(1));
        if (done.evaluate().isNotEmpty) {
          expect(key('screen-restore'), findsNothing);
        }
      }
      await tester.pumpAndSettle();
      expect(done, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AC8: a failed restore says nothing changed', (tester) async {
      service.restoreFails = true;
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-merge');
      await tapKey(tester, 'btn-restore-go');
      expect(
        find.text("The backup couldn't be restored. Nothing was changed."),
        findsOneWidget,
      );
      expect(key('screen-restore'), findsOneWidget);
    });

    testWidgets('AC7: Replace needs the typed word; Cancel changes nothing', (
      tester,
    ) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-replace');

      expect(key('screen-confirm-replace'), findsOneWidget);
      expect(
        find.textContaining('(5 people, 20 interactions)'),
        findsOneWidget,
      );
      expect(key('btn-backup-first'), findsOneWidget);
      await expectMeetsA11yGuidelines(tester);

      AppButtonTester action() => AppButtonTester(tester, 'btn-confirm-action');
      expect(action().enabled, isFalse);
      await type(tester, 'field-confirm-word', 'replac');
      expect(action().enabled, isFalse);
      await tapKey(tester, 'btn-confirm-cancel');
      expect(service.calls, isNot(contains('replace')));
      expect(key('screen-restore'), findsOneWidget);

      await tapKey(tester, 'btn-restore-replace');
      await type(tester, 'field-confirm-word', 'replace');
      expect(action().enabled, isTrue);
      await tapKey(tester, 'btn-confirm-action');
      expect(key('dialog-restore-settings'), findsOneWidget);
      await tapKey(tester, 'check-restore-settings');
      await tapKey(tester, 'btn-restore-go');
      expect(service.calls, contains('replace+settings'));
      expect(find.text('Restored: 312 added, 0 updated'), findsOneWidget);
    });

    testWidgets('AC12: Replace asks for the lock too', (tester) async {
      lock = FakeLockRepository.locked();
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-replace');
      await type(tester, 'field-confirm-word', 'REPLACE');
      await tapKey(tester, 'btn-confirm-action');
      expect(key('screen-confirm-identity'), findsOneWidget);
      await enterPin(tester, '2580');
      await tapKey(tester, 'btn-restore-go');
      expect(service.calls, contains('replace'));
    });

    testWidgets('Back up my current data first opens Back up now', (
      tester,
    ) async {
      await openRestore(tester);
      await type(tester, 'field-restore-password', 'correct horse');
      await tapKey(tester, 'btn-restore-open');
      await tapKey(tester, 'btn-restore-replace');
      await tapKey(tester, 'btn-backup-first');
      expect(key('screen-backup-password'), findsOneWidget);
    });
  });

  group('AC11 delete all data', () {
    testWidgets('typed word, then everything is reset', (tester) async {
      // F-025 AC6: the crash log goes too.
      final dir = Directory.systemTemp.createTempSync('crash_log');
      addTearDown(() => dir.deleteSync(recursive: true));
      final crashes = CrashLog(File('${dir.path}/${CrashLog.fileName}'))
        ..write(
          recordCrash(
            const [],
            type: 'StateError',
            frames: const [],
            day: '2026-12-16',
          ),
        );
      crashLog = crashes;
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-delete-all');
      expect(key('screen-confirm-delete-all'), findsOneWidget);
      await type(tester, 'field-confirm-word', 'delete');
      await tapKey(tester, 'btn-confirm-action');
      expect(service.calls, contains('deleteAll'));
      expect(key('screen-reach-out'), findsOneWidget);
      expect(crashes.read(), isEmpty);
    });

    testWidgets('with the lock on: confirm, then the lock is gone too', (
      tester,
    ) async {
      lock = FakeLockRepository.locked();
      await openBackupScreen(tester);
      await tapKey(tester, 'backup-delete-all');
      await type(tester, 'field-confirm-word', 'DELETE');
      await tapKey(tester, 'btn-confirm-action');
      expect(key('screen-confirm-identity'), findsOneWidget);
      await enterPin(tester, '2580');
      expect(service.calls, contains('deleteAll'));
      expect(lock.pin, isNull);
    });

    testWidgets('BR-LOCK-05: from the lock screen when no reset is possible', (
      tester,
    ) async {
      lock = FakeLockRepository.locked();
      auth.screenLock = false;
      usePhoneViewport(tester);
      await pumpCirclesApp(
        tester,
        backup: service,
        backupFiles: files,
        lock: lock,
        authenticator: auth,
      );
      await tapKey(tester, 'btn-forgot-pin');
      await tapKey(tester, 'btn-lock-delete-all');
      expect(key('screen-confirm-delete-all'), findsOneWidget);
      expect(key('btn-backup-first'), findsNothing);
      await type(tester, 'field-confirm-word', 'delete');
      await tapKey(tester, 'btn-confirm-action');
      expect(service.calls, contains('deleteAll'));
      expect(key('screen-lock'), findsNothing);
      expect(lock.pin, isNull);
      expect(key('screen-reach-out'), findsOneWidget);
    });
  });
}

/// Reads an AppButton's enabled state through its Material button.
class AppButtonTester {
  new(this.tester, this.id);

  final WidgetTester tester;
  final String id;

  bool get enabled => tester
      .widget<ButtonStyleButton>(
        find.descendant(
          of: find.byKey(Key(id)),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      )
      .enabled;
}
