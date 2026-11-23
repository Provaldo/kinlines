import 'package:circles/core/database/app_database.steps.dart';
import 'package:circles/core/database/tables.dart';
import 'package:circles/features/circles/domain/circle.dart';
import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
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
  ],
)
class AppDatabase extends _$AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _seedDefaultCircles();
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
    ),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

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
