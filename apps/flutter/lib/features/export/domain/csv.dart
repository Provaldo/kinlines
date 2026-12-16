/// BR-EXPORT-03: CSV files other apps open (Excel, Google Sheets).
///
/// UTF-8 with a byte-order mark (Excel needs it to read Greek), comma
/// separated, CRLF line ends, RFC 4180 quoting.
String encodeCsv(List<List<String>> rows) {
  final out = StringBuffer(_bom);
  for (final row in rows) {
    out
      ..writeAll(row.map(csvField), ',')
      ..write('\r\n');
  }
  return out.toString();
}

const _bom = '﻿';

/// One field: formula-escaped, then quoted when it holds `,` `"` or a line
/// break (`"` doubled).
String csvField(String value) {
  final safe = _startsLikeFormula(value) ? "'$value" : value;
  final needsQuotes =
      safe.contains(',') ||
      safe.contains('"') ||
      safe.contains('\n') ||
      safe.contains('\r');
  return needsQuotes ? '"${safe.replaceAll('"', '""')}"' : safe;
}

/// A field a spreadsheet would run as a formula (OWASP "CSV injection").
bool _startsLikeFormula(String v) =>
    v.isNotEmpty && const {'=', '+', '-', '@', '\t', '\r'}.contains(v[0]);
