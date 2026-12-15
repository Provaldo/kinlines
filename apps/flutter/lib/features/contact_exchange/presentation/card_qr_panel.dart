import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:kinlines/features/contact_exchange/domain/my_card.dart';
import 'package:material_ui/material_ui.dart';

/// A card's QR code (BR-CARD-02) with a hint, or, when it's too big for a
/// readable code, a note pointing to Share (BR-CARD-05, AC10).
class CardQrPanel extends StatelessWidget {
  const new({required this.card, super.key});

  final SharedCard card;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final vcard = const VCardCodec().encode(card);
    final text = Theme.of(context).textTheme;
    if (!QrCode.fits(vcard)) {
      return AppCard(
        testId: 'card-qr-too-big',
        child: Row(
          children: [
            const Icon(Icons.qr_code_2_rounded),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(l10n.cards_tooBig, style: text.bodyMedium)),
          ],
        ),
      );
    }
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.qrMax),
          child: QrCode(
            testId: 'qr-card',
            data: vcard,
            semanticLabel: l10n.cards_qrLabel(card.fullName),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.cards_qrHelp,
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
      ],
    );
  }
}
