import 'package:kinlines/core/database/database_providers.dart';
import 'package:kinlines/core/utils/clock_provider.dart';
import 'package:kinlines/features/contact_methods/data/drift_contact_methods_repository.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_methods_repository.dart';
import 'package:kinlines/features/usage/domain/usage.dart';
import 'package:kinlines/features/usage/presentation/usage_controller.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'contact_methods_controller.g.dart';

@Riverpod(keepAlive: true)
ContactMethodsRepository contactMethodsRepository(Ref ref) =>
    DriftContactMethodsRepository(
      ref.watch(appDatabaseProvider),
      ref.watch(clockProvider),
    );

/// A person's contact methods (reactive, ordered).
@riverpod
Stream<List<ContactMethod>> contactMethods(Ref ref, String personId) =>
    ref.watch(contactMethodsRepositoryProvider).watchMethods(personId);

/// Contact method edits (F-010). Drafts must be cleaned and validated first.
@Riverpod(keepAlive: true)
class ContactMethodsController extends _$ContactMethodsController {
  @override
  void build() {}

  Future<void> saveAll(String personId, List<ContactMethodDraft> drafts) {
    ref.countUsage(UsageKey.contactDetailsSaved);
    return ref.read(contactMethodsRepositoryProvider).saveAll(personId, drafts);
  }
}
