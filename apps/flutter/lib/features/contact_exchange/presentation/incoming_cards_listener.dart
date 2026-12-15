import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:kinlines/core/platform/platform_providers.dart';
import 'package:kinlines/core/router/app_router.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/contact_exchange/data/vcard_codec.dart';
import 'package:material_ui/material_ui.dart';

/// Opens New contact for `.vcf` files opened with Circles (F-015 AC6), at
/// startup and while running. Wraps the app shell.
class IncomingCardsListener extends ConsumerStatefulWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<IncomingCardsListener> createState() =>
      _IncomingCardsListenerState();
}

class _IncomingCardsListenerState extends ConsumerState<IncomingCardsListener> {
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    super.initState();
    final incoming = ref.read(incomingCardsProvider);
    _sub = incoming.received.listen(_open);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (await incoming.initial() case final String text) _open(text);
    });
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  void _open(String text) {
    if (!mounted) return;
    final cards = const VCardCodec().decode(text);
    if (cards.isEmpty) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(appSnackBar(message: context.l10n.received_unreadable));
      return;
    }
    unawaited(
      ref
          .read(appRouterProvider)
          .pushNamed(RouteNames.receivedCard, extra: cards),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
