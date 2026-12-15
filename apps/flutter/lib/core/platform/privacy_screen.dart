import 'package:flutter/services.dart';
import 'package:kinlines/core/logging/app_logger.dart';

/// Hides the app's content in the recent-apps screen (BR-LOCK-07,
/// ADR-0020). Overridden in tests with a fake.
abstract interface class PrivacyScreen {
  Future<void> setHidden({required bool hidden});
}

/// Android: `setRecentsScreenshotEnabled(false)` on 13+, `FLAG_SECURE` on
/// older versions (`MainActivity.kt`). iOS: a cover view in the scene
/// delegate.
class ChannelPrivacyScreen implements PrivacyScreen {
  const new();

  static const _channel = MethodChannel('app.kinlines/device');

  @override
  Future<void> setHidden({required bool hidden}) async {
    try {
      await _channel.invokeMethod<void>('setHideInRecents', hidden);
    } on MissingPluginException {
      // No handler on this platform yet.
    } on PlatformException catch (e) {
      AppLogger.error('device: hide in recents failed', error: e);
    }
  }
}
