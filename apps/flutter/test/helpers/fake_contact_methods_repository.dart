import 'dart:async';

import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/domain/contact_methods_repository.dart';

/// In-memory [ContactMethodsRepository]; same ordering as the drift one.
class FakeContactMethodsRepository implements ContactMethodsRepository {
  final _methods = <ContactMethod>[];
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  List<ContactMethod> of(String personId) =>
      _sorted(_methods.where((m) => m.personId == personId));

  static List<ContactMethod> _sorted(Iterable<ContactMethod> methods) {
    final list = methods.toList();
    final order = {for (final (i, m) in list.indexed) m.id: i};
    return list..sort((a, b) {
      final kind = a.kind.index.compareTo(b.kind.index);
      if (kind != 0) return kind;
      if (a.isPrimary != b.isPrimary) return a.isPrimary ? -1 : 1;
      return order[a.id]!.compareTo(order[b.id]!);
    });
  }

  /// Adds a method directly (test setup).
  ContactMethod seed(
    String personId,
    ContactKind kind,
    String value, {
    String? label,
    bool primary = false,
  }) {
    final m = ContactMethod(
      id: 'method-${_seq++}',
      personId: personId,
      kind: kind,
      value: value,
      label: label,
      isPrimary: primary,
    );
    _methods.add(m);
    _changes.add(null);
    return m;
  }

  @override
  Stream<List<ContactMethod>> watchMethods(String personId) async* {
    yield of(personId);
    await for (final _ in _changes.stream) {
      yield of(personId);
    }
  }

  /// Test people aren't deleted unless listed here.
  final deletedPeople = <String>{};

  @override
  Future<List<ContactMethod>> livingMethods() async => [
    for (final m in _methods)
      if (!deletedPeople.contains(m.personId)) m,
  ];

  @override
  Future<void> saveAll(String personId, List<ContactMethodDraft> drafts) async {
    final existing = {
      for (final m in _methods.where((m) => m.personId == personId)) m.id: m,
    };
    _methods.removeWhere((m) => m.personId == personId);
    for (final d in drafts) {
      if (d.id != null && !existing.containsKey(d.id)) continue;
      _methods.add(
        ContactMethod(
          id: d.id ?? 'method-${_seq++}',
          personId: personId,
          kind: d.kind,
          value: d.value,
          label: d.label,
          isPrimary: d.isPrimary,
        ),
      );
    }
    _changes.add(null);
  }
}
