import 'package:freezed_annotation/freezed_annotation.dart';

part 'contact_method.freezed.dart';

/// How a person can be reached (F-010, data-model.md `ContactMethod`).
/// Stored by [key].
enum ContactKind {
  phone('phone'),
  email('email'),
  whatsapp('whatsapp'),
  viber('viber'),
  signal('signal'),
  telegram('telegram'),
  instagram('instagram'),
  messenger('messenger'),
  facebook('facebook'),
  linkedin('linkedin'),
  other('other');

  new(this.key);

  final String key;

  static ContactKind fromKey(String key) =>
      values.firstWhere((k) => k.key == key, orElse: () => ContactKind.other);

  /// Chat apps that use a phone number; without a value they use the primary
  /// mobile number (F-010). Telegram also accepts a username.
  bool get usesNumber => switch (this) {
    whatsapp || viber || signal || telegram => true,
    _ => false,
  };

  /// "+ Other app" kinds (everything but phone and email).
  bool get isApp => this != phone && this != email;

  /// Phone and email have labels and one primary each.
  bool get hasPrimary => this == phone || this == email;
}

/// Labels of phones and emails. Stored by [key]; [ContactKind.other] stores
/// a free-text label instead.
enum MethodLabel {
  mobile('mobile'),
  home('home'),
  work('work'),
  other('other');

  new(this.key);

  final String key;

  static MethodLabel? fromKey(String? key) =>
      values.where((l) => l.key == key).firstOrNull;
}

/// A stored number, email, handle or link of a person.
@freezed
abstract class ContactMethod with _$ContactMethod {
  const factory({
    required String id,
    required String personId,
    required ContactKind kind,

    /// As entered (BR-CONTACT-04). Empty for a number-based app that uses
    /// the primary mobile number.
    required String value,

    /// [MethodLabel.key] for phone / email; free text for other.
    String? label,
    @Default(false) bool isPrimary,
  }) = _ContactMethod;
}

/// One method in the person form. [id] is null for a new one.
@freezed
abstract class ContactMethodDraft with _$ContactMethodDraft {
  const factory({
    required ContactKind kind,
    required String value,
    String? id,
    String? label,
    @Default(false) bool isPrimary,
  }) = _ContactMethodDraft;

  factory fromMethod(ContactMethod m) => ContactMethodDraft(
    id: m.id,
    kind: m.kind,
    value: m.value,
    label: m.label,
    isPrimary: m.isPrimary,
  );
}
