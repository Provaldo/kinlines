import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/contact_exchange/domain/card_rules.dart';
import 'package:kinlines/features/contact_exchange/presentation/card_qr_panel.dart';
import 'package:kinlines/features/contact_exchange/presentation/my_cards_controller.dart';
import 'package:kinlines/features/contact_methods/domain/contact_method.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_method_presentation.dart';
import 'package:kinlines/features/contact_methods/presentation/contact_methods_controller.dart';
import 'package:kinlines/features/people/domain/person.dart';
import 'package:kinlines/features/people/domain/person_rules.dart';
import 'package:kinlines/features/people/presentation/people_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Person page → Share contact (F-015 AC4): tick what to share, confirm
/// (BR-CARD-06), then QR or share sheet. Only the ticked details and the
/// name leave the app (BR-CARD-01). Test id: `screen-share-contact`.
class ShareContactScreen extends ConsumerStatefulWidget {
  const new({required this.personId, super.key});

  final String personId;

  @override
  ConsumerState<ShareContactScreen> createState() => _ShareContactState();
}

class _ShareContactState extends ConsumerState<ShareContactScreen> {
  /// Unticked method ids (everything starts ticked).
  final _unticked = <String>{};
  var _confirmed = false;
  var _showQr = false;

  /// BR-CARD-06: once per visit to this screen, naming the person.
  Future<bool> _confirm(Person person) async {
    if (_confirmed) return true;
    final l10n = context.l10n;
    final name = displayLabel(person);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(l10n.share_confirmTitle(name)),
        content: Text(l10n.share_confirmBody(name)),
        actions: [
          AppButton(
            testId: 'btn-share-cancel',
            label: l10n.common_cancel,
            variant: AppButtonVariant.text,
            onPressed: () => Navigator.of(dialog).pop(false),
          ),
          AppButton(
            testId: 'btn-share-confirm',
            label: l10n.share_confirm,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    return _confirmed = ok ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final person = ref.watch(personProvider(widget.personId)).value;
    final methods =
        ref.watch(contactMethodsProvider(widget.personId)).value ??
        const <ContactMethod>[];
    if (person == null) return const Scaffold();
    final picked = [
      for (final m in methods)
        if (!_unticked.contains(m.id)) m,
    ];
    final card = sharedFromPerson(person, picked);
    final canShare = card.methods.isNotEmpty;

    return TestId(
      'screen-share-contact',
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.share_contactTitle(displayLabel(person))),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(l10n.share_contactHelp),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final m in methods)
              TestId(
                'share-method-${m.id}',
                child: CheckboxListTile(
                  secondary: Icon(m.kind.icon),
                  title: Text(
                    m.value.isEmpty ? m.kind.label(context) : m.value,
                  ),
                  subtitle: Text(methodCaption(context, m)),
                  value: !_unticked.contains(m.id),
                  onChanged: (on) => setState(
                    () => (on ?? false)
                        ? _unticked.remove(m.id)
                        : _unticked.add(m.id),
                  ),
                ),
              ),
            if (!canShare)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(l10n.share_nothing),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppButton(
                    testId: 'btn-share-qr',
                    label: l10n.cards_showQr,
                    icon: Icons.qr_code_2_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: canShare
                        ? () async {
                            if (await _confirm(person)) {
                              setState(() => _showQr = true);
                            }
                          }
                        : null,
                  ),
                  AppButton(
                    testId: 'btn-share-sheet',
                    label: l10n.cards_share,
                    icon: Icons.share_outlined,
                    onPressed: canShare
                        ? () async {
                            if (!await _confirm(person) || !context.mounted) {
                              return;
                            }
                            await shareCard(context, ref, card);
                          }
                        : null,
                  ),
                ],
              ),
            ),
            if (_showQr && canShare)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: CardQrPanel(card: card),
              ),
          ],
        ),
      ),
    );
  }
}
