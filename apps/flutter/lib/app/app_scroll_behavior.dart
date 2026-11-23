import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

/// Lets every scrollable be dragged with a mouse too (Flutter's default only
/// allows touch, stylus and trackpad). Needed on the emulator and on desktop;
/// harmless on phones.
class AppScrollBehavior extends MaterialScrollBehavior {
  const new();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}
