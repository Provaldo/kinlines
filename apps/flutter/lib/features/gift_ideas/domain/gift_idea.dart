import 'package:freezed_annotation/freezed_annotation.dart';

part 'gift_idea.freezed.dart';

/// An idea for a present for a person (F-022, glossary). Private
/// (BR-GIFT-04). [givenOn] is a local calendar **day** as a UTC-midnight
/// value; `null` = still an idea (BR-GIFT-01).
@freezed
abstract class GiftIdea with _$GiftIdea {
  const factory({
    required String id,
    required String personId,
    required String text,
    required DateTime createdAt,
    DateTime? givenOn,
  }) = _GiftIdea;

  const new _();

  bool get isGiven => givenOn != null;
}
