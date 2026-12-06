import 'dart:developer' as developer;

import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';

/// The only logging entry point. NEVER pass personal data (names, notes,
/// phone numbers) — log ids, counts and error types only.
abstract final class AppLogger {
  static void info(String message, {String tag = 'circles'}) =>
      developer.log(message, name: tag);

  /// The full [error] goes to the debugger only. Every build (release too)
  /// also prints one line to the device log with the error's kind
  /// ([errorKind]: type and code, never its text, which can hold SQL with a
  /// backup password or personal data), so a failure on a phone without a
  /// debugger can still be told apart (ISSUE-017).
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String tag = 'circles',
  }) {
    developer.log(
      message,
      name: tag,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
    debugPrint(
      '[$tag] $message${error == null ? '' : ' (${errorKind(error)})'}',
    );
  }

  /// What kind of error, without its message: e.g. `SqliteException 1`.
  static String errorKind(Object error) => switch (error) {
    SqliteException(:final extendedResultCode) =>
      'SqliteException $extendedResultCode',
    _ => error.runtimeType.toString(),
  };
}
