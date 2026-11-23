import 'package:circles/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// Home dashboard ("Reach out", F-009). Placeholder until M1/M5.
class ReachOutScreen extends StatelessWidget {
  const new({super.key});

  static const placeholderKey = Key('reach-out-placeholder');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.app_title)),
      body: Center(
        child: Text(
          context.l10n.reachOut_home_placeholder,
          key: placeholderKey,
        ),
      ),
    );
  }
}
