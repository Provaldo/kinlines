import 'dart:async';

import 'package:circles/features/dates/domain/dates_repository.dart';
import 'package:circles/features/dates/domain/important_date.dart';
import 'package:circles/features/people/domain/person.dart';

import 'fake_people_repository.dart';

/// In-memory [DatesRepository] for widget tests; hides dates of archived /
/// deleted people using the fake people repository.
class FakeDatesRepository implements DatesRepository {
  new(this._people);

  final FakePeopleRepository _people;
  final _dates = <String, ImportantDate>{};
  final _deleted = <String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  List<ImportantDate> of(String personId) =>
      [
        for (final d in _dates.values)
          if (d.personId == personId && !_deleted.contains(d.id)) d,
      ]..sort(
        (a, b) => (a.date.month * 100 + a.date.day).compareTo(
          b.date.month * 100 + b.date.day,
        ),
      );

  List<(ImportantDate, Person)> _active() {
    final people = {
      for (final p in _people.all)
        if (!p.isArchived) p.id: p,
    };
    return [
      for (final d in _dates.values)
        if (!_deleted.contains(d.id) && people.containsKey(d.personId))
          (d, people[d.personId]!),
    ];
  }

  Stream<T> _watch<T>(T Function() read, {bool people = false}) {
    late StreamController<T> out;
    final subs = <StreamSubscription<void>>[];
    out = StreamController<T>(
      onListen: () {
        out.add(read());
        subs.add(_changes.stream.listen((_) => out.add(read())));
        if (people) subs.add(_people.changes.listen((_) => out.add(read())));
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return out.stream;
  }

  @override
  Stream<List<ImportantDate>> watchDates(String personId) =>
      _watch(() => of(personId));

  @override
  Stream<List<(ImportantDate, Person)>> watchActiveDates() =>
      _watch(_active, people: true);

  @override
  Future<ImportantDate> create(String personId, DateDraft d) async {
    final date = ImportantDate(
      id: 'date-${_seq++}',
      personId: personId,
      kind: d.kind,
      label: d.label,
      date: d.date,
      recurrence: d.recurrence,
      reminderOffsetsDays: d.reminderOffsetsDays,
    );
    _dates[date.id] = date;
    _changes.add(null);
    return date;
  }

  @override
  Future<void> update(String id, DateDraft d) async {
    _dates[id] = _dates[id]!.copyWith(
      kind: d.kind,
      label: d.label,
      date: d.date,
      recurrence: d.recurrence,
      reminderOffsetsDays: d.reminderOffsetsDays,
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    _deleted.add(id);
    _changes.add(null);
  }

  @override
  Future<void> undoDelete(String id) async {
    _deleted.remove(id);
    _changes.add(null);
  }
}
