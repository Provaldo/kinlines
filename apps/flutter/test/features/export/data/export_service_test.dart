import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/features/export/data/export_service.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';

import '../../../helpers/fake_backup_files.dart';

final _now = DateTime(2026, 12, 13, 10, 30);
final _t0 = DateTime.utc(2026);

final _texts = ExportTexts(
  circleName: (c) => c.name ?? c.defaultKey?.key ?? '',
  eventTitle: (d, name) => '$name: ${d.kind.key}',
  notesHeader: const ['person', 'circle', 'type', 'title', 'text'],
  notesType: 'Notes',
  factType: (t) => t.key,
  interactionsHeader: const ['date', 'person', 'circle', 'how', 'who', 'notes'],
  medium: (m) => m.key,
  initiator: (i) => i.name,
);

void main() {
  late AppDatabase db;
  late FakeBackupFiles files;
  late ExportService service;
  late ExportReader reader;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    files = FakeBackupFiles();
    reader = ExportReader(db);
    service = ExportService(files: files, clock: Clock.fixed(_now));
  });
  tearDown(() async {
    await db.close();
    files.dispose();
  });

  Future<void> person(String id, {DateTime? deletedAt, String? notes}) async {
    await db
        .into(db.circles)
        .insertOnConflictUpdate(
          CirclesCompanion.insert(
            id: 'c1',
            createdAt: _t0,
            updatedAt: _t0,
            name: const Value('Friends'),
            colorToken: 'sky',
            sortOrder: 0,
          ),
        );
    await db
        .into(db.people)
        .insert(
          PeopleCompanion.insert(
            id: id,
            createdAt: _t0,
            updatedAt: _t0,
            circleId: 'c1',
            firstName: id,
            notes: Value(notes),
            deletedAt: Value(deletedAt),
          ),
        );
  }

  Future<void> seed() async {
    await person('Ann', notes: 'Likes tea, "green"');
    await person('Gone', deletedAt: _t0, notes: 'deleted');
    await db
        .into(db.importantDates)
        .insert(
          ImportantDatesCompanion.insert(
            id: 'd1',
            createdAt: _t0,
            updatedAt: _t0,
            personId: 'Ann',
            kind: 'birthday',
            date: '1990-03-14',
          ),
        );
    await db
        .into(db.importantDates)
        .insert(
          ImportantDatesCompanion.insert(
            id: 'd2',
            createdAt: _t0,
            updatedAt: _t0,
            personId: 'Ann',
            kind: 'name_day',
            date: '--01-07',
            deletedAt: Value(_t0),
          ),
        );
    await db
        .into(db.contactMethods)
        .insert(
          ContactMethodsCompanion.insert(
            id: 'm1',
            createdAt: _t0,
            updatedAt: _t0,
            personId: 'Ann',
            kind: 'phone',
            value: '+30 691 234 5678',
            label: const Value('mobile'),
            isPrimary: const Value(true),
          ),
        );
    await db
        .into(db.interactions)
        .insert(
          InteractionsCompanion.insert(
            id: 'i1',
            createdAt: _t0,
            updatedAt: _t0,
            personId: 'Ann',
            occurredAt: DateTime.utc(2026, 5, 1, 8, 30),
            medium: 'call',
            notes: const Value('=1+1'),
          ),
        );
  }

  test('load skips soft-deleted rows (F-023 Data)', () async {
    await seed();
    final data = await reader.load();
    expect(data.people.map((p) => p.id), ['Ann']);
    expect(data.dates.map((d) => d.id), ['d1']);
    expect(data.methods.single.value, '+30 691 234 5678');
    expect(data.interactions.single.id, 'i1');
  });

  test('one file per format, named by the day, with its type', () async {
    await seed();
    final data = await reader.load();
    final out = await service.create(
      data,
      const ExportChoice(
        kinds: {
          ExportKind.birthdays,
          ExportKind.nameDays,
          ExportKind.contacts,
          ExportKind.notes,
          ExportKind.interactions,
        },
      ),
      _texts,
    );
    expect(
      [for (final f in out) (f.name, f.mimeType)],
      [
        ('kinlines-dates-2026-12-13.ics', 'text/calendar'),
        ('kinlines-contacts-2026-12-13.vcf', 'text/x-vcard'),
        ('kinlines-notes-2026-12-13.csv', 'text/csv'),
        ('kinlines-interactions-2026-12-13.csv', 'text/csv'),
      ],
    );
    String read(int i) => utf8.decode(out[i].file.readAsBytesSync());

    final ics = read(0);
    expect(ics, contains('SUMMARY:Ann: birthday'));
    expect(ics, isNot(contains('name_day')));

    final vcf = read(1);
    expect(vcf, contains('BEGIN:VCARD'));
    expect(vcf, contains('+30 691 234 5678'));
    expect(vcf, contains('BDAY:1990-03-14'));

    // Excel needs the byte-order mark (utf8.decode drops it).
    expect(out[2].file.readAsBytesSync().take(3), [0xEF, 0xBB, 0xBF]);
    final notes = read(2);
    expect(notes, startsWith('person,circle,type,title,text\r\n'));
    expect(notes, contains('Ann,Friends,Notes,,"Likes tea, ""green"""\r\n'));
    expect(notes, isNot(contains('deleted')));

    final interactions = read(3);
    expect(interactions, contains("Ann,Friends,call,unknown,'=1+1\r\n"));
  });

  test('discard leaves nothing behind (AC8)', () async {
    await seed();
    final out = await service.create(
      await reader.load(),
      const ExportChoice(kinds: {ExportKind.contacts}),
      _texts,
    );
    expect(out.single.file.existsSync(), isTrue);
    service.discard(out);
    expect(out.single.file.existsSync(), isFalse);
  });
}
