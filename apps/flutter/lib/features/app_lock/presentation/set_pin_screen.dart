import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/app_lock/presentation/pin_entry.dart';
import 'package:material_ui/material_ui.dart';

/// Choose a PIN (F-012 AC1); pops the new PIN, or null when closed.
/// Test id: `screen-set-pin`.
class SetPinScreen extends StatelessWidget {
  const new({super.key});

  /// Shows the screen above everything and returns the chosen PIN.
  static Future<String?> show(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push<String>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const SetPinScreen(),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TestId(
      'screen-set-pin',
      child: Scaffold(
        appBar: AppBar(
          leading: TestId(
            'btn-close',
            child: IconButton(
              icon: Icon(Icons.close_rounded, semanticLabel: l10n.lock_close),
              tooltip: l10n.lock_close,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: NewPinEntry(
                title: l10n.pin_setTitle,
                onDone: (pin) async => Navigator.of(context).pop(pin),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
