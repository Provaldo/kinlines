import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/usage/data/drift_usage_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';

void main() {
  late AppDatabase db;
  late DriftUsageRepository repo;
  final mon = DateTime.utc(2026, 12, 7);
  final tue = DateTime.utc(2026, 12, 8);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftUsageRepository(db);
  });

  tearDown(() => db.close());

  Future<UsageState> state() => repo.watch().first;

  test('a fresh install counts, with nothing counted yet', () async {
    expect(await state(), const UsageState());
  });

  test(
    'BR-USAGE-01 one row per day and key; the first count sets since',
    () async {
      await repo.increment(UsageKey.tabPeople, mon);
      await repo.increment(UsageKey.tabPeople, mon);
      await repo.increment(UsageKey.tabPeople, tue);
      await repo.increment(UsageKey.interactionLogged, tue);

      final s = await state();
      expect(s.since, mon);
      expect(
        s.counts,
        unorderedEquals([
          UsageCount(day: mon, key: UsageKey.tabPeople, count: 2),
          UsageCount(day: tue, key: UsageKey.tabPeople, count: 1),
          UsageCount(day: tue, key: UsageKey.interactionLogged, count: 1),
        ]),
      );
      // Only the day, the key from the fixed list and a number are stored.
      final rows = await db.select(db.usageCounts).get();
      expect(rows.map((r) => r.key).toSet(), {'tab.people', 'interaction.log'});
      expect(rows.map((r) => r.day).toSet(), {'2026-12-07', '2026-12-08'});
    },
  );

  test(
    'BR-USAGE-04 off stops counting and keeps the counts; on carries on',
    () async {
      await repo.increment(UsageKey.tabPeople, mon);
      await repo.setEnabled(enabled: false);
      await repo.increment(UsageKey.tabPeople, tue);
      var s = await state();
      expect(s.enabled, isFalse);
      expect(s.counts, [
        UsageCount(day: mon, key: UsageKey.tabPeople, count: 1),
      ]);

      await repo.setEnabled(enabled: true);
      await repo.increment(UsageKey.tabPeople, tue);
      s = await state();
      expect(s.enabled, isTrue);
      expect(s.since, mon);
      expect(s.counts, hasLength(2));
    },
  );

  test('BR-USAGE-04 reset deletes the counts and restarts today', () async {
    await repo.increment(UsageKey.tabPeople, mon);
    await repo.reset(tue);
    final s = await state();
    expect(s.counts, isEmpty);
    expect(s.since, tue);
  });

  test('off before anything was counted: nothing is stored', () async {
    await repo.setEnabled(enabled: false);
    await repo.increment(UsageKey.appOpened, mon);
    final s = await state();
    expect(s.since, isNull);
    expect(s.counts, isEmpty);
  });

  test('rows with a key from a newer app are ignored', () async {
    await db.customStatement(
      "INSERT INTO usage_counts (day, key, count) VALUES ('2026-12-07', "
      "'future.thing', 3)",
    );
    expect((await state()).counts, isEmpty);
  });

  test('BR-USAGE-05 Delete all data clears the counts and settings', () async {
    await repo.increment(UsageKey.tabPeople, mon);
    await repo.setEnabled(enabled: false);
    await db.resetToFreshInstall();
    expect(await state(), const UsageState());
  });

  test("BR-USAGE-06 Not now and Don't ask again are kept", () async {
    await repo.inviteLater(tue);
    expect((await state()).inviteLater, tue);
    expect((await state()).inviteNever, isFalse);
    await repo.inviteNever();
    expect((await state()).inviteNever, isTrue);
  });
}
