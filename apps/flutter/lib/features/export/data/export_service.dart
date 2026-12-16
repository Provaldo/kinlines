import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:kinlines/core/database/app_database.dart';
import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/backup_files.dart';
import 'package:kinlines/features/circles/data/drift_circles_repository.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:kinlines/features/contact_exchange/domain/card_rules.dart';
import 'package:kinlines/features/contact_methods/data/drift_contact_methods_repository.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/dates/data/drift_dates_repository.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/export/domain/csv.dart';
import 'package:kinlines/features/export/domain/export_rules.dart';
import 'package:kinlines/features/export/domain/icalendar.dart';
import 'package:kinlines/features/facts/data/drift_facts_repository.dart';
import 'package:kinlines/features/interactions/data/drift_interactions_repository.dart';
import 'package:kinlines/features/people/data/drift_people_repository.dart';
import 'package:path/path.dart' as p;

/// F-023: reads what may be exported (rows that aren't soft-deleted).
class ExportReader {
  const new(this._db);

  final AppDatabase _db;

  /// Every row that isn't soft-deleted (the domain picks the people).
  Future<ExportData> load() async {
    final circles = await (_db.select(
      _db.circles,
    )..where((c) => c.deletedAt.isNull())).get();
    final people = await (_db.select(
      _db.people,
    )..where((t) => t.deletedAt.isNull())).get();
    final dates = await (_db.select(
      _db.importantDates,
    )..where((t) => t.deletedAt.isNull())).get();
    final methods =
        await (_db.select(_db.contactMethods)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
            .get();
    final facts = await (_db.select(
      _db.facts,
    )..where((t) => t.deletedAt.isNull())).get();
    final interactions = await (_db.select(
      _db.interactions,
    )..where((t) => t.deletedAt.isNull())).get();
    return ExportData(
      circles: circles.map(DriftCirclesRepository.toDomain).toList(),
      people: people.map(DriftPeopleRepository.toDomain).toList(),
      dates: dates.map(DriftDatesRepository.toDomain).toList(),
      methods: methods.map(DriftContactMethodsRepository.toDomain).toList(),
      facts: facts.map(DriftFactsRepository.toDomain).toList(),
      interactions: interactions
          .map(DriftInteractionsRepository.toDomain)
          .toList(),
    );
  }
}

/// F-023: writes the export files into the backup work folder
/// (BR-EXPORT-04: cleaned up like backups, BR-BACKUP-02).
class ExportService {
  const new({required this._files, required this._clock});

  final BackupFiles _files;
  final Clock _clock;

  /// One file per format with something in it (F-023 UX), ready to save or
  /// share. On an error nothing is left behind.
  Future<List<SharedFile>> create(
    ExportData data,
    ExportChoice choice,
    ExportTexts texts,
  ) async {
    final now = _clock.now();
    final counts = exportCounts(
      data,
      choice.circleIds,
      includeSensitive: choice.includeSensitive,
    );
    final dir = await _files.workDir();
    final written = <SharedFile>[];
    try {
      for (final kind in exportFiles(choice.kinds, counts)) {
        final text = switch (kind) {
          ExportFileKind.dates => encodeCalendar(
            calendarEvents(data, choice, texts),
            stamp: now,
            currentYear: now.year,
          ),
          ExportFileKind.contacts => _contacts(data, choice),
          ExportFileKind.notes => encodeCsv(notesRows(data, choice, texts)),
          ExportFileKind.interactions => encodeCsv(
            interactionRows(data, choice, texts),
          ),
        };
        final name = exportFileName(kind, now);
        // Sync IO: small files, and testWidgets' fake time never finishes
        // real async IO.
        final file = File(p.join(dir.path, name))
          ..writeAsBytesSync(utf8.encode(text));
        written.add((file: file, name: name, mimeType: kind.mimeType));
      }
    } on Object {
      discard(written);
      rethrow;
    }
    return written;
  }

  /// BR-EXPORT-04: no copy is left behind.
  void discard(List<SharedFile> files) {
    for (final f in files) {
      try {
        if (f.file.existsSync()) f.file.deleteSync();
      } on FileSystemException catch (e) {
        AppLogger.error('export: deleting a temporary file failed', error: e);
      }
    }
  }

  /// AC10: a card per person: name, numbers, emails, app handles (as "share
  /// a person" sends them, BR-CARD-01) and the birthday.
  String _contacts(ExportData data, ExportChoice choice) {
    const codec = VCardCodec();
    final out = StringBuffer();
    for (final person in exportPeople(data, choice.circleIds)) {
      final methods = [
        for (final m in data.methods)
          if (m.personId == person.id) m,
      ]..sort(_methodOrder);
      final birthday = data.dates
          .where((d) => d.personId == person.id && d.kind == DateKind.birthday)
          .firstOrNull;
      out.write(
        codec.encode(
          sharedFromPerson(person, methods).copyWith(birthday: birthday?.date),
        ),
      );
    }
    return out.toString();
  }

  /// As on the person page: by kind, the primary one first.
  static int _methodOrder(ContactMethod a, ContactMethod b) {
    final kind = a.kind.index.compareTo(b.kind.index);
    if (kind != 0) return kind;
    if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
    return 0;
  }
}
