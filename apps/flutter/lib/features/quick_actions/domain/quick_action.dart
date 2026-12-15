import 'package:kinlines/features/interactions/domain/interaction.dart';

/// One-tap ways to reach a person (F-011), in BR-QA-01 base order: call,
/// SMS, email, then the apps A–Z.
enum QuickActionKind {
  call,
  sms,
  email,
  facebook,
  instagram,
  linkedin,
  messenger,
  signal,
  telegram,
  viber,
  whatsapp;

  /// BR-QA-02: what logging this action records.
  Medium get medium => switch (this) {
    call => Medium.call,
    email => Medium.email,
    instagram || facebook || linkedin => Medium.socialMedia,
    sms ||
    whatsapp ||
    viber ||
    signal ||
    telegram ||
    messenger => Medium.message,
  };

  /// Test id `qa-<kind>` (components.md).
  String get testId => 'qa-$name';
}

/// An action that can be taken now for a person.
class QuickAction {
  const new({required this.kind, required this.target, this.preferred = false});

  final QuickActionKind kind;

  /// International number (call / SMS may use the number as entered when
  /// it can't be normalized), email address, or handle / link.
  final String target;

  /// One of the person's preferred ways (F-008).
  final bool preferred;
}
