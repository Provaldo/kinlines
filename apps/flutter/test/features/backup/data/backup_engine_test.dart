import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/backup/data/backup_engine.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';
import 'package:kinlines/features/usage/data/drift_usage_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';

import '../../../drift/app_database/generated/schema_v10.dart' as v10;

/// F-013 backup engine on real SQLCipher files (ADR-0021).
void main() {
  late Directory dir;
  late AppDatabase phoneA; // makes backups
  late AppDatabase phoneB; // restores them
  const pw = "correct horse 'battery'";
  final t0 = DateTime.utc(2026, 11, 20, 10);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('circles_backup_test');
    phoneA = AppDatabase(NativeDatabase.memory());
    phoneB = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() async {
    await phoneA.close();
    await phoneB.close();
    dir.deleteSync(recursive: true);
  });

  File file(String name) => File('${dir.path}/$name');

  Future<String> circleId(AppDatabase db, String key) async =>
      (await (db.select(
        db.circles,
      )..where((c) => c.defaultKey.equals(key))).getSingle()).id;

  Future<void> addPerson(
    AppDatabase db,
    String id,
    String name, {
    String circle = 'friends',
    DateTime? updated,
    DateTime? deleted,
    String? phoneContactId,
    String? notes,
  }) async {
    await db
        .into(db.people)
        .insert(
          PeopleCompanion.insert(
            id: id,
            createdAt: t0,
            updatedAt: updated ?? t0,
            deletedAt: Value(deleted),
            circleId: await circleId(db, circle),
            firstName: name,
            phoneContactId: Value(phoneContactId),
            notes: Value(notes),
          ),
        );
  }

  Future<PersonRow?> person(AppDatabase db, String id) =>
      (db.select(db.people)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<void> setting(AppDatabase db, String key, String value) => db
      .into(db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );

  Future<Map<String, String>> settings(AppDatabase db) async => {
    for (final r in await db.select(db.appSettings).get()) r.key: r.value,
  };

  Future<File> backupOfA({String install = 'install-A'}) async {
    final f = file('a.circlesbackup');
    await BackupEngine(phoneA).export(f, pw, installId: install, now: t0);
    return f;
  }

  group('export / inspect', () {
    test('AC1/AC2: an encrypted file that only the password opens', () async {
      await addPerson(phoneA, 'p1', 'Μαρία', notes: 'SECRET-NOTE-123');
      final f = await backupOfA();

      final info = await BackupEngine(phoneB).inspect(f, pw);
      expect(info.formatVersion, backupFormatVersion);
      expect(info.schemaVersion, phoneA.schemaVersion);
      expect(info.createdAt, t0);
      expect(info.installId, 'install-A');
      expect(info.count('people'), 1);
      expect(info.count('circles'), 7);

      final bytes = f.readAsBytesSync();
      expect(String.fromCharCodes(bytes.take(16)), isNot(startsWith('SQLite')));
      expect(String.fromCharCodes(bytes).contains('SECRET-NOTE-123'), isFalse);
    });

    test('AC3: wrong password or another file is unreadable', () async {
      final f = await backupOfA();
      await expectLater(
        BackupEngine(phoneB).inspect(f, 'wrong password'),
        throwsA(
          isA<BackupException>().having(
            (e) => e.problem,
            'problem',
            BackupProblem.unreadable,
          ),
        ),
      );
      final other = file('notes.txt')..writeAsStringSync('hello, not a db');
      await expectLater(
        BackupEngine(phoneB).inspect(other, pw),
        throwsA(isA<BackupException>()),
      );
      // The connection is still fine afterwards.
      expect(await phoneB.select(phoneB.circles).get(), hasLength(7));
    });

    test('BR-BACKUP-05: device-only settings stay on the phone', () async {
      await setting(phoneA, 'reminder_time', '08:30');
      await setting(phoneA, 'app_lock_enabled', 'true');
      await setting(phoneA, 'install_id', 'install-A');
      final f = await backupOfA();
      await setting(phoneB, 'app_lock_enabled', 'false');
      await BackupEngine(phoneB)
          .replace(f, pw, installId: 'install-B', withSettings: true);
      final s = await settings(phoneB);
      expect(s['reminder_time'], '08:30');
      expect(s['app_lock_enabled'], 'false');
      expect(s.containsKey('install_id'), isFalse);
    });

    group('F-017 change 6 / BR-USAGE-05: usage numbers', () {
      Future<File> usageBackupOfA() async {
        final usageA = DriftUsageRepository(phoneA);
        await usageA.increment(UsageKey.tabPeople, DateTime.utc(2026, 12, 7));
        await usageA.increment(UsageKey.tabPeople, DateTime.utc(2026, 12, 7));
        await setting(phoneA, 'usage_report_id', 'report-A');
        await setting(phoneA, 'reminder_time', '08:30');
        final f = await backupOfA();
        await DriftUsageRepository(phoneB)
            .increment(UsageKey.interactionLogged, DateTime.utc(2026, 12, 8));
        await setting(phoneB, 'usage_report_id', 'report-B');
        return f;
      }

      Future<List<(String, int)>> countsOfB() async => [
        for (final r in await phoneB.select(phoneB.usageCounts).get())
          (r.key, r.count),
      ];

      test('the backup says it has them; unticked, B keeps its own', () async {
        final f = await usageBackupOfA();
        expect((await BackupEngine(phoneB).inspect(f, pw)).hasUsage, isTrue);
        await BackupEngine(phoneB)
            .replace(f, pw, installId: 'install-B', withSettings: true);
        expect(await countsOfB(), [('interaction.log', 1)]);
        final s = await settings(phoneB);
        expect(s['usage_since'], '2026-12-08');
        expect(s['reminder_time'], '08:30'); // Settings don't bring usage.
      });

      for (final replace in [false, true]) {
        test("ticked, ${replace ? 'Replace' : 'Merge'}: the backup's numbers "
            "replace this phone's, never added up", () async {
          final f = await usageBackupOfA();
          final engine = BackupEngine(phoneB);
          if (replace) {
            await engine.replace(
              f,
              pw,
              installId: 'install-B',
              withUsage: true,
            );
          } else {
            await engine.merge(f, pw, installId: 'install-B', withUsage: true);
            // A second merge of the same backup changes nothing.
            await engine.merge(f, pw, installId: 'install-B', withUsage: true);
          }
          expect(await countsOfB(), [('tab.people', 2)]);
          final s = await settings(phoneB);
          expect(s['usage_since'], '2026-12-07');
          expect(s['usage_report_id'], 'report-B'); // per install
          expect(s.containsKey('reminder_time'), isFalse); // not ticked
        });
      }

      test('AC17: an older backup has none; ticking changes nothing', () async {
        await setting(phoneA, 'reminder_time', '08:30');
        final f = await backupOfA();
        // Made before change 6: no usage numbers in it.
        final raw = AppDatabase(
          NativeDatabase(
            f,
            setup: (db) =>
                db.execute("PRAGMA key = '${pw.replaceAll("'", "''")}'"),
          ),
        );
        await raw.customStatement('DELETE FROM usage_counts');
        await raw.customStatement(
          "DELETE FROM app_settings WHERE key LIKE 'usage_%'",
        );
        await raw.close();
        await DriftUsageRepository(phoneB)
            .increment(UsageKey.interactionLogged, DateTime.utc(2026, 12, 8));

        expect((await BackupEngine(phoneB).inspect(f, pw)).hasUsage, isFalse);
        await BackupEngine(phoneB)
            .merge(f, pw, installId: 'install-B', withUsage: true);
        expect(await countsOfB(), [('interaction.log', 1)]);
        expect((await settings(phoneB))['usage_since'], '2026-12-08');
      });
    });

    test('AC9: a backup from a newer app is refused', () async {
      final f = await backupOfA();
      final raw = AppDatabase(
        NativeDatabase(
          f,
          setup: (db) =>
              db.execute("PRAGMA key = '${pw.replaceAll("'", "''")}'"),
        ),
      );
      await raw.customStatement(
        "UPDATE backup_info SET value = '99' WHERE key = 'schema_version'",
      );
      await raw.close();
      await expectLater(
        BackupEngine(phoneB).inspect(f, pw),
        throwsA(
          isA<BackupException>().having(
            (e) => e.problem,
            'problem',
            BackupProblem.tooNew,
          ),
        ),
      );
    });
  });

  group('merge (BR-BACKUP-03)', () {
    test(
      'AC4: into an empty app gives the backup, default circles matched',
      () async {
        await addPerson(phoneA, 'p1', 'Ann', circle: 'family');
        await phoneA
            .into(phoneA.interactions)
            .insert(
              InteractionsCompanion.insert(
                id: 'i1',
                createdAt: t0,
                updatedAt: t0,
                personId: 'p1',
                occurredAt: t0,
                medium: 'call',
              ),
            );
        final f = await backupOfA();
        final r = await BackupEngine(phoneB).merge(f, pw, installId: 'B');

        expect(r.peopleAdded, 1);
        final ann = await person(phoneB, 'p1');
        expect(ann!.circleId, await circleId(phoneB, 'family'));
        expect(await phoneB.select(phoneB.circles).get(), hasLength(7));
        expect(await phoneB.select(phoneB.interactions).get(), hasLength(1));
        // One goal per circle, not two.
        expect(
          await phoneB.select(phoneB.communicationGoals).get(),
          hasLength(
            (await phoneA.select(phoneA.communicationGoals).get()).length,
          ),
        );
      },
    );

    test('AC5: newer wins, only-here stays, deletions apply, twice is a '
        'no-op', () async {
      final later = t0.add(const Duration(days: 1));
      // Backup: p1 edited later, p2 older, p3 deleted later, p4 new.
      await addPerson(phoneA, 'p1', 'Ann (new)', updated: later);
      await addPerson(phoneA, 'p2', 'Bo (old)');
      await addPerson(phoneA, 'p3', 'Cy', updated: later, deleted: later);
      await addPerson(phoneA, 'p4', 'Di');
      final f = await backupOfA();

      await addPerson(phoneB, 'p1', 'Ann (old)');
      await addPerson(phoneB, 'p2', 'Bo (new)', updated: later);
      await addPerson(phoneB, 'p3', 'Cy');
      await addPerson(phoneB, 'p5', 'Eve');

      final r = await BackupEngine(phoneB).merge(f, pw, installId: 'B');
      expect((await person(phoneB, 'p1'))!.firstName, 'Ann (new)');
      expect((await person(phoneB, 'p2'))!.firstName, 'Bo (new)');
      expect((await person(phoneB, 'p3'))!.deletedAt, later);
      expect((await person(phoneB, 'p4'))!.firstName, 'Di');
      expect((await person(phoneB, 'p5'))!.firstName, 'Eve');
      expect(r.peopleAdded, 1);
      expect(r.peopleUpdated, 2);

      final again = await BackupEngine(phoneB)
          .merge(await backupOfA(), pw, installId: 'B');
      expect(again.peopleAdded, 0);
      expect(again.peopleUpdated, 0);
      expect(await phoneB.select(phoneB.people).get(), hasLength(5));
    });

    Future<void> turnOff(
      AppDatabase db,
      String key,
      DateTime? at,
      DateTime t,
    ) => (db.update(db.circles)..where((c) => c.defaultKey.equals(key))).write(
      CirclesCompanion(offAt: Value(at), updatedAt: Value(t)),
    );

    Future<DateTime?> offAt(AppDatabase db, String key) async =>
        (await (db.select(
          db.circles,
        )..where((c) => c.defaultKey.equals(key))).getSingle()).offAt;

    test('a freshly seeded default circle gives way to the backup: circles '
        'turned off stay off', () async {
      await turnOff(phoneA, 'business', t0, t0);
      final f = await backupOfA();
      // phoneB was seeded after t0: its untouched circle looks newer.
      await BackupEngine(phoneB).merge(f, pw, installId: 'B');
      expect(await offAt(phoneB, 'business'), t0);
      expect(await offAt(phoneB, 'friends'), isNull);
    });

    test(
      'a circle changed on this phone after the backup keeps its change',
      () async {
        await turnOff(phoneA, 'business', t0, t0);
        final f = await backupOfA();
        final later = DateTime.now().toUtc().add(const Duration(days: 1));
        await turnOff(phoneB, 'business', null, later);
        await BackupEngine(phoneB).merge(f, pw, installId: 'B');
        expect(await offAt(phoneB, 'business'), isNull);
      },
    );

    test("change 1: Merge with settings brings the backup's settings, keeps "
        "this phone's others and its device settings", () async {
      await setting(phoneA, 'reminder_time', '08:30');
      await setting(phoneA, 'app_lock_enabled', 'true');
      final f = await backupOfA();
      await setting(phoneB, 'reminder_time', '20:00');
      await setting(phoneB, 'language', 'el');
      await setting(phoneB, 'app_lock_enabled', 'false');

      await BackupEngine(phoneB).merge(f, pw, installId: 'B');
      expect((await settings(phoneB))['reminder_time'], '20:00');

      await BackupEngine(phoneB)
          .merge(f, pw, installId: 'B', withSettings: true);
      final s = await settings(phoneB);
      expect(s['reminder_time'], '08:30');
      expect(s['language'], 'el');
      expect(s['app_lock_enabled'], 'false');
    });

    test("change 1: Replace with data only keeps all of this phone's "
        'settings', () async {
      await setting(phoneA, 'reminder_time', '08:30');
      final f = await backupOfA();
      await setting(phoneB, 'reminder_time', '20:00');
      await setting(phoneB, 'language', 'el');
      await BackupEngine(phoneB).replace(f, pw, installId: 'B');
      final s = await settings(phoneB);
      expect(s['reminder_time'], '20:00');
      expect(s['language'], 'el');
    });

    test(
      'ISSUE-017: open then merge, twice, leaves nothing attached',
      () async {
        await addPerson(phoneA, 'p1', 'Ann');
        final f = await backupOfA();
        final engine = BackupEngine(phoneB);
        for (var i = 0; i < 2; i++) {
          await engine.inspect(f, pw);
          await engine.merge(f, pw, installId: 'B');
          expect(await engine.isAttached('restore'), isFalse);
        }
        expect(await person(phoneB, 'p1'), isNotNull);
      },
    );

    test(
      'ISSUE-017: a backup left attached does not block the merge',
      () async {
        await addPerson(phoneA, 'p1', 'Ann');
        final f = await backupOfA();
        await phoneB.customStatement('ATTACH DATABASE ? AS restore KEY ?', [
          f.path,
          pw,
        ]);

        final r = await BackupEngine(phoneB).merge(f, pw, installId: 'B');
        expect(r.peopleAdded, 1);
        expect(await BackupEngine(phoneB).isAttached('restore'), isFalse);
      },
    );

    test(
      "AC6: another install: phone links dropped, this phone's kept",
      () async {
        final later = t0.add(const Duration(days: 1));
        await addPerson(
          phoneA,
          'p1',
          'Ann',
          phoneContactId: 'A-12',
          updated: later,
        );
        await addPerson(phoneA, 'p2', 'Bo', phoneContactId: 'A-13');
        final f = await backupOfA();
        await addPerson(phoneB, 'p1', 'Ann', phoneContactId: 'B-7');

        await BackupEngine(phoneB).merge(f, pw, installId: 'install-B');
        expect((await person(phoneB, 'p1'))!.phoneContactId, 'B-7');
        expect((await person(phoneB, 'p2'))!.phoneContactId, isNull);
      },
    );

    test('AC6: the same install keeps the links', () async {
      await addPerson(phoneA, 'p2', 'Bo', phoneContactId: 'A-13');
      final f = await backupOfA(install: 'same');
      await BackupEngine(phoneB).merge(f, pw, installId: 'same');
      expect((await person(phoneB, 'p2'))!.phoneContactId, 'A-13');
    });

    test('this phone keeps its settings and its default card', () async {
      Future<void> card(AppDatabase db, String id, {bool def = false}) => db
          .into(db.myCards)
          .insert(
            MyCardsCompanion.insert(
              id: id,
              createdAt: t0,
              updatedAt: t0,
              label: id,
              firstName: 'Me',
              sortOrder: 0,
              isDefault: Value(def),
            ),
          );
      await card(phoneA, 'a-card', def: true);
      await setting(phoneA, 'reminder_time', '07:00');
      final f = await backupOfA();
      await card(phoneB, 'b-card', def: true);
      await setting(phoneB, 'reminder_time', '21:00');

      await BackupEngine(phoneB).merge(f, pw, installId: 'B');
      final cards = await phoneB.select(phoneB.myCards).get();
      expect(cards, hasLength(2));
      expect(cards.where((c) => c.isDefault).single.id, 'b-card');
      expect((await settings(phoneB))['reminder_time'], '21:00');
    });

    test('AC8: an error halfway leaves everything as it was', () async {
      await addPerson(phoneA, 'p1', 'Ann');
      final f = await backupOfA();
      // Break the backup: a person in a circle that doesn't exist.
      final raw = AppDatabase(
        NativeDatabase(
          f,
          setup: (db) =>
              db.execute("PRAGMA key = '${pw.replaceAll("'", "''")}'"),
        ),
      );
      await raw.customStatement('PRAGMA foreign_keys = OFF');
      await raw.customStatement(
        'INSERT INTO people (id, created_at, updated_at, circle_id, '
        "first_name) VALUES ('bad', '2026-01-01T00:00:00.000Z', "
        "'2026-01-01T00:00:00.000Z', 'no-such-circle', 'X')",
      );
      await raw.close();
      await addPerson(phoneB, 'p9', 'Keep me');

      await expectLater(
        BackupEngine(phoneB).merge(f, pw, installId: 'B'),
        throwsA(anything),
      );
      expect(await phoneB.select(phoneB.people).get(), hasLength(1));
      expect(await person(phoneB, 'p9'), isNotNull);
      // Still usable and detached.
      await addPerson(phoneB, 'p10', 'After');
    });
  });

  test('AC7 / BR-BACKUP-04: replace swaps all data', () async {
    await addPerson(phoneA, 'p1', 'Ann');
    final f = await backupOfA();
    await addPerson(phoneB, 'p9', 'Gone');
    final r = await BackupEngine(phoneB).replace(f, pw, installId: 'B');
    final people = await phoneB.select(phoneB.people).get();
    expect(people.map((p) => p.id), ['p1']);
    expect(r.peopleAdded, 1);
    // The backup's own default circles came along.
    expect(
      (await phoneB.select(phoneB.circles).get()).map((c) => c.id).toSet(),
      (await phoneA.select(phoneA.circles).get()).map((c) => c.id).toSet(),
    );
  });

  test('F-022 AC4: gift ideas and their given days survive a backup', () async {
    await addPerson(phoneA, 'p1', 'Ann');
    for (final (id, given) in [('g1', null), ('g2', '2026-05-12')]) {
      await phoneA
          .into(phoneA.giftIdeas)
          .insert(
            GiftIdeasCompanion.insert(
              id: id,
              createdAt: t0,
              updatedAt: t0,
              personId: 'p1',
              body: 'Idea $id',
              givenOn: Value(given),
            ),
          );
    }
    final f = await backupOfA();
    for (final restore in [
      () => BackupEngine(phoneB).merge(f, pw, installId: 'B'),
      () => BackupEngine(phoneB).replace(f, pw, installId: 'B'),
    ]) {
      await restore();
      final rows = await phoneB.select(phoneB.giftIdeas).get();
      expect(
        {for (final r in rows) r.id: (r.body, r.givenOn)},
        {'g1': ('Idea g1', null), 'g2': ('Idea g2', '2026-05-12')},
      );
    }
  });

  test('AC9 / BR-BACKUP-06: an older (v10) backup is upgraded and merged', () async {
    final old = file('old.circlesbackup');
    final quoted = pw.replaceAll("'", "''");
    final v10db = v10.DatabaseAtV10(
      NativeDatabase(old, setup: (db) => db.execute("PRAGMA key = '$quoted'")),
    );
    await v10db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, default_key, '
      "color_token, sort_order, is_default) VALUES ('c-old', "
      "'2026-01-01T00:00:00.000Z', '2026-01-01T00:00:00.000Z', 'friends', "
      "'sky', 0, 1)",
    );
    await v10db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p-old', '2026-01-01T00:00:00.000Z', "
      "'2026-01-01T00:00:00.000Z', 'c-old', 'Olga')",
    );
    await v10db.customStatement(
      'CREATE TABLE backup_info (key TEXT NOT NULL PRIMARY KEY, '
      'value TEXT NOT NULL)',
    );
    await v10db.customStatement(
      "INSERT INTO backup_info VALUES ('format_version', '1'), "
      "('schema_version', '10'), ('created_at', '2026-01-01T00:00:00.000Z'), "
      "('install_id', 'old-phone'), ('counts', '{}')",
    );
    await v10db.close();

    final r = await BackupEngine(phoneB).merge(old, pw, installId: 'B');
    expect(r.peopleAdded, 1);
    final olga = await person(phoneB, 'p-old');
    expect(olga!.metWhere, isNull);
    expect(olga.circleId, await circleId(phoneB, 'friends'));
    expect(file('old.circlesbackup.upgrade').existsSync(), isFalse);
  });

  test('BR-DATA-02: reset leaves a fresh install', () async {
    await addPerson(phoneB, 'p1', 'Ann');
    await setting(phoneB, 'reminder_time', '07:00');
    await phoneB.resetToFreshInstall();
    expect(await phoneB.select(phoneB.people).get(), isEmpty);
    expect(await settings(phoneB), isEmpty);
    expect(await phoneB.select(phoneB.circles).get(), hasLength(7));
    expect(await phoneB.select(phoneB.communicationGoals).get(), isNotEmpty);
  });
}
