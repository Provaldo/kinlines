import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// The camera QR scanner (ADR-0019). Features get a widget from it, so tests
/// can swap in one that "scans" a given text.
abstract interface class CardScanner {
  /// A live viewfinder. [onScan] gets each QR code's text; [onDenied] runs
  /// when the camera permission is refused.
  Widget build({
    required ValueChanged<String> onScan,
    required VoidCallback onDenied,
    required Widget denied,
  });
}

/// [CardScanner] on `mobile_scanner`: bundled ML Kit on Android, Apple Vision
/// on iOS; on-device, and the app has no network permission (ADR-0019).
class MobileScannerCardScanner implements CardScanner {
  const new();

  @override
  Widget build({
    required ValueChanged<String> onScan,
    required VoidCallback onDenied,
    required Widget denied,
  }) => MobileScanner(
    onDetect: (capture) {
      for (final b in capture.barcodes) {
        if (b.rawValue case final String text) {
          onScan(text);
          return;
        }
      }
    },
    errorBuilder: (context, error) {
      if (error.errorCode == MobileScannerErrorCode.permissionDenied) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onDenied());
      }
      return denied;
    },
  );
}
