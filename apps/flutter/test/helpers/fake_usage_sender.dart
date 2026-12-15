import 'dart:convert';
import 'dart:typed_data';

import 'package:kinlines/features/usage/domain/usage_sender.dart';

/// Records what would have been sent to the usage server (F-017 change 7)
/// and answers with [results] in turn, then [result].
class FakeUsageSender implements UsageSender {
  final sent = <String>[];

  /// Answers for the next calls, first first.
  final results = <UsageSendResult>[];

  /// The answer once [results] is used up.
  UsageSendResult result = UsageSendResult.sent;

  @override
  Future<UsageSendResult> send(Uint8List body) async {
    sent.add(utf8.decode(body));
    return results.isEmpty ? result : results.removeAt(0);
  }
}
