import 'dart:async';

import 'package:flutter/services.dart';
import 'package:kinlines/core/logging/app_logger.dart';

/// `.vcf` files other apps open with Circles (F-015 AC6, ADR-0019): Android
/// intent filters and iOS document types, delivered over the
/// `app.kinlines/incoming` channel as the file's text.
abstract interface class IncomingCards {
  /// The file that launched the app, if any (asked once at startup).
  Future<String?> initial();

  /// Files opened while the app runs.
  Stream<String> get received;
}

class ChannelIncomingCards implements IncomingCards {
  new() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'received' && call.arguments is String) {
        _received.add(call.arguments as String);
      }
    });
  }

  static const _channel = MethodChannel('app.kinlines/incoming');
  final _received = StreamController<String>.broadcast();

  @override
  Future<String?> initial() async {
    try {
      return await _channel.invokeMethod<String>('initial');
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      // No file contents in the log.
      AppLogger.error('incoming: reading the opened file failed', error: e);
      return null;
    }
  }

  @override
  Stream<String> get received => _received.stream;
}
