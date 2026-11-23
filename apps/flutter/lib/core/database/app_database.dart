import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// The single app database. Tables mirror `shared/db/schema.sql` and are added
/// from M1 on. Any schema change: bump [schemaVersion], add a migration and a
/// migration test (see apps/flutter/CLAUDE.md).
@DriftDatabase()
class AppDatabase extends _$AppDatabase {
  new(super.e);

  @override
  int get schemaVersion => 1;
}
