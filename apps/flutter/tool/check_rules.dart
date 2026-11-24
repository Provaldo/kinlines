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

bool _notDesignSystem(String p) => !p.startsWith('lib/core/design_system/');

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

  if (violations > 0) {
    print('\n$violations project-rule violation(s).');
    exit(1);
  }
  print('Project rules: OK');
}
