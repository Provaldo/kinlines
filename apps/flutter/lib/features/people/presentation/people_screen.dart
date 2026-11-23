import 'package:circles/core/design_system/design_system.dart';
import 'package:circles/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// People tab. Placeholder until F-001 builds the list.
/// Test id: `screen-people`.
class PeopleScreen extends StatelessWidget {
  const new({super.key});

  static const placeholderKey = Key('people-placeholder');

  @override
  Widget build(BuildContext context) => TestId(
    'screen-people',
    child: Scaffold(
      appBar: AppBar(title: Text(context.l10n.nav_people)),
      body: Center(
        child: Text(context.l10n.people_placeholder, key: placeholderKey),
      ),
    ),
  );
}
