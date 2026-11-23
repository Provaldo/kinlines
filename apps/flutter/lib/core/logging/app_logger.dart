import 'dart:developer' as developer;

/// The only logging entry point. NEVER pass personal data (names, notes,
/// phone numbers) — log ids, counts and error types only.
abstract final class AppLogger {
  static void info(String message, {String tag = 'circles'}) =>
      developer.log(message, name: tag);

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String tag = 'circles',
  }) => developer.log(
    message,
    name: tag,
    level: 1000,
    error: error,
    stackTrace: stackTrace,
  );
}
