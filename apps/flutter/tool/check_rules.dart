// Project rules no lint can express (ADR-0012). Run from apps/flutter:
//   dart run tool/check_rules.dart
// Exits 1 and lists every violation. Used by /check and CI.
// ignore_for_file: avoid_print

import 'dart:io';

class Rule {
  const new(this.id, this.pattern, this.message, {this.appliesTo});

  final String id;
  final RegExp pattern;
  final String message;

  /// Returns true for (normalized, forward-slash) paths the rule checks.
  final bool Function(String path)? appliesTo;
}

bool _notTokens(String p) => !p.startsWith('lib/core/design_system/tokens/');

bool _notLogger(String p) => p != 'lib/core/logging/app_logger.dart';

bool _notDesignSystem(String p) => !p.startsWith('lib/core/design_system/');

/// ADR-0024: the one class allowed to open a network connection.
const usageSenderPath = 'lib/features/usage/data/http_usage_sender.dart';

bool _notUsageSender(String p) => p != usageSenderPath;

bool _uiCode(String p) =>
    (p.startsWith('lib/features/') && p.contains('/presentation/')) ||
    p.startsWith('lib/core/design_system/components/');

final rules = [
  Rule(
    'no-raw-colors',
    RegExp(r'Color\(0x'),
    'Use theme / context.tokens colors, not Color(0x...).',
    appliesTo: _notTokens,
  ),
  Rule(
    'no-datetime-now',
    RegExp(r'DateTime\.now\(\)'),
    'Use clockProvider (package:clock), never DateTime.now().',
  ),
  Rule(
    'no-print',
    RegExp(r'\b(print|debugPrint)\('),
    'Log via AppLogger (and never log personal data).',
    appliesTo: _notLogger,
  ),
  Rule(
    'no-raw-snackbar',
    RegExp(r'(?<![A-Za-z_])SnackBar\('),
    'Use appSnackBar(...) from the design system (close button, auto-close).',
    appliesTo: _notDesignSystem,
  ),
  Rule(
    'no-timezone-browser',
    RegExp('package:timezone/browser.dart'),
    'Use package:timezone/data/latest.dart (bundled data). browser.dart '
        'downloads time zone data over the network (ADR-0015).',
  ),
  Rule(
    'no-legacy-material',
    RegExp('package:flutter/material.dart'),
    'Import package:material_ui/material_ui.dart (flutter/material is '
        'deprecated and its types differ, see ISSUE-004).',
  ),
  Rule(
    'no-gen-l10n-delegates',
    RegExp(r'AppLocalizations\.localizationsDelegates'),
    'Use appLocalizationsDelegates from core/l10n/l10n.dart (ISSUE-004).',
  ),
  Rule(
    'network-only-in-sender',
    RegExp(
      r'\bHttpClient\(|\b(Raw)?(Secure)?Socket\.(connect|startConnect)|'
      r'\bWebSocket\.connect|package:http/|package:dio/',
    ),
    'No network calls outside $usageSenderPath (ADR-0024, threat model T20).',
    appliesTo: _notUsageSender,
  ),
  Rule(
    'search-field',
    RegExp(r'TextInputAction\.search|prefixIcon:\s*Icons\.\w*search'),
    'Search / filter-as-you-type boxes use AppSearchField (debounce + clear '
        'button; conventions.md "Text inputs").',
    appliesTo: _notDesignSystem,
  ),
  Rule(
    'no-literal-text',
    RegExp(r'''\bText\(\s*['"]'''),
    'User-facing strings come from context.l10n.',
    appliesTo: _uiCode,
  ),
  Rule(
    'no-inline-text-style',
    RegExp(r'\bTextStyle\('),
    'Use the theme textTheme / AppTypography.',
    appliesTo: _uiCode,
  ),
  Rule(
    'no-literal-spacing',
    RegExp(
      r'EdgeInsets(Directional)?\.\w+\([^)]*\b\d|'
      r'SizedBox\((width|height):\s*\d',
    ),
    'Use AppSpacing / AppSizes tokens, not literal numbers.',
    appliesTo: _uiCode,
  ),
];

void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.endsWith('.g.dart'))
      .where((f) => !f.path.replaceAll(r'\', '/').contains('/generated/'));

  var violations = 0;
  for (final file in files) {
    final path = file.path.replaceAll(r'\', '/');
    final lines = file.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trimLeft().startsWith('//')) continue;
      for (final rule in rules) {
        if (rule.appliesTo != null && !rule.appliesTo!(path)) continue;
        if (rule.pattern.hasMatch(line)) {
          violations++;
          print('$path:${i + 1}: [${rule.id}] ${rule.message}');
        }
      }
    }
  }

  violations += _checkNetworkBlocks();

  if (violations > 0) {
    print('\n$violations project-rule violation(s).');
    exit(1);
  }
  print('Project rules: OK');
}

/// ADR-0024: the app may use INTERNET for the usage report only. Libraries
/// must not send by themselves: ML Kit's telemetry transport needs
/// ACCESS_NETWORK_STATE and its TransportBackendDiscovery service, so the app
/// manifest removes both (T15 spike: either one alone stops it).
int _checkNetworkBlocks() {
  const path = 'android/app/src/main/AndroidManifest.xml';
  final manifest = File(path).readAsStringSync();
  final blocks = {
    'uses-permission android.permission.ACCESS_NETWORK_STATE':
        r'android:name="android\.permission\.ACCESS_NETWORK_STATE"\s+'
        'tools:node="remove"',
    'service ...datatransport.runtime.backends.TransportBackendDiscovery':
        r'<service\s+android:name="com\.google\.android\.datatransport\.'
        r'runtime\.backends\.TransportBackendDiscovery"\s+tools:node="remove"',
  };
  var violations = 0;
  // ISSUE-024: no Auto Backup / device transfer of the encrypted data.
  for (final attribute in const [
    'android:allowBackup="false"',
    'android:dataExtractionRules="@xml/data_extraction_rules"',
  ]) {
    if (!manifest.contains(attribute)) {
      violations++;
      print(
        '$path: [no-auto-backup] <application> needs $attribute (ISSUE-024).',
      );
    }
  }
  for (final entry in blocks.entries) {
    if (!RegExp(entry.value).hasMatch(manifest)) {
      violations++;
      print(
        '$path: [network-blocks] ${entry.key} must be removed with '
        'tools:node="remove" (ADR-0024, T15).',
      );
    }
  }
  return violations;
}
