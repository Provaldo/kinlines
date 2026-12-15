import 'package:kinlines/features/contact_methods/domain/contact_method.dart';

/// Contact methods storage (F-010). Drafts are cleaned with `cleanMethods`
/// and validated with `validateContactMethod` first.
abstract interface class ContactMethodsRepository {
  /// A person's methods: phones, emails, then apps (in [ContactKind] order),
  /// primary first, then oldest first. Reactive.
  Stream<List<ContactMethod>> watchMethods(String personId);

  /// Every method of people who aren't deleted (archived included), for
  /// matching a received card (BR-CARD-03).
  Future<List<ContactMethod>> livingMethods();

  /// Makes [drafts] the person's methods: drafts with an id update that
  /// method, new ones are added, and methods not in [drafts] are removed
  /// (soft delete, BR-DATA-01).
  Future<void> saveAll(String personId, List<ContactMethodDraft> drafts);
}
