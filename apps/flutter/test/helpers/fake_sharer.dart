import 'package:circles/core/platform/sharer.dart';

/// Records what would have been shared (F-015 widget tests).
class FakeSharer implements Sharer {
  final shared = <({String vcard, String fileName, String text})>[];

  @override
  Future<void> shareCard({
    required String vcard,
    required String fileName,
    required String text,
  }) async => shared.add((vcard: vcard, fileName: fileName, text: text));

  /// Plain texts shared (F-017).
  final texts = <String>[];

  @override
  Future<void> shareText(String text) async => texts.add(text);
}
