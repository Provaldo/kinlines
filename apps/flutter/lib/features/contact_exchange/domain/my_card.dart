import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/dates/domain/important_date.dart';

part 'my_card.freezed.dart';

/// One of the user's own cards (F-015), e.g. "Work". Methods reuse F-010's
/// drafts (no ids; `isPrimary` marks the main number / email).
@freezed
abstract class MyCard with _$MyCard {
  const factory({
    required String id,
    required String label,
    required String firstName,
    required int sortOrder,
    String? lastName,
    String? title,
    String? company,
    String? note,
    @Default(<ContactMethodDraft>[]) List<ContactMethodDraft> methods,
    @Default(false) bool isDefault,
  }) = _MyCard;
}

/// User input for creating or editing a card.
@freezed
abstract class MyCardDraft with _$MyCardDraft {
  const factory({
    required String label,
    required String firstName,
    String? lastName,
    String? title,
    String? company,
    String? note,
    @Default(<ContactMethodDraft>[]) List<ContactMethodDraft> methods,
  }) = _MyCardDraft;

  factory fromCard(MyCard c) => MyCardDraft(
    label: c.label,
    firstName: c.firstName,
    lastName: c.lastName,
    title: c.title,
    company: c.company,
    note: c.note,
    methods: c.methods,
  );
}

/// What a QR code or `.vcf` carries (BR-CARD-01): never notes, facts,
/// dates, interactions, important people or circle.
@freezed
abstract class SharedCard with _$SharedCard {
  const factory({
    required String firstName,
    String? lastName,
    String? title,
    String? company,

    /// My card only ("What I do").
    String? note,
    @Default(<ContactMethodDraft>[]) List<ContactMethodDraft> methods,

    /// Export only (F-023): a person's birthday, year optional.
    StoredDate? birthday,
  }) = _SharedCard;

  const new _();

  String get fullName => [firstName, ?lastName].join(' ');
}
