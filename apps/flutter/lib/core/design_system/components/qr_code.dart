import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart' as qr;

/// A QR code for [data] (F-015, ADR-0019): always the light theme's dark
/// text color on its surface, in both themes (scanners need the contrast),
/// with a quiet zone. Test id pattern: `qr-<name>`.
class QrCode extends StatelessWidget {
  const new({
    required this.testId,
    required this.data,
    required this.semanticLabel,
    super.key,
  });

  final String testId;
  final String data;

  /// Read by screen readers ("QR code with Ann's card").
  final String semanticLabel;

  /// Largest QR version phones still read comfortably from a screen
  /// (BR-CARD-05).
  static const maxReadableVersion = 15;

  /// Whether [data] fits a readable QR code (BR-CARD-05).
  static bool fits(String data) {
    try {
      return _encode(data).typeNumber <= maxReadableVersion;
    } on qr.InputTooLongException {
      return false;
    }
  }

  static qr.QrCode _encode(String data) =>
      qr.QrCode(payload: qr.QrPayload.fromString(data));

  @override
  Widget build(BuildContext context) => TestId(
    testId,
    child: Semantics(
      image: true,
      label: semanticLabel,
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.light.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: CustomPaint(painter: _QrPainter(qr.QrImage(_encode(data)))),
        ),
      ),
    ),
  );
}

class _QrPainter extends CustomPainter {
  new(this.image);

  final qr.QrImage image;

  /// Modules of empty border around the code (the QR "quiet zone").
  static const _quiet = 4;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide / (image.moduleCount + _quiet * 2);
    final paint = Paint()
      ..color = AppColors.light.onSurface
      ..isAntiAlias = false;
    for (var y = 0; y < image.moduleCount; y++) {
      for (var x = 0; x < image.moduleCount; x++) {
        if (image.isDark(y, x)) {
          // Slight overlap so no hairline gaps show between modules.
          canvas.drawRect(
            Rect.fromLTWH(
              (x + _quiet) * cell,
              (y + _quiet) * cell,
              cell + 0.5,
              cell + 0.5,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}
