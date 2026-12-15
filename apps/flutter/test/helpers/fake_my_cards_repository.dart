import 'dart:async';

import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:kinlines/features/contact_exchange/domain/my_cards_repository.dart';

/// In-memory [MyCardsRepository] with the drift one's ordering and default.
class FakeMyCardsRepository implements MyCardsRepository {
  final _cards = <MyCard>[];
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;

  List<MyCard> get all => [
    ..._cards.where((c) => c.isDefault),
    ..._cards.where((c) => !c.isDefault),
  ];

  @override
  Stream<List<MyCard>> watchCards() async* {
    yield all;
    await for (final _ in _changes.stream) {
      yield all;
    }
  }

  @override
  Future<MyCard> create(MyCardDraft d) async {
    final card = MyCard(
      id: 'card-${_seq++}',
      label: d.label,
      firstName: d.firstName,
      lastName: d.lastName,
      title: d.title,
      company: d.company,
      note: d.note,
      methods: d.methods,
      isDefault: _cards.isEmpty,
      sortOrder: _cards.length,
    );
    _cards.add(card);
    _changes.add(null);
    return card;
  }

  void _replace(String id, MyCard Function(MyCard) f) {
    final i = _cards.indexWhere((c) => c.id == id);
    _cards[i] = f(_cards[i]);
    _changes.add(null);
  }

  @override
  Future<void> update(String id, MyCardDraft d) async => _replace(
    id,
    (c) => c.copyWith(
      label: d.label,
      firstName: d.firstName,
      lastName: d.lastName,
      title: d.title,
      company: d.company,
      note: d.note,
      methods: d.methods,
    ),
  );

  @override
  Future<void> setDefault(String id) async {
    for (var i = 0; i < _cards.length; i++) {
      _cards[i] = _cards[i].copyWith(isDefault: _cards[i].id == id);
    }
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    final wasDefault = _cards.firstWhere((c) => c.id == id).isDefault;
    _cards.removeWhere((c) => c.id == id);
    if (wasDefault && _cards.isNotEmpty) {
      _cards[0] = _cards[0].copyWith(isDefault: true);
    }
    _changes.add(null);
  }
}
