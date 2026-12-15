import 'package:kinlines/core/platform/contacts_source.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/contacts_import/domain/import_rules.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';
import 'package:kinlines/features/dates/presentation/dates_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/settings/presentation/phone_region_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'contacts_import_controller.g.dart';

/// The phone's contacts for the import list, read when the screen opens and
/// dropped when it closes (ADR-0016: nothing kept but what's picked).
@riverpod
Future<List<PhoneContactSummary>> phoneContacts(Ref ref) =>
    ref.watch(contactsSourceProvider).list();

/// Phone contact ids already in Circles (BR-CONTACT-02).
@riverpod
Stream<Set<String>> linkedPhoneContacts(Ref ref) =>
    ref.watch(peopleRepositoryProvider).watchLinkedPhoneContactIds();

/// Result of "Update from phone" (F-010 AC5/AC6).
sealed class UpdateFromPhone {
  const new();
}

class UpdateAdded extends UpdateFromPhone {
  const new(this.count);

  /// New methods plus the birthday, if added.
  final int count;
}

class UpdateNothingNew extends UpdateFromPhone {
  const new();
}

/// The contact was deleted from the phone (AC6).
class UpdateContactGone extends UpdateFromPhone {
  const new();
}

class UpdateNoAccess extends UpdateFromPhone {
  const new();
}

/// Import and update from phone contacts (F-010).
@Riverpod(keepAlive: true)
class ContactsImportController extends _$ContactsImportController {
  @override
  void build() {}

  Future<String?> _region() =>
      ref.read(phoneRegionControllerProvider.notifier).current();

  /// AC3: one person per picked contact, in [circleId], with methods,
  /// birthday and link. Contacts already in Circles are skipped
  /// (BR-CONTACT-02). Returns how many people were added.
  Future<int> importContacts(List<String> contactIds, String circleId) async {
    ref.countUsage(UsageKey.personImported);
    final source = ref.read(contactsSourceProvider);
    final linked = await ref
        .read(peopleRepositoryProvider)
        .watchLinkedPhoneContactIds()
        .first;
    var added = 0;
    for (final id in contactIds) {
      if (linked.contains(id)) continue;
      final contact = await source.get(id);
      if (contact == null) continue;
      final mapped = mapPhoneContact(
        contact,
        circleId: circleId,
        region: await _region(),
      );
      final person = await ref
          .read(peopleRepositoryProvider)
          .create(mapped.person);
      await saveImported(
        personId: person.id,
        contactId: id,
        methods: mapped.methods,
        birthday: mapped.birthday,
      );
      added++;
    }
    return added;
  }

  /// AC4: one contact mapped for the Add person form.
  Future<ImportedPerson?> mapForForm(String contactId, String circleId) async {
    final contact = await ref.read(contactsSourceProvider).get(contactId);
    if (contact == null) return null;
    return mapPhoneContact(
      contact,
      circleId: circleId,
      region: await _region(),
    );
  }

  /// Stores what an import adds to a just-created person.
  Future<void> saveImported({
    required String personId,
    required String contactId,
    required List<ContactMethodDraft> methods,
    StoredDate? birthday,
  }) async {
    ref.countUsage(UsageKey.personImported);
    if (methods.isNotEmpty) {
      await ref
          .read(contactMethodsRepositoryProvider)
          .saveAll(personId, methods);
    }
    if (birthday != null) {
      await ref
          .read(datesRepositoryProvider)
          .create(personId, DateDraft(kind: DateKind.birthday, date: birthday));
    }
    await ref
        .read(peopleRepositoryProvider)
        .linkPhoneContact(personId, contactId);
  }

  /// AC5 / BR-CONTACT-03: adds new numbers, emails, apps and a missing
  /// birthday; never changes or deletes anything.
  Future<UpdateFromPhone> updateFromPhone(Person person) async {
    final contactId = person.phoneContactId;
    if (contactId == null) return const UpdateContactGone();
    final source = ref.read(contactsSourceProvider);
    var access = await source.access();
    if (access == ContactsAccess.notAsked) {
      access = await source.requestAccess();
    }
    if (access != ContactsAccess.granted) return const UpdateNoAccess();
    final contact = await source.get(contactId);
    if (contact == null) return const UpdateContactGone();

    final mapped = mapPhoneContact(
      contact,
      circleId: person.circleId,
      region: await _region(),
    );
    final methodsRepo = ref.read(contactMethodsRepositoryProvider);
    final existing = await methodsRepo.watchMethods(person.id).first;
    final added = newMethodsFromPhone(
      existing: existing,
      incoming: mapped.methods,
      region: await _region(),
    );
    if (added.isNotEmpty) {
      await methodsRepo.saveAll(person.id, [
        ...existing.map(ContactMethodDraft.fromMethod),
        ...added,
      ]);
    }
    var count = added.length;
    final datesRepo = ref.read(datesRepositoryProvider);
    final dates = await datesRepo.watchDates(person.id).first;
    if (mapped.birthday case final StoredDate birthday
        when !dates.any((d) => d.kind == DateKind.birthday)) {
      await datesRepo.create(
        person.id,
        DateDraft(kind: DateKind.birthday, date: birthday),
      );
      count++;
    }
    await ref
        .read(peopleRepositoryProvider)
        .linkPhoneContact(person.id, contactId);
    return count == 0 ? const UpdateNothingNew() : UpdateAdded(count);
  }
}
