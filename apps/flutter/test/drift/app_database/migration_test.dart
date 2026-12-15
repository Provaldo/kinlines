import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
// dart format width=80
import 'package:kinlines/core/database/app_database.dart';

import 'generated/schema.dart';
import 'generated/schema_v10.dart' as v10;
import 'generated/schema_v11.dart' as v11;
import 'generated/schema_v12.dart' as v12;
import 'generated/schema_v13.dart' as v13;
import 'generated/schema_v14.dart' as v14;
import 'generated/schema_v15.dart' as v15;
import 'generated/schema_v16.dart' as v16;
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;
import 'generated/schema_v6.dart' as v6;
import 'generated/schema_v7.dart' as v7;
import 'generated/schema_v8.dart' as v8;
import 'generated/schema_v9.dart' as v9;

const _t = '2026-01-01T00:00:00.000Z';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('simple database migrations', () {
    // These simple tests verify all possible schema updates with a simple (no
    // data) migration. This is a quick way to ensure that written database
    // migrations properly alter the schema.
    const versions = GeneratedHelper.versions;
    for (final (i, fromVersion) in versions.indexed) {
      group('from $fromVersion', () {
        for (final toVersion in versions.skip(i + 1)) {
          test('to $toVersion', () async {
            final schema = await verifier.schemaAt(fromVersion);
            final db = AppDatabase(schema.newConnection());
            await verifier.migrateAndValidate(db, toVersion);
            await db.close();
          });
        }
      });
    }
  });

  test('BR-CIRCLE-05 upgrading v1 -> v2 seeds the 7 default circles', () async {
    final schema = await verifier.schemaAt(1);
    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 2);

    final rows = await (db.select(
      db.circles,
    )..orderBy([(c) => OrderingTerm(expression: c.sortOrder)])).get();
    expect(rows.map((r) => r.defaultKey), [
      'close_friends',
      'friends',
      'family',
      'romantic',
      'flirts',
      'business',
      'acquaintances',
    ]);
    expect(rows.every((r) => r.isDefault && r.name == null), isTrue);
    await db.close();
  });

  test(
    'v2 -> v3 keeps circles and people and adds empty F-003 tables',
    () async {
      final schema = await verifier.schemaAt(2);

      // Write v2 data with the v2 snapshot class (AppDatabase would migrate).
      final v2db = v2.DatabaseAtV2(schema.newConnection());
      await v2db.customStatement(
        'INSERT INTO circles '
        '(id, created_at, updated_at, color_token, sort_order) '
        "VALUES ('c1', '$_t', '$_t', 'sky', 0)",
      );
      await v2db.customStatement(
        'INSERT INTO people '
        '(id, created_at, updated_at, circle_id, first_name) '
        "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
      );
      await v2db.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 3);
      expect((await db.select(db.people).get()).single.firstName, 'Ann');
      expect((await db.select(db.circles).get()).single.id, 'c1');
      expect(await db.select(db.facts).get(), isEmpty);
      expect(await db.select(db.personLinks).get(), isEmpty);
      await db.close();
    },
  );

  test(
    'v3 -> v4 keeps people (without birthday) and adds important_dates',
    () async {
      final schema = await verifier.schemaAt(3);
      final v3db = v3.DatabaseAtV3(schema.newConnection());
      await v3db.customStatement(
        'INSERT INTO circles '
        '(id, created_at, updated_at, color_token, sort_order) '
        "VALUES ('c1', '$_t', '$_t', 'sky', 0)",
      );
      await v3db.customStatement(
        'INSERT INTO people '
        '(id, created_at, updated_at, circle_id, first_name, is_favorite) '
        "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann', 1)",
      );
      await v3db.customStatement(
        'INSERT INTO facts (id, created_at, updated_at, person_id, type, body) '
        "VALUES ('f1', '$_t', '$_t', 'p1', 'like', 'Tea')",
      );
      await v3db.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 4);
      final ann = (await db.select(db.people).get()).single;
      expect((ann.firstName, ann.isFavorite), ('Ann', true));
      expect((await db.select(db.facts).get()).single.body, 'Tea');
      expect(await db.select(db.importantDates).get(), isEmpty);
      await db.close();
    },
  );

  test('v4 -> v5 keeps data and adds interactions with its index', () async {
    final schema = await verifier.schemaAt(4);
    final v4db = v4.DatabaseAtV4(schema.newConnection());
    await v4db.customStatement(
      'INSERT INTO circles '
      '(id, created_at, updated_at, color_token, sort_order) '
      "VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v4db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
    );
    await v4db.customStatement(
      'INSERT INTO important_dates '
      '(id, created_at, updated_at, person_id, kind, date) '
      "VALUES ('d1', '$_t', '$_t', 'p1', 'birthday', '--03-14')",
    );
    await v4db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 5);
    expect((await db.select(db.importantDates).get()).single.date, '--03-14');
    expect(await db.select(db.interactions).get(), isEmpty);
    await db.close();
  });

  test('v5 -> v6 keeps interactions and adds follow_ups', () async {
    final schema = await verifier.schemaAt(5);
    final v5db = v5.DatabaseAtV5(schema.newConnection());
    await v5db.customStatement(
      'INSERT INTO circles '
      '(id, created_at, updated_at, color_token, sort_order) '
      "VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v5db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
    );
    await v5db.customStatement(
      'INSERT INTO interactions '
      '(id, created_at, updated_at, person_id, occurred_at, medium) '
      "VALUES ('i1', '$_t', '$_t', 'p1', '$_t', 'call')",
    );
    await v5db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 6);
    expect((await db.select(db.interactions).get()).single.medium, 'call');
    expect(await db.select(db.followUps).get(), isEmpty);
    await db.close();
  });

  test("v6 -> v7: date offsets '[]' become NULL; circle rules and settings "
      'added', () async {
    final schema = await verifier.schemaAt(6);
    final v6db = v6.DatabaseAtV6(schema.newConnection());
    await v6db.customStatement(
      'INSERT INTO circles '
      '(id, created_at, updated_at, color_token, sort_order) '
      "VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v6db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
    );
    await v6db.customStatement(
      'INSERT INTO important_dates '
      '(id, created_at, updated_at, person_id, kind, date, '
      'reminder_offsets_days) '
      "VALUES ('d1', '$_t', '$_t', 'p1', 'birthday', '--03-14', '[]')",
    );
    await v6db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 7);
    // Read with SQL: the current classes have v8's renamed column.
    final date = await db
        .customSelect('SELECT date, reminder_offsets_days FROM important_dates')
        .getSingle();
    expect(date.read<String>('date'), '--03-14');
    expect(date.readNullable<String>('reminder_offsets_days'), isNull);
    expect((await db.select(db.circles).get()).single.reminderRules, isNull);
    expect(await db.select(db.appSettings).get(), isEmpty);
    await db.close();
  });

  test('v7 -> v8: day numbers become {n, unit} reminders (dates and circle '
      'rules)', () async {
    final schema = await verifier.schemaAt(7);
    final v7db = v7.DatabaseAtV7(schema.newConnection());
    await v7db.customStatement(
      'INSERT INTO circles '
      '(id, created_at, updated_at, color_token, sort_order, reminder_rules) '
      "VALUES ('c1', '$_t', '$_t', 'sky', 0, "
      ''''{"birthday":[],"anniversary":[7,0],"follow_up":false}')''',
    );
    await v7db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
    );
    for (final (id, offsets) in [
      ('d1', "'[7,0]'"),
      ('d2', 'NULL'),
      ('d3', "'[]'"),
      ('d4', "'[3,14]'"),
    ]) {
      await v7db.customStatement(
        'INSERT INTO important_dates '
        '(id, created_at, updated_at, person_id, kind, date, '
        'reminder_offsets_days) '
        "VALUES ('$id', '$_t', '$_t', 'p1', 'birthday', '--03-14', $offsets)",
      );
    }
    await v7db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 8);
    final rows = {
      for (final r in await db.select(db.importantDates).get())
        r.id: r.reminders,
    };
    expect(rows, {
      'd1': '[{"n":1,"unit":"week"},{"n":0,"unit":"day"}]',
      'd2': null,
      'd3': '[]',
      'd4': '[{"n":3,"unit":"day"},{"n":2,"unit":"week"}]',
    });
    final rules = jsonDecode(
      (await db.select(db.circles).get()).single.reminderRules!,
    );
    expect(rules, {
      'birthday': <Object>[],
      'anniversary': [
        {'n': 1, 'unit': 'week'},
        {'n': 0, 'unit': 'day'},
      ],
      'follow_up': false,
    });
    await db.close();
  });

  test('v8 -> v9: default goals seeded for existing default circles only '
      '(AC9)', () async {
    final schema = await verifier.schemaAt(8);
    final v8db = v8.DatabaseAtV8(schema.newConnection());
    for (final (id, key, deleted) in [
      ('c1', "'close_friends'", 'NULL'),
      ('c2', "'business'", 'NULL'),
      ('c3', "'acquaintances'", 'NULL'),
      ('c4', "'family'", "'$_t'"),
      ('c5', 'NULL', 'NULL'),
    ]) {
      await v8db.customStatement(
        'INSERT INTO circles (id, created_at, updated_at, deleted_at, '
        'color_token, sort_order, default_key) '
        "VALUES ('$id', '$_t', '$_t', $deleted, 'sky', 0, $key)",
      );
    }
    await v8db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 9);
    final goals = {
      for (final g in await db.select(db.communicationGoals).get())
        g.ownerId: '${g.cadenceCount}/${g.cadencePeriod}',
    };
    expect(goals, {'c1': '1/week', 'c2': '1/quarter'});
    expect(await db.select(db.circles).get(), hasLength(5));
    await db.close();
  });

  test('v9 -> v10 keeps people and adds contact_methods (F-010)', () async {
    final schema = await verifier.schemaAt(9);
    final v9db = v9.DatabaseAtV9(schema.newConnection());
    await v9db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, color_token, '
      "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v9db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name, '
      "phone_contact_id) VALUES ('p1', '$_t', '$_t', 'c1', 'Ann', '42')",
    );
    await v9db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 10);
    final ann = await db.select(db.people).getSingle();
    expect(ann.phoneContactId, '42');
    expect(ann.phoneContactSyncedAt, isNull);
    expect(await db.select(db.contactMethods).get(), isEmpty);
    await db.close();
  });

  test('v10 -> v11 keeps people and adds my_cards and met_where / met_on '
      '(F-015)', () async {
    final schema = await verifier.schemaAt(10);
    final v10db = v10.DatabaseAtV10(schema.newConnection());
    await v10db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, color_token, '
      "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v10db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
    );
    await v10db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 11);
    final ann = await db.select(db.people).getSingle();
    expect(ann.firstName, 'Ann');
    expect(ann.metWhere, isNull);
    expect(ann.metOn, isNull);
    expect(await db.select(db.myCards).get(), isEmpty);
    await db.close();
  });

  test('v11 -> v12 keeps follow-ups as manual, no time (F-016)', () async {
    final schema = await verifier.schemaAt(11);
    final v11db = v11.DatabaseAtV11(schema.newConnection());
    await v11db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, color_token, '
      "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v11db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
    );
    await v11db.customStatement(
      'INSERT INTO follow_ups (id, created_at, updated_at, person_id, '
      "due_date, topics) VALUES ('f1', '$_t', '$_t', 'p1', '2026-02-03', "
      "'the exam')",
    );
    await v11db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 12);
    final f = await db.select(db.followUps).getSingle();
    expect(f.dueDate, '2026-02-03');
    expect(f.topics, 'the exam');
    expect(f.dueTime, isNull);
    expect(f.origin, 'manual');
    await db.close();
  });

  test('v12 -> v13 recomputes search keys: symbols split words '
      '(ISSUE-012, BR-PERSON-04)', () async {
    final schema = await verifier.schemaAt(12);
    final v12db = v12.DatabaseAtV12(schema.newConnection());
    await v12db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, color_token, '
      "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0)",
    );
    await v12db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name, '
      "last_name, search_key) VALUES ('p1', '$_t', '$_t', 'c1', "
      "'''Αλέξανδρος', 'Anne-Marie', '''αλεξανδροσ anne-marie')",
    );
    await v12db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 13);
    final p = await db.select(db.people).getSingle();
    expect(p.searchKey, 'αλεξανδροσ anne marie');
    expect(p.firstName, "'Αλέξανδρος");
    await db.close();
  });

  test('v13 -> v14 follow-ups "like the circle" become Yes / No; circles '
      'keep only date rules (owner 2026-12-03)', () async {
    final schema = await verifier.schemaAt(13);
    final v13db = v13.DatabaseAtV13(schema.newConnection());
    await v13db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, color_token, '
      "sort_order, reminder_rules) VALUES ('quiet', '$_t', '$_t', 'sky', 0, "
      "'{\"birthday\":[],\"follow_up\":false}'), "
      "('loud', '$_t', '$_t', 'sky', 1, NULL)",
    );
    await v13db.customStatement(
      'INSERT INTO people (id, created_at, updated_at, circle_id, first_name) '
      "VALUES ('p1', '$_t', '$_t', 'quiet', 'Ann'), "
      "('p2', '$_t', '$_t', 'loud', 'Bo')",
    );
    await v13db.customStatement(
      'INSERT INTO follow_ups (id, created_at, updated_at, person_id, '
      'due_date, notify) VALUES '
      "('f1', '$_t', '$_t', 'p1', '2026-02-03', NULL), "
      "('f2', '$_t', '$_t', 'p2', '2026-02-03', NULL), "
      "('f3', '$_t', '$_t', 'p1', '2026-02-03', 1)",
    );
    await v13db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 14);
    final notify = {
      for (final f in await db.select(db.followUps).get()) f.id: f.notify,
    };
    expect(notify, {'f1': false, 'f2': true, 'f3': true});
    final quiet = await (db.select(
      db.circles,
    )..where((c) => c.id.equals('quiet'))).getSingle();
    expect(quiet.reminderRules, '{"birthday":[]}');
    await db.close();
  });

  test('v14 -> v15 AC6 every circle stays on and not paused (F-020)', () async {
    final schema = await verifier.schemaAt(14);
    final v14db = v14.DatabaseAtV14(schema.newConnection());
    await v14db.customStatement(
      'INSERT INTO circles (id, created_at, updated_at, color_token, '
      "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0), "
      "('c2', '$_t', '$_t', 'rose', 1)",
    );
    await v14db.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 15);
    final rows = await db.select(db.circles).get();
    expect(rows.map((r) => (r.id, r.offAt, r.pausedAt)), [
      ('c1', null, null),
      ('c2', null, null),
    ]);
    await db.close();
  });

  test(
    'v15 -> v16 keeps people and adds an empty gift_ideas (F-022)',
    () async {
      final schema = await verifier.schemaAt(15);
      final v15db = v15.DatabaseAtV15(schema.newConnection());
      await v15db.customStatement(
        'INSERT INTO circles (id, created_at, updated_at, color_token, '
        "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0)",
      );
      await v15db.customStatement(
        'INSERT INTO people (id, created_at, updated_at, circle_id, '
        "first_name) VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
      );
      await v15db.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 16);
      expect((await db.select(db.people).get()).single.firstName, 'Ann');
      expect(await db.select(db.giftIdeas).get(), isEmpty);
      await db.close();
    },
  );

  test(
    'v16 -> v17 keeps people and adds an empty usage_counts (F-017 AC9)',
    () async {
      final schema = await verifier.schemaAt(16);
      final v16db = v16.DatabaseAtV16(schema.newConnection());
      await v16db.customStatement(
        'INSERT INTO circles (id, created_at, updated_at, color_token, '
        "sort_order) VALUES ('c1', '$_t', '$_t', 'sky', 0)",
      );
      await v16db.customStatement(
        'INSERT INTO people (id, created_at, updated_at, circle_id, '
        "first_name) VALUES ('p1', '$_t', '$_t', 'c1', 'Ann')",
      );
      await v16db.close();

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 17);
      expect((await db.select(db.people).get()).single.firstName, 'Ann');
      expect(await db.select(db.usageCounts).get(), isEmpty);
      await db.close();
    },
  );
}
