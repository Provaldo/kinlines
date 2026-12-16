import 'package:flutter_test/flutter_test.dart';
import 'package:kinlines/features/export/domain/csv.dart';

void main() {
  group('BR-EXPORT-03 CSV', () {
    test('UTF-8 byte-order mark, comma separated, CRLF rows', () {
      expect(
        encodeCsv([
          ['a', 'b'],
          ['Μαρία', 'Ελλάδα'],
        ]),
        '﻿a,b\r\nΜαρία,Ελλάδα\r\n',
      );
    });

    test('quotes fields with commas, quotes and line breaks (AC7)', () {
      expect(csvField('plain'), 'plain');
      expect(csvField('a, b'), '"a, b"');
      expect(csvField('say "hi"'), '"say ""hi"""');
      expect(csvField('line 1\nline 2'), '"line 1\nline 2"');
      expect(csvField('a\r\nb'), '"a\r\nb"');
      expect(csvField(''), '');
    });

    test('formula-like fields are shown as text (AC7)', () {
      expect(csvField('=1+1'), "'=1+1");
      expect(csvField('+30 69'), "'+30 69");
      expect(csvField('-5'), "'-5");
      expect(csvField('@SUM(A1)'), "'@SUM(A1)");
      expect(csvField('\tx'), "'\tx");
      expect(csvField('\rx'), "\"'\rx\"");
      expect(csvField('=HYPERLINK("x", "y")'), '"\'=HYPERLINK(""x"", ""y"")"');
      expect(csvField('a=b'), 'a=b');
    });
  });
}
