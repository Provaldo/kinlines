import 'package:kinlines/core/logging/app_logger.dart';
import 'package:kinlines/core/platform/launcher.dart';
import 'package:url_launcher/url_launcher.dart';

/// [Launcher] on `url_launcher` (ADR-0017). Links open in the other app,
/// never in an in-app browser.
class UrlLauncherLauncher implements Launcher {
  const new();

  @override
  Future<bool> canOpen(Uri uri) async {
    try {
      return await canLaunchUrl(uri);
    } on Object catch (e) {
      AppLogger.error('launcher: canOpen failed for ${uri.scheme}', error: e);
      return false;
    }
  }

  @override
  Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Object catch (e) {
      // Only the scheme is logged: the rest is a number or handle.
      AppLogger.error('launcher: open failed for ${uri.scheme}', error: e);
      return false;
    }
  }
}
