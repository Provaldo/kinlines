import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/platform/install_key.dart';
import 'package:kinlines/features/usage/data/http_usage_sender.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';

class _FakeKey implements InstallKey {
  bool fail = false;
  final signed = <Uint8List>[];

  @override
  Future<String> publicKey() async =>
      fail ? throw const InstallKeyException('KeyStoreException') : 'PUBKEY';

  @override
  Future<String> sign(Uint8List data) async {
    signed.add(data);
    return 'SIG${data.length}';
  }

  @override
  Future<void> delete() async {}
}

/// F-017 change 7, ADR-0024: one signed POST, only the status is read.
void main() {
  late HttpServer server;
  late _FakeKey key;
  final requests =
      <({String method, String path, HttpHeaders headers, List<int> body})>[];
  var status = HttpStatus.created;
  String? redirectTo;

  setUp(() async {
    requests.clear();
    status = HttpStatus.created;
    redirectTo = null;
    key = _FakeKey();
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final body = await request.fold<List<int>>([], (a, b) => a..addAll(b));
        requests.add((
          method: request.method,
          path: request.uri.path,
          headers: request.headers,
          body: body,
        ));
        if (redirectTo != null) {
          request.response
            ..statusCode = HttpStatus.found
            ..headers.set(HttpHeaders.locationHeader, redirectTo!);
        } else {
          request.response.statusCode = status;
          if (status != HttpStatus.created) {
            request.response.write('{"code":"invalid","message":"x"}');
          }
        }
        await request.response.close();
      });
  });

  tearDown(() => server.close(force: true));

  HttpUsageSender sender({Duration timeout = const Duration(seconds: 5)}) =>
      HttpUsageSender(
        key: key,
        endpoint: Uri.http('127.0.0.1:${server.port}'),
        timeout: timeout,
      );

  final body = Uint8List.fromList(utf8.encode('{\n  "format": 1\n}'));

  test('production sends only to the usage server, over HTTPS', () {
    expect(usageEndpoint.scheme, 'https');
    expect(usageEndpoint.host, 'kinlines-usage.provaldo.workers.dev');
    expect(ReportKind.usage.path, '/v1/reports');
    expect(ReportKind.crashes.path, '/v1/crashes');
  });

  test(
    'F-025: a crash report goes to /v1/crashes, signed the same way',
    () async {
      expect(
        await sender().send(body, kind: ReportKind.crashes),
        UsageSendResult.sent,
      );
      final r = requests.single;
      expect(r.path, '/v1/crashes');
      expect(r.headers.value('x-kinlines-signature'), 'SIG${body.length}');
    },
  );

  test(
    'AC18 one POST with the exact bytes, the key and the signature',
    () async {
      expect(await sender().send(body), UsageSendResult.sent);
      final r = requests.single;
      expect(r.method, 'POST');
      expect(r.path, '/v1/reports');
      expect(r.body, body);
      expect(r.headers.contentType?.mimeType, 'application/json');
      expect(r.headers.value('x-kinlines-key'), 'PUBKEY');
      expect(r.headers.value('x-kinlines-signature'), 'SIG${body.length}');
      expect(key.signed.single, body, reason: 'signed over the exact bytes');
      // Nothing that identifies the phone or app beyond the report itself.
      expect(r.headers.value(HttpHeaders.userAgentHeader), isNull);
      expect(r.headers.value(HttpHeaders.cookieHeader), isNull);
    },
  );

  for (final (code, expected) in [
    (HttpStatus.badRequest, UsageSendResult.refused),
    (HttpStatus.unauthorized, UsageSendResult.refused),
    (HttpStatus.requestEntityTooLarge, UsageSendResult.refused),
    (HttpStatus.tooManyRequests, UsageSendResult.busy),
    (HttpStatus.internalServerError, UsageSendResult.busy),
  ]) {
    test('AC19 HTTP $code is $expected, sent once, not retried', () async {
      status = code;
      expect(await sender().send(body), expected);
      expect(requests, hasLength(1));
    });
  }

  test('a redirect is never followed', () async {
    redirectTo = 'http://127.0.0.1:${server.port}/elsewhere';
    expect(await sender().send(body), UsageSendResult.refused);
    expect(requests.map((r) => r.path), ['/v1/reports']);
  });

  test('AC19 no server: offline, nothing thrown', () async {
    final port = server.port;
    await server.close(force: true);
    final offline = HttpUsageSender(
      key: key,
      endpoint: Uri.http('127.0.0.1:$port'),
      timeout: const Duration(seconds: 2),
    );
    expect(await offline.send(body), UsageSendResult.offline);
  });

  test('no key: refused before any connection', () async {
    key.fail = true;
    expect(await sender().send(body), UsageSendResult.refused);
    expect(requests, isEmpty);
  });
}
