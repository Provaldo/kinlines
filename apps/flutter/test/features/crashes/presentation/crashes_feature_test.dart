import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/router/route_names.dart';
import 'package:kinlines/features/crashes/data/crash_log.dart';
import 'package:kinlines/features/crashes/domain/crash_rules.dart';
import 'package:kinlines/features/usage/domain/usage_sender.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/fake_usage_sender.dart';
import '../../../helpers/pump_circles_app.dart';
import '../../../helpers/settle.dart';

/// F-025: Settings → Problem reports, the preview with a comment, Send.
void main() {
  late Directory dir;
  late CrashLog log;
  late FakeUsageSender sender;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('crashes_test');
    log = CrashLog(File('${dir.path}/${CrashLog.fileName}'));
    sender = FakeUsageSender();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  void seed(int n) {
    var entries = <CrashEntry>[];
    for (var i = 0; i < n; i++) {
      entries = recordCrash(
        entries,
        type: 'StateError',
        frames: ['kinlines/features/x/y.dart:${i + 1} Foo.bar'],
        day: '2026-12-1$i',
        app: '0.1.0 (1)',
      );
    }
    log.write(entries);
  }

  Future<void> pump(WidgetTester tester) async {
    usePhoneViewport(tester);
    await pumpCirclesApp(
      tester,
      crashLog: log,
      usageSender: sender,
      now: DateTime(2026, 12, 16, 10),
      initialLocation: RoutePaths.settings,
    );
    await settleAsync(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final f = find.byKey(Key(key));
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(f.first);
    await tester.pumpAndSettle();
    await tester.tap(f.first);
    await tester.pumpAndSettle();
    await settleAsync(tester);
  }

  String previewJson(WidgetTester tester) => tester
      .widget<SelectableText>(find.byKey(const Key('crash-preview-json')))
      .data!;

  testWidgets('AC3 AC5 the Settings row shows the count; the page too', (
    tester,
  ) async {
    seed(2);
    await pump(tester);
    // Settings rows show their state in the (i) dialog (polish #16).
    await tapKey(tester, 'settings-crashes-info');
    expect(find.textContaining('2 problems recorded'), findsOneWidget);
    await tapKey(tester, 'settings-crashes-info-close');
    await tapKey(tester, 'settings-crashes');
    expect(find.byKey(const Key('screen-crashes')), findsOneWidget);
    expect(find.text('2 problems recorded'), findsOneWidget);
  });

  testWidgets('nothing recorded: the buttons are off', (tester) async {
    await pump(tester);
    await tapKey(tester, 'settings-crashes');
    expect(find.text('No problems recorded'), findsOneWidget);
    await tapKey(tester, 'btn-crashes-review');
    expect(find.byKey(const Key('sheet-crash-preview')), findsNothing);
  });

  testWidgets('AC4 the comment is in the exact data; Send posts it to '
      '/v1/crashes and the entries go', (tester) async {
    seed(2);
    await pump(tester);
    await tapKey(tester, 'settings-crashes');
    await tapKey(tester, 'btn-crashes-review');
    expect(find.byKey(const Key('sheet-crash-preview')), findsOneWidget);
    expect(find.textContaining('never includes your people'), findsOneWidget);

    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('field-crash-comment')),
        matching: find.byType(EditableText),
      ),
      'I was adding a birthday',
    );
    await tester.pumpAndSettle();
    await tapKey(tester, 'crash-preview-data');
    final shown = previewJson(tester);
    final json = jsonDecode(shown) as Map<String, Object?>;
    expect(json['format'], 1);
    expect(json['comment'], 'I was adding a birthday');
    expect(json['problems'], hasLength(2));
    expect(json['sent'], '2026-12-16');

    await tapKey(tester, 'btn-crash-send');
    expect(sender.sent, [shown]);
    expect(sender.kinds, [ReportKind.crashes]);
    expect(find.byKey(const Key('sheet-crash-preview')), findsNothing);
    expect(find.text('Thanks, the report was sent'), findsOneWidget);
    expect(find.text('No problems recorded'), findsOneWidget);
    expect(log.read(), isEmpty);
  });

  testWidgets('AC4 not sent: the user is told, the entries stay', (
    tester,
  ) async {
    sender.result = UsageSendResult.offline;
    seed(1);
    await pump(tester);
    await tapKey(tester, 'settings-crashes');
    await tapKey(tester, 'btn-crashes-review');
    await tapKey(tester, 'btn-crash-send');
    expect(find.byKey(const Key('crash-not-sent')), findsOneWidget);
    expect(find.byKey(const Key('sheet-crash-preview')), findsOneWidget);
    await tapKey(tester, 'btn-crash-send-cancel');
    expect(sender.sent, hasLength(1));
    expect(log.read(), hasLength(1));
  });

  testWidgets('AC5 Delete asks, then empties the log', (tester) async {
    seed(3);
    await pump(tester);
    await tapKey(tester, 'settings-crashes');
    await tapKey(tester, 'btn-crashes-delete');
    await tapKey(tester, 'btn-crashes-delete-cancel');
    expect(log.read(), hasLength(3));
    await tapKey(tester, 'btn-crashes-delete');
    await tapKey(tester, 'btn-crashes-delete-confirm');
    expect(log.read(), isEmpty);
    expect(find.text('No problems recorded'), findsOneWidget);
    expect(sender.sent, isEmpty);
  });

  for (final dark in [false, true]) {
    testWidgets('AC8 a11y (${dark ? 'dark' : 'light'})', (tester) async {
      if (dark) {
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      }
      seed(1);
      await pump(tester);
      await tapKey(tester, 'settings-crashes');
      await expectMeetsA11yGuidelines(tester);
      await tapKey(tester, 'btn-crashes-review');
      await expectMeetsA11yGuidelines(tester);
    });
  }

  testWidgets('AC8 200% text: no overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    seed(1);
    await pump(tester);
    await tapKey(tester, 'settings-crashes');
    await tapKey(tester, 'btn-crashes-review');
    await tapKey(tester, 'btn-crash-send');
    expect(tester.takeException(), isNull);
  });
}
