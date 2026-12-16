import 'dart:typed_data';

/// How sending a usage report ended (F-017 change 7). Every outcome but
/// [sent] shows the same "Couldn't send" message and keeps the answers.
enum UsageSendResult {
  /// Stored by the server (201).
  sent,

  /// No connection, no answer in time, or the secure connection failed.
  offline,

  /// The server is busy or limiting requests (429, 5xx): try again later.
  busy,

  /// The server refused the report (4xx, a redirect) or it couldn't be
  /// signed. Not the user's fault; nothing to retry by itself.
  refused,
}

/// What is sent, and so where (services/usage-api).
enum ReportKind {
  /// F-017 usage report: `POST /v1/reports`.
  usage('/v1/reports'),

  /// F-025 crash report (ADR-0028): `POST /v1/crashes`.
  crashes('/v1/crashes');

  new(this.path);

  final String path;
}

/// Sends one report, only when the user taps Send (BR-USAGE-03,
/// BR-CRASH-03, ADR-0024). Never retries, never runs in the background.
abstract interface class UsageSender {
  /// Sends [body] (the report's JSON, UTF-8) exactly as given.
  Future<UsageSendResult> send(
    Uint8List body, {
    ReportKind kind = ReportKind.usage,
  });
}
