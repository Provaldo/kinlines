import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/backup/domain/backup_rules.dart';
import 'package:material_ui/material_ui.dart';

/// A full-screen "are you sure" for actions that erase data (BR-BACKUP-04,
/// BR-DATA-02): the action button works only after the user types [word].
/// Cancel is the default. Pops `true` when confirmed.
/// Test ids: [testId], `field-confirm-word`, `btn-confirm-action`,
/// `btn-confirm-cancel`, `btn-backup-first`.
class TypedConfirmScreen extends StatefulWidget {
  const new({
    required this.testId,
    required this.title,
    required this.body,
    required this.word,
    required this.actionLabel,
    this.onBackUpFirst,
    super.key,
  });

  final String testId;
  final String title;
  final String body;
  final String word;
  final String actionLabel;

  /// Shows "Back up my current data first" when set.
  final Future<void> Function(BuildContext context)? onBackUpFirst;

  /// Shows the screen above everything; true when confirmed.
  static Future<bool> show(
    BuildContext context,
    TypedConfirmScreen screen,
  ) async =>
      await Navigator.of(context, rootNavigator: true).push<bool>(
        MaterialPageRoute(fullscreenDialog: true, builder: (_) => screen),
      ) ??
      false;

  @override
  State<TypedConfirmScreen> createState() => _TypedConfirmScreenState();
}

class _TypedConfirmScreenState extends State<TypedConfirmScreen> {
  final _typed = TextEditingController();
  var _matches = false;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _confirm() {
    // Read at tap time (conventions: forms).
    if (confirmationMatches(_typed.text, widget.word)) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = context.tokens.colors;
    final backUpFirst = widget.onBackUpFirst;
    return TestId(
      widget.testId,
      child: Scaffold(
        appBar: AppBar(
          leading: TestId(
            'btn-close',
            child: IconButton(
              icon: Icon(Icons.close_rounded, semanticLabel: l10n.lock_close),
              tooltip: l10n.lock_close,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: AppSizes.avatarMd,
                  color: c.error,
                ),
                const SizedBox(height: AppSpacing.lg),
                Semantics(
                  header: true,
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(widget.body),
                if (backUpFirst != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      testId: 'btn-backup-first',
                      label: l10n.backup_first,
                      icon: Icons.save_alt_rounded,
                      variant: AppButtonVariant.text,
                      onPressed: () => backUpFirst(context),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppTextField(
                  testId: 'field-confirm-word',
                  label: l10n.confirm_typeWord(widget.word),
                  controller: _typed,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (v) => setState(
                    () => _matches = confirmationMatches(v, widget.word),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  testId: 'btn-confirm-cancel',
                  label: l10n.backup_cancel,
                  variant: AppButtonVariant.secondary,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  testId: 'btn-confirm-action',
                  label: widget.actionLabel,
                  variant: AppButtonVariant.destructive,
                  expand: true,
                  onPressed: _matches ? _confirm : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
