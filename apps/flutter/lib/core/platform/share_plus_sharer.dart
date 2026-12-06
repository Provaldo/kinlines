import 'dart:convert';

import 'package:circles/core/logging/app_logger.dart';
import 'package:circles/core/platform/sharer.dart';
import 'package:share_plus/share_plus.dart';

/// [Sharer] on `share_plus` (ADR-0019): the file is built in memory; the OS
/// share sheet decides where it goes. Circles uploads nothing (BR-CARD-02).
class SharePlusSharer implements Sharer {
  const new();

  @override
  Future<void> shareCard({
    required String vcard,
    required String fileName,
    required String text,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          files: [
            XFile.fromData(
              utf8.encode(vcard),
              mimeType: 'text/x-vcard',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
        ),
      );
    } on Object catch (e) {
      // No card contents in the log.
      AppLogger.error('share: sharing a card failed', error: e);
    }
  }

  @override
  Future<void> shareText(String text) async {
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } on Object catch (e) {
      // No summary text in the log.
      AppLogger.error('share: sharing text failed', error: e);
    }
  }
}
