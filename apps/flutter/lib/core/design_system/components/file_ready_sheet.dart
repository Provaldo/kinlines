import 'package:kinlines/core/design_system/components/app_button.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Where a file the app made goes next (ADR-0021).
enum FileDestination { save, share }

/// "Your … is ready": Save to device · Share (· Cancel). Used by backups
/// (F-013) and exports (F-023). Pops a [FileDestination], or null.
///
/// Test ids: `sheet-<id>-ready` with `btn-<id>-save`, `btn-<id>-share` and,
/// with a [cancelLabel], `btn-<id>-cancel`.
class FileReadySheet extends StatelessWidget {
  const new({
    required this.id,
    required this.title,
    required this.help,
    required this.saveLabel,
    required this.shareLabel,
    this.cancelLabel,
    super.key,
  });

  /// `backup`, `export`: names the test ids.
  final String id;
  final String title;
  final String help;
  final String saveLabel;
  final String shareLabel;

  /// Null: no Cancel button (swiping the sheet away still cancels).
  final String? cancelLabel;

  /// Opens the sheet; the user's choice, or null when cancelled.
  static Future<FileDestination?> show(
    BuildContext context,
    FileReadySheet sheet,
  ) => showModalBottomSheet<FileDestination>(
    context: context,
    builder: (_) => sheet,
  );

  @override
  Widget build(BuildContext context) {
    final cancel = cancelLabel;
    return TestId(
      'sheet-$id-ready',
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.sm),
              Text(help),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                testId: 'btn-$id-save',
                label: saveLabel,
                icon: Icons.save_alt_rounded,
                expand: true,
                onPressed: () =>
                    Navigator.of(context).pop(FileDestination.save),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                testId: 'btn-$id-share',
                label: shareLabel,
                icon: Icons.share_outlined,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () =>
                    Navigator.of(context).pop(FileDestination.share),
              ),
              if (cancel != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  testId: 'btn-$id-cancel',
                  label: cancel,
                  variant: AppButtonVariant.text,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
