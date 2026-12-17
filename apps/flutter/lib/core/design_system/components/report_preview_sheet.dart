import 'package:kinlines/core/design_system/components/app_button.dart';
import 'package:kinlines/core/design_system/components/app_card.dart';
import 'package:kinlines/core/design_system/components/app_sheet.dart';
import 'package:kinlines/core/design_system/components/app_text_field.dart';
import 'package:kinlines/core/design_system/components/test_id.dart';
import 'package:kinlines/core/design_system/tokens/app_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The texts of a [ReportPreviewSheet], in the app's language.
class ReportPreviewTexts {
  const new({
    required this.title,
    required this.notes,
    required this.showData,
    required this.notSent,
    required this.send,
    required this.sending,
    required this.cancel,
    this.commentLabel,
  });

  final String title;

  /// Muted paragraphs under the title: what is sent and what never is.
  final List<String> notes;
  final String showData;
  final String notSent;
  final String send;
  final String sending;
  final String cancel;

  /// With a label, an optional comment field above the data.
  final String? commentLabel;
}

/// "Before you send" (BR-USAGE-03, BR-CRASH-03): what is sent, the exact data
/// (collapsed), then Send / Cancel. Send stays here while sending; the sheet
/// closes with `true` only when the report was stored, else it says so and
/// the user can try again. Nothing is retried by itself.
///
/// Test ids, with [id] `usage` or `crash`: `sheet-<id>-preview`,
/// `<id>-preview-text`, `<id>-preview-data` (`<id>-preview-json`),
/// `field-<id>-comment`, `<id>-not-sent`, `btn-<id>-send`,
/// `btn-<id>-send-cancel`.
class ReportPreviewSheet extends StatefulWidget {
  const new({
    required this.id,
    required this.texts,
    required this.data,
    required this.send,
    this.summary,
    this.commentMaxLength,
    super.key,
  });

  final String id;
  final ReportPreviewTexts texts;

  /// A readable summary for the user, above the data.
  final String? summary;

  /// Exactly what is sent, given the comment typed so far ('' without one).
  final String Function(String comment) data;

  /// Sends that data; true when the server stored it.
  final Future<bool> Function(String data) send;
  final int? commentMaxLength;

  @override
  State<ReportPreviewSheet> createState() => _ReportPreviewSheetState();
}

class _ReportPreviewSheetState extends State<ReportPreviewSheet> {
  final _comment = TextEditingController();
  var _sending = false;
  var _failed = false;

  @override
  void initState() {
    super.initState();
    _comment.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _failed = false;
    });
    final sent = await widget.send(widget.data(_comment.text));
    if (!mounted) return;
    if (sent) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _sending = false;
      _failed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.id;
    final t = widget.texts;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final commentLabel = t.commentLabel;
    return TestId(
      'sheet-$id-preview',
      child: SingleChildScrollView(
        padding: sheetInsets(context) + const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(t.title, style: theme.textTheme.titleLarge),
            ),
            for (final (i, note) in t.notes.indexed) ...[
              SizedBox(height: i == 0 ? AppSpacing.sm : AppSpacing.xs),
              Text(note, style: muted),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (widget.summary case final summary?) ...[
              AppCard(
                testId: '$id-preview-text',
                child: SelectableText(summary),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (commentLabel != null) ...[
              AppTextField(
                testId: 'field-$id-comment',
                label: commentLabel,
                controller: _comment,
                multiline: true,
                maxLength: widget.commentMaxLength,
                enabled: !_sending,
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TestId(
              '$id-preview-data',
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(t.showData),
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SelectableText(
                      widget.data(_comment.text),
                      key: Key('$id-preview-json'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (_failed) ...[
              Semantics(
                liveRegion: true,
                child: Row(
                  key: Key('$id-not-sent'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(t.notSent, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppButton(
              testId: 'btn-$id-send',
              label: t.send,
              semanticLabel: _sending ? t.sending : null,
              icon: Icons.send_rounded,
              isLoading: _sending,
              expand: true,
              onPressed: _send,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              testId: 'btn-$id-send-cancel',
              label: t.cancel,
              variant: AppButtonVariant.text,
              expand: true,
              onPressed: _sending ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
