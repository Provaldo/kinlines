import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('ISSUE-004 app delegates use material_ui Material localizations', () {
    expect(
      appLocalizationsDelegates,
      contains(GlobalMaterialLocalizations.delegate),
    );
  });

  testWidgets('ADR-0014 Greek Material strings resolve for material_ui '
      'widgets', (tester) async {
    late String cancel;
    await tester.pumpWidget(
      Localizations(
        locale: const Locale('el'),
        delegates: GlobalMaterialLocalizations.delegates,
        child: Builder(
          builder: (context) {
            cancel = MaterialLocalizations.of(context).cancelButtonLabel;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(cancel, isNot('Cancel'));
  });
}
