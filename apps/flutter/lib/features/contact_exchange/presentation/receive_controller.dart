import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/domain/receive_rules.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/contacts_import/domain/import_rules.dart';
import 'package:kinlines/features/facts/presentation/facts_controller.dart';
import 'package:kinlines/features/people/data/people_providers.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/settings/presentation/phone_region_controller.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'receive_controller.g.dart';

/// The person a received card matches, if any (BR-CARD-03, AC8).
@riverpod
Future<Person?> receivedMatch(Ref ref, SharedCard card) async {
  final region = await ref
      .read(phoneRegionControllerProvider.notifier)
      .current();
  final living = await ref
      .read(contactMethodsRepositoryProvider)
      .livingMethods();
  final id = matchPerson(card, living, region: region);
  if (id == null) return null;
  return await ref.read(peopleRepositoryProvider).watchPerson(id).first;
}

/// "Met at" used last today, prefilled for the next card (Flow 5: several
/// people at the same event). In memory only.
@Riverpod(keepAlive: true)
class LastMetWhere extends _$LastMetWhere {
  @override
  ({String where, DateTime day})? build() => null;

  void remember(String where, DateTime day) =>
      state = where.trim().isEmpty ? null : (where: where.trim(), day: day);
}

/// Adds or merges received cards (F-015 AC7, AC8).
@Riverpod(keepAlive: true)
class ReceiveController extends _$ReceiveController {
  @override
  void build() {}

  /// AC7: a new person with [card]'s ticked methods, an occupation fact and
  /// where / when we met. Returns the person.
  Future<Person> add(
    SharedCard card, {
    required String circleId,
    required DateTime metOn,
    String? metWhere,
  }) async {
    ref.countUsage(UsageKey.cardReceived);
    final r = receivedPerson(
      card,
      circleId: circleId,
      metOn: metOn,
      metWhere: metWhere,
    );
    final person = await ref.read(peopleRepositoryProvider).create(r.person);
    if (r.methods.isNotEmpty) {
      await ref
          .read(contactMethodsRepositoryProvider)
          .saveAll(person.id, r.methods);
    }
    if (r.occupation case final fact?) {
      await ref.read(factsRepositoryProvider).create(person.id, fact);
    }
    return person;
  }

  /// AC8 / BR-CONTACT-03: adds what [card] has that [person] doesn't; never
  /// changes or removes anything. Returns how many details were added.
  Future<int> update(Person person, SharedCard card) async {
    final region = await ref
        .read(phoneRegionControllerProvider.notifier)
        .current();
    final repo = ref.read(contactMethodsRepositoryProvider);
    final existing = await repo.watchMethods(person.id).first;
    final added = newMethodsFromPhone(
      existing: existing,
      incoming: card.methods,
      region: region,
    );
    if (added.isNotEmpty) {
      await repo.saveAll(person.id, [
        ...existing.map(ContactMethodDraft.fromMethod),
        ...added,
      ]);
    }
    return added.length;
  }
}
