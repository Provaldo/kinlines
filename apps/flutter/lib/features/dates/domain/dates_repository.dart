import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/people/domain/person.dart';

/// Important-dates storage (F-004). Drafts are validated with
/// `validateDate` first.
abstract interface class DatesRepository {
  /// A person's non-deleted dates, by month and day. Reactive.
  Stream<List<ImportantDate>> watchDates(String personId);

  /// Dates of people who are neither archived nor deleted, with their person
  /// (for the Upcoming tab, BR-DATE-05). Reactive to people changes too.
  Stream<List<(ImportantDate, Person)>> watchActiveDates();

  Future<ImportantDate> create(String personId, DateDraft draft);

  Future<void> update(String id, DateDraft draft);

  /// Soft delete (BR-DATE-06).
  Future<void> delete(String id);

  Future<void> undoDelete(String id);
}
