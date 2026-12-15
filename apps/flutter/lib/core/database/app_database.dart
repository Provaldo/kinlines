import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.steps.dart';
import 'package:kinlines/core/database/tables.dart';
import 'package:kinlines/features/circles/domain/circle.dart';
import 'package:kinlines/features/goals/domain/goal_rules.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

/// The single app database. Tables mirror `shared/db/schema.sql`.
///
/// Schema change checklist (apps/flutter/CLAUDE.md): bump [schemaVersion],
/// run `dart run drift_dev make-migrations`, add the step below, keep the
/// generated migration tests green, update schema.sql + data-model.md.
@DriftDatabase(
  tables: [
    Circles,
    People,
    Facts,
    PersonLinks,
    ImportantDates,
    Interactions,
    FollowUps,
    AppSettings,
    CommunicationGoals,
    ContactMethods,
    MyCards,
    GiftIdeas,
    UsageCounts,
  ],
)
class AppDatabase extends _$AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => 17;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedDefaultCircles();
      await _seedDefaultGoals();
    },
    onUpgrade: stepByStep(
      // v1 had no tables (app skeleton). v2: circles + people (F-001/F-002).
      from1To2: (m, schema) async {
        await m.createTable(schema.circles);
        await m.createTable(schema.people);
        await _seedDefaultCircles();
      },
      // v3: facts + important people (F-003).
      from2To3: (m, schema) async {
        await m.createTable(schema.facts);
        await m.createTable(schema.personLinks);
      },
      // v4: important dates (F-004); people.birthday dropped (never used,
      // the birthday lives in important_dates). Rebuilds the people table.
      from3To4: (m, schema) async {
        await m.createTable(schema.importantDates);
        await m.alterTable(TableMigration(schema.people));
      },
      // v5: interactions (F-005).
      from4To5: (m, schema) async {
        await m.createTable(schema.interactions);
        await m.createIndex(schema.interactionsPersonTime);
      },
      // v6: follow-ups (F-006).
      from5To6: (m, schema) async {
        await m.createTable(schema.followUps);
      },
      // v7: reminders (F-007). Settings table; circle rules; date offsets
      // become nullable and the old '[]' (never set by any UI) becomes NULL =
      // "follow the circle rule".
      from6To7: (m, schema) async {
        await m.createTable(schema.appSettings);
        await m.addColumn(schema.circles, schema.circles.reminderRules);
        await m.alterTable(
          TableMigration(
            schema.importantDates,
            columnTransformer: {
              schema.importantDates.reminderOffsetsDays:
                  const CustomExpression<String>(
                    "NULLIF(reminder_offsets_days, '[]')",
                  ),
            },
          ),
        );
      },
      // v8: custom reminder times (F-007 change 1, BR-REM-08). Day numbers
      // become {n, unit} items: 0 → 0 days, multiples of 7 → weeks, else days.
      from7To8: (m, schema) async {
        await m.alterTable(
          TableMigration(
            schema.importantDates,
            columnTransformer: {
              schema.importantDates.reminders: const CustomExpression<String>(
                _legacyOffsetsToRemindersSql,
              ),
            },
          ),
        );
        final rows = await customSelect(
          'SELECT id, reminder_rules FROM circles '
          'WHERE reminder_rules IS NOT NULL',
        ).get();
        for (final row in rows) {
          await customUpdate(
            'UPDATE circles SET reminder_rules = ? WHERE id = ?',
            variables: [
              Variable.withString(
                legacyRulesToV8(row.read<String>('reminder_rules')),
              ),
              Variable.withString(row.read<String>('id')),
            ],
          );
        }
      },
      // v9: communication goals (F-008); the seeded circles get the default
      // goals on upgrade too (BR-GOAL-07).
      from8To9: (m, schema) async {
        await m.createTable(schema.communicationGoals);
        await _seedDefaultGoals();
      },
      // v10: contact methods + phone contact link time (F-010).
      from9To10: (m, schema) async {
        await m.createTable(schema.contactMethods);
        await m.createIndex(schema.contactMethodsPerson);
        await m.addColumn(schema.people, schema.people.phoneContactSyncedAt);
      },
      // v11: my cards + where / when we met (F-015).
      from10To11: (m, schema) async {
        await m.createTable(schema.myCards);
        await m.addColumn(schema.people, schema.people.metWhere);
        await m.addColumn(schema.people, schema.people.metOn);
      },
      // v12: follow-up time + origin (F-016 weekly planning).
      from11To12: (m, schema) async {
        await m.addColumn(schema.followUps, schema.followUps.dueTime);
        await m.addColumn(schema.followUps, schema.followUps.origin);
      },
      // No schema change: symbols now split search words (ISSUE-012).
      from12To13: (m, schema) async {
        final rows = await customSelect(
          'SELECT id, first_name, last_name, display_name FROM people',
        ).get();
        for (final r in rows) {
          await customUpdate(
            'UPDATE people SET search_key = ? WHERE id = ?',
            variables: [
              Variable.withString(
                searchKeyFor(
                  r.read<String>('first_name'),
                  r.readNullable<String>('last_name'),
                  r.readNullable<String>('display_name'),
                ),
              ),
              Variable.withString(r.read<String>('id')),
            ],
          );
        }
      },
      // No schema change: follow-up reminders are a plain Yes / No (owner
      // 2026-12-03). "Like the circle" (NULL) becomes the circle's choice,
      // and circles drop their follow-up rule (they keep the date rules).
      from13To14: (m, schema) async {
        final circleRules = await customSelect(
          'SELECT id, reminder_rules FROM circles',
        ).get();
        final off = <String>{};
        for (final c in circleRules) {
          final raw = c.readNullable<String>('reminder_rules');
          if (raw == null || raw.isEmpty) continue;
          final map = jsonDecode(raw) as Map<String, dynamic>;
          if (map['follow_up'] == false) off.add(c.read<String>('id'));
          if (map.remove('follow_up') == null) continue;
          await customUpdate(
            'UPDATE circles SET reminder_rules = ? WHERE id = ?',
            variables: [
              Variable<String>(map.isEmpty ? null : jsonEncode(map)),
              Variable.withString(c.read<String>('id')),
            ],
          );
        }
        final open = await customSelect(
          'SELECT f.id, p.circle_id FROM follow_ups f '
          'JOIN people p ON p.id = f.person_id WHERE f.notify IS NULL',
        ).get();
        for (final r in open) {
          await customUpdate(
            'UPDATE follow_ups SET notify = ? WHERE id = ?',
            variables: [
              Variable.withBool(!off.contains(r.read<String>('circle_id'))),
              Variable.withString(r.read<String>('id')),
            ],
          );
        }
        await customStatement(
          'UPDATE follow_ups SET notify = 1 WHERE notify IS NULL',
        );
      },
      // F-020: circles can be turned off or paused; all start on, unpaused.
      from14To15: (m, schema) async {
        await m.addColumn(schema.circles, schema.circles.offAt);
        await m.addColumn(schema.circles, schema.circles.pausedAt);
      },
      // v16: gift ideas (F-022).
      from15To16: (m, schema) async {
        await m.createTable(schema.giftIdeas);
        await m.createIndex(schema.giftIdeasPerson);
      },
      // v17: usage counts (F-017, ADR-0023).
      from16To17: (m, schema) async {
        await m.createTable(schema.usageCounts);
      },
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// BR-GOAL-07: default goals for the seeded circles that still exist.
  /// Uses raw SQL so it runs at any schema version during migration.
  /// BR-DATA-02: every row and setting gone, then the seeded circles and
  /// goals of a fresh install. Freed pages are overwritten (secure_delete)
  /// and the file is rebuilt (VACUUM).
  Future<void> resetToFreshInstall() async {
    await customStatement('PRAGMA secure_delete = ON');
    try {
      await transaction(() async {
        await customStatement('PRAGMA defer_foreign_keys = ON');
        for (final table in allTables) {
          await customStatement('DELETE FROM "${table.actualTableName}"');
        }
        await _seedDefaultCircles();
        await _seedDefaultGoals();
      });
      await customStatement('VACUUM');
    } finally {
      await customStatement('PRAGMA secure_delete = OFF');
    }
    markTablesUpdated(allTables);
  }

  Future<void> _seedDefaultGoals() async {
    final now = clock.now().toUtc().toIso8601String();
    final rows = await customSelect(
      'SELECT id, default_key FROM circles '
      'WHERE default_key IS NOT NULL AND deleted_at IS NULL',
    ).get();
    for (final row in rows) {
      final key = row.read<String>('default_key');
      final goal =
          defaultGoals[DefaultCircle.values
              .where((d) => d.key == key)
              .firstOrNull];
      if (goal == null) continue;
      await customInsert(
        'INSERT OR IGNORE INTO communication_goals '
        '(id, created_at, updated_at, owner_type, owner_id, cadence_count, '
        "cadence_period, preferred_media, enabled) VALUES (?, ?, ?, 'circle', "
        "?, ?, ?, '[]', 1)",
        variables: [
          Variable.withString(const Uuid().v4()),
          Variable.withString(now),
          Variable.withString(now),
          Variable.withString(row.read<String>('id')),
          Variable.withInt(goal.count),
          Variable.withString(goal.period.key),
        ],
      );
    }
  }

  /// BR-CIRCLE-05: runs only when the database is created (first launch), so
  /// deleted defaults never come back.
  Future<void> _seedDefaultCircles() async {
    final now = clock.now().toUtc();
    await batch((b) {
      for (final (i, d) in DefaultCircle.values.indexed) {
        b.insert(
          circles,
          CirclesCompanion.insert(
            id: const Uuid().v4(),
            defaultKey: Value(d.key),
            colorToken: d.color.name,
            sortOrder: i,
            isDefault: const Value(true),
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    });
  }
}

/// v8 migration of a date's day numbers, e.g. `[7, 0]` →
/// `[{"n":1,"unit":"week"},{"n":0,"unit":"day"}]`.
const _legacyOffsetsToRemindersSql =
    'CASE WHEN reminder_offsets_days IS NULL THEN NULL ELSE '
    '(SELECT json_group_array(CASE WHEN value > 0 AND value % 7 = 0 '
    "THEN json_object('n', value / 7, 'unit', 'week') "
    "ELSE json_object('n', value, 'unit', 'day') END) "
    'FROM json_each(reminder_offsets_days)) END';

/// v8 migration of `circles.reminder_rules`: day numbers → `{n, unit}`.
String legacyRulesToV8(String json) {
  Map<String, Object> item(int v) => v > 0 && v % 7 == 0
      ? {'n': v ~/ 7, 'unit': 'week'}
      : {'n': v, 'unit': 'day'};
  final map = jsonDecode(json) as Map<String, dynamic>;
  return jsonEncode({
    for (final MapEntry(:key, :value) in map.entries)
      key: switch (value) {
        final List<dynamic> days => [for (final v in days) item(v as int)],
        _ => value,
      },
  });
}
