import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/core/design_system/design_system.dart';
import 'package:kinlines/features/tour/presentation/tour_overlay.dart';
import 'package:kinlines/features/tour/presentation/tour_target.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('finds the visible element, skipping hidden tabs and pages', (
    tester,
  ) async {
    final root = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: KeyedSubtree(
          key: root,
          child: const Column(
            children: [
              // An inactive tab and a covered page hold the same id.
              Offstage(child: TestId('x', child: Text('hidden tab'))),
              TickerMode(
                enabled: false,
                child: TestId('x', child: Text('covered page')),
              ),
              TestId('x', child: Text('visible')),
            ],
          ),
        ),
      ),
    );

    final target = findTourTarget(root.currentContext!, 'x');
    expect(target, isNotNull);
    expect(
      find.descendant(
        of: find.byWidget(target!.widget),
        matching: find.text('visible'),
      ),
      findsOneWidget,
    );
    expect(findTourTarget(root.currentContext!, 'nope'), isNull);

    final rect = tourTargetRect(
      target,
      tester.renderObject<RenderBox>(find.byKey(root)),
    );
    expect(rect, tester.getRect(find.text('visible')));
  });

  test('spotlight: a circle around buttons, a rounded box around rows', () {
    final button = spotlightShape(const Rect.fromLTWH(0, 0, 48, 48));
    expect(button.width, button.height);
    expect(button.tlRadiusX, button.width / 2);
    expect(button.center, const Offset(24, 24));

    final row = spotlightShape(const Rect.fromLTWH(0, 0, 300, 72));
    expect(row.outerRect, const Rect.fromLTWH(0, 0, 300, 72).inflate(8));
    expect(row.tlRadiusX, AppRadius.lg);
  });
}
