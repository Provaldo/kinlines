import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds licenses of bundled assets (not Dart packages, which Flutter adds
/// automatically) to the in-app licenses page.
void registerAssetLicenses() {
  LicenseRegistry.addLicense(() async* {
    final ofl = await rootBundle.loadString('assets/fonts/manrope/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Manrope (font)'], ofl);
  });
}
