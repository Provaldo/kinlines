import 'package:material_ui/material_ui.dart';

/// The visible element with test id [id] (a `TestId` key) under [root], or
/// null. Skips what isn't on screen: inactive tabs (`Offstage`) and pages
/// covered by another page (their `TickerMode` is off).
Element? findTourTarget(BuildContext root, String id) {
  final key = ValueKey(id);
  Element? found;
  void visit(Element e) {
    if (found != null) return;
    final w = e.widget;
    if (w is Offstage && w.offstage) return;
    if (w is TickerMode && !w.enabled) return;
    if (w.key == key) {
      found = e;
      return;
    }
    e.visitChildElements(visit);
  }

  root.visitChildElements(visit);
  return found;
}

/// [target]'s bounds in [ancestor]'s coordinates, once laid out.
Rect? tourTargetRect(Element target, RenderBox ancestor) {
  final box = target.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  final topLeft = box.localToGlobal(Offset.zero, ancestor: ancestor);
  return topLeft & box.size;
}
