import 'dart:async';

import 'package:kinlines/features/gift_ideas/domain/gift_idea.dart';
import 'package:kinlines/features/gift_ideas/domain/gift_ideas_repository.dart';

/// In-memory [GiftIdeasRepository] for widget tests.
class FakeGiftIdeasRepository implements GiftIdeasRepository {
  final _ideas = <String, GiftIdea>{};
  final _deleted = <String>{};
  final _changes = StreamController<void>.broadcast();
  var _seq = 0;
  DateTime now = DateTime.utc(2026, 12);

  List<GiftIdea> get all => [
    for (final i in _ideas.values)
      if (!_deleted.contains(i.id)) i,
  ];

  List<GiftIdea> of(String personId) => [
    for (final i in all)
      if (i.personId == personId) i,
  ];

  /// Adds an idea directly (test setup).
  GiftIdea seed(String personId, String text, {DateTime? givenOn}) {
    final idea = GiftIdea(
      id: 'gift-${_seq++}',
      personId: personId,
      text: text,
      givenOn: givenOn,
      createdAt: now.add(Duration(seconds: _seq)),
    );
    _ideas[idea.id] = idea;
    _changes.add(null);
    return idea;
  }

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<GiftIdea>> watchIdeas(String personId) =>
      _watch(() => of(personId));

  @override
  Stream<List<GiftIdea>> watchAll() => _watch(() => all);

  @override
  Future<GiftIdea> create(String personId, String text) async =>
      seed(personId, text);

  @override
  Future<void> updateText(String id, String text) async {
    _ideas[id] = _ideas[id]!.copyWith(text: text);
    _changes.add(null);
  }

  @override
  Future<void> setGiven(String id, DateTime? day) async {
    _ideas[id] = _ideas[id]!.copyWith(givenOn: day);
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
