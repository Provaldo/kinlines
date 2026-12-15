import 'package:kinlines/features/quick_actions/domain/quick_action.dart';

/// Every link format of ADR-0017 in one place: what opens an app, and what
/// tells whether it's installed. Apps change formats; fix them here.
class QuickActionLinks {
  const new();

  static String _digits(String number) =>
      number.replaceAll(RegExp('[^0-9]'), '');

  static String _handle(String h) => h.trim().replaceFirst(RegExp('^@'), '');

  /// A pasted profile link (`https://…` or `instagram.com/…`), else null.
  static Uri? _asLink(String value) {
    final v = value.trim();
    if (v.startsWith('http://') || v.startsWith('https://')) {
      return Uri.tryParse(v);
    }
    if (RegExp(r'^[\w-]+(\.[\w-]+)+/').hasMatch(v)) {
      return Uri.tryParse('https://$v');
    }
    return null;
  }

  /// The link that opens [kind] for [target] (see `QuickAction.target`).
  Uri open(QuickActionKind kind, String target) {
    final t = target.trim();
    final isNumber = t.startsWith('+');
    return switch (kind) {
      QuickActionKind.call => Uri(scheme: 'tel', path: t),
      QuickActionKind.sms => Uri(scheme: 'sms', path: t),
      QuickActionKind.email => Uri(scheme: 'mailto', path: t),
      QuickActionKind.whatsapp => Uri.parse('https://wa.me/${_digits(t)}'),
      QuickActionKind.viber => Uri.parse(
        'viber://chat?number=${Uri.encodeQueryComponent('+${_digits(t)}')}',
      ),
      QuickActionKind.signal => Uri.parse(
        'https://signal.me/#p/+${_digits(t)}',
      ),
      QuickActionKind.telegram =>
        isNumber
            ? Uri.parse('tg://resolve?phone=${_digits(t)}')
            : Uri.parse('tg://resolve?domain=${_handle(t)}'),
      QuickActionKind.instagram =>
        _asLink(t) ?? Uri.parse('https://ig.me/m/${_handle(t)}'),
      QuickActionKind.messenger =>
        _asLink(t) ?? Uri.parse('https://m.me/${_handle(t)}'),
      QuickActionKind.facebook =>
        _asLink(t) ?? Uri.parse('https://www.facebook.com/${_handle(t)}'),
      QuickActionKind.linkedin =>
        _asLink(t) ?? Uri.parse('https://www.linkedin.com/in/${_handle(t)}'),
    };
  }

  /// A link of the app's own scheme, to ask the OS whether it can open it.
  /// These schemes are listed in the Android manifest `<queries>` and iOS
  /// `LSApplicationQueriesSchemes`.
  Uri detect(QuickActionKind kind) => Uri.parse(switch (kind) {
    QuickActionKind.call => 'tel:+300000000',
    QuickActionKind.sms => 'sms:+300000000',
    QuickActionKind.email => 'mailto:a@example.com',
    QuickActionKind.whatsapp => 'whatsapp://send',
    QuickActionKind.viber => 'viber://chat',
    QuickActionKind.signal => 'sgnl://signal.me',
    QuickActionKind.telegram => 'tg://resolve',
    QuickActionKind.instagram => 'instagram://app',
    QuickActionKind.messenger => 'fb-messenger://',
    QuickActionKind.facebook => 'fb://',
    QuickActionKind.linkedin => 'linkedin://',
  });
}
