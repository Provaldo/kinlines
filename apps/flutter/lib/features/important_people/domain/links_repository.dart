import 'package:kinlines/features/important_people/domain/person_link.dart';

/// Important-people storage (F-003). Drafts are validated with
/// `validateLink` first.
abstract interface class LinksRepository {
  /// What [personId]'s profile shows (BR-LINK-02): own links and reversed
  /// links pointing at them. Links whose other person is deleted are hidden
  /// (BR-LINK-04). Reactive.
  Stream<List<ImportantPersonEntry>> watchEntries(String personId);

  /// All non-deleted links touching [personId] in either direction (for
  /// duplicate checks, BR-LINK-03).
  Future<List<PersonLink>> linksTouching(String personId);

  Future<PersonLink> create(String personId, LinkDraft draft);

  /// Replaces relation / target / notes of a link, from its owner's view.
  Future<void> update(String linkId, LinkDraft draft);

  Future<void> delete(String linkId);

  Future<void> undoDelete(String linkId);
}
