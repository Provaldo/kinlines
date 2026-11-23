import 'package:freezed_annotation/freezed_annotation.dart';

part 'fact.freezed.dart';

/// Fact types (data-model.md). The declaration order is the display order
/// (BR-FACT-02); stored by [key].
enum FactType {
  nickname('nickname'),
  insideJoke('inside_joke'),
  occupation('occupation'),
  education('education'),
  dream('dream'),
  fear('fear'),
  hope('hope'),
  habit('habit'),
  like('like'),
  dislike('dislike'),
  health('health'),
  importantInfo('important_info'),
  other('other');

  new(this.key);

  final String key;

  static FactType fromKey(String key) =>
      values.firstWhere((t) => t.key == key, orElse: () => FactType.other);
}

/// A typed piece of knowledge about a person (glossary).
@freezed
abstract class Fact with _$Fact {
  const factory({
    required String id,
    required String personId,
    required FactType type,
    required String body,
    required DateTime createdAt,
    String? title,
    @Default(false) bool pinned,

    /// Hidden until revealed (BR-FACT-03).
    @Default(false) bool sensitive,
  }) = _Fact;
}

/// User input for creating or editing a fact.
@freezed
abstract class FactDraft with _$FactDraft {
  const factory({
    required FactType type,
    required String body,
    String? title,
    @Default(false) bool pinned,
    @Default(false) bool sensitive,
  }) = _FactDraft;

  factory fromFact(Fact f) => FactDraft(
    type: f.type,
    body: f.body,
    title: f.title,
    pinned: f.pinned,
    sensitive: f.sensitive,
  );
}
