import 'dart:async';

import 'package:kinlines/core/platform/card_scanner.dart';
import 'package:kinlines/core/platform/incoming_cards.dart';
import 'package:material_ui/material_ui.dart';

/// A "viewfinder" with a button that scans [next] (F-015 widget tests).
/// [denied] simulates a refused camera permission.
class FakeCardScanner implements CardScanner {
  String next = '';
  bool denied = false;

  @override
  Widget build({
    required ValueChanged<String> onScan,
    required VoidCallback onDenied,
    required Widget denied,
  }) {
    if (this.denied) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onDenied());
      return denied;
    }
    return Center(
      child: TextButton(
        key: const Key('fake-scan'),
        onPressed: () => onScan(next),
        child: const SizedBox.square(dimension: 48),
      ),
    );
  }
}

/// `.vcf` files "opened with Circles" in tests.
class FakeIncomingCards implements IncomingCards {
  new({this.atStart});

  /// The file that launched the app.
  String? atStart;
  final _received = StreamController<String>.broadcast();

  void open(String vcard) => _received.add(vcard);

  @override
  Future<String?> initial() async {
    final text = atStart;
    atStart = null;
    return text;
  }

  @override
  Stream<String> get received => _received.stream;
}
