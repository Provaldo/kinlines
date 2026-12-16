import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/install_key.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';

/// The usage server (ADR-0024, services/usage-api). The one host this app
/// ever connects to; [ReportKind] picks the path.
final usageEndpoint = Uri.https('kinlines-usage.provaldo.workers.dev');

/// The only class in the app that opens a network connection (ADR-0024,
/// threat model T20; tool/check_rules.dart enforces it). One POST to one
/// fixed HTTPS address, signed with this install's key; no redirects, no
/// retries, no cookies; only the status code is read.
class HttpUsageSender implements UsageSender {
  new({
    required this._key,
    Uri? endpoint,
    this._timeout = const Duration(seconds: 20),
  }) : _server = endpoint ?? usageEndpoint;

  final InstallKey _key;

  /// Scheme, host and port; the path comes from the [ReportKind].
  final Uri _server;
  final Duration _timeout;

  @override
  Future<UsageSendResult> send(
    Uint8List body, {
    ReportKind kind = ReportKind.usage,
  }) async {
    final String publicKey;
    final String signature;
    try {
      publicKey = await _key.publicKey();
      signature = await _key.sign(body);
    } on InstallKeyException catch (e) {
      AppLogger.error('usage: signing failed (${e.reason})');
      return UsageSendResult.refused;
    }

    final client = HttpClient()
      ..connectionTimeout = _timeout
      ..idleTimeout = Duration.zero
      ..userAgent = null
      ..autoUncompress = false;
    try {
      final request = await client
          .postUrl(_server.replace(path: kind.path))
          .timeout(_timeout);
      request
        ..followRedirects = false
        ..persistentConnection = false
        ..contentLength = body.length;
      request.headers
        ..set(HttpHeaders.contentTypeHeader, 'application/json')
        ..set('x-kinlines-key', publicKey)
        ..set('x-kinlines-signature', signature);
      request.add(body);
      final response = await request.close().timeout(_timeout);
      // Only the status matters; the body is never read.
      unawaited(response.drain<void>().catchError((_) {}));
      final status = response.statusCode;
      if (status == HttpStatus.created) return UsageSendResult.sent;
      AppLogger.info('usage: not stored, HTTP $status');
      if (status == HttpStatus.tooManyRequests || status >= 500) {
        return UsageSendResult.busy;
      }
      return UsageSendResult.refused;
    } on TimeoutException {
      return UsageSendResult.offline;
    } on IOException catch (e) {
      // SocketException, HandshakeException, HttpException: the type only.
      AppLogger.info('usage: not sent (${e.runtimeType})');
      return UsageSendResult.offline;
    } finally {
      client.close(force: true);
    }
  }
}
