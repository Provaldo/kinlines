import 'dart:convert';

import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/sharer.dart';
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
}
