import 'package:kinlines/core/platform/launcher.dart';

/// Records opened links and pretends the apps with [installedSchemes] are
/// installed (F-011 widget tests, ADR-0017).
class FakeLauncher implements Launcher {
  new({Set<String>? installedSchemes, this.opens = true})
    : installedSchemes =
          installedSchemes ??
          {
            'tel',
            'sms',
            'mailto',
            'whatsapp',
            'viber',
            'sgnl',
            'tg',
            'instagram',
            'fb-messenger',
            'fb',
            'linkedin',
          };

  final Set<String> installedSchemes;

  /// What [open] answers.
  bool opens;
  final opened = <Uri>[];

  @override
  Future<bool> canOpen(Uri uri) async => installedSchemes.contains(uri.scheme);

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return opens;
  }
}
