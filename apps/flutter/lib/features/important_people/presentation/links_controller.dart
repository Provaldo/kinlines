import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/important_people/data/drift_links_repository.dart';
import 'package:kinlines/features/important_people/domain/link_rules.dart';
import 'package:kinlines/features/important_people/domain/links_repository.dart';
import 'package:kinlines/features/important_people/domain/person_link.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'links_controller.g.dart';

@Riverpod(keepAlive: true)
LinksRepository linksRepository(Ref ref) => DriftLinksRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
);

/// A profile's "Important people" entries (BR-LINK-02/04).
@riverpod
Stream<List<ImportantPersonEntry>> importantPeople(Ref ref, String personId) =>
    ref.watch(linksRepositoryProvider).watchEntries(personId);

/// Important-people actions (F-003).
///
/// Drafts are always from the **viewer's** point of view (`viewerId`); for a
/// reversed entry the relation is turned back before storing (BR-LINK-02).
@Riverpod(keepAlive: true)
class LinksController extends _$LinksController {
  @override
  void build() {}

  LinksRepository get _repo => ref.read(linksRepositoryProvider);

  /// Validates against the existing links (BR-LINK-01/03).
  Future<LinkValidation> validate(
    String viewerId,
    LinkDraft draft, {
    ImportantPersonEntry? editing,
  }) async {
    final existing = await _repo.linksTouching(viewerId);
    return validateLink(viewerId, draft, existing, editingId: editing?.linkId);
  }

  Future<void> create(String viewerId, LinkDraft draft) {
    ref.countUsage(UsageKey.importantPersonAdded);
    return _repo.create(viewerId, draft);
  }

  Future<void> update(
    String viewerId,
    ImportantPersonEntry entry,
    LinkDraft draft,
  ) => _repo.update(
    entry.linkId,
    entry.isReverse
        ? LinkDraft(
            relation: draft.relation.reverse,
            relatedPersonId: viewerId,
            notes: draft.notes,
          )
        : draft,
  );

  Future<void> delete(String linkId) => _repo.delete(linkId);

  Future<void> undoDelete(String linkId) => _repo.undoDelete(linkId);
}
