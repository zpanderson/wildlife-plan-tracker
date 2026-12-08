// S06-17 AC4: the measured file of TPWD's PWD-888,
// docs/design/data/forms/pwd-888-measured.json, written by the hand-run
// reader of the Word file's bytes (tool/forms/measure_pwd888.py, not a
// conversion). This test reads only the committed file and the logo asset;
// no Python runs here (O65).
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

final measured = jsonDecode(
  File('../docs/design/data/forms/pwd-888-measured.json').readAsStringSync(),
) as Map<String, Object?>;

Map<String, Object?> get structure =>
    measured['structure']! as Map<String, Object?>;

List<Map<String, Object?>> get blocks =>
    (measured['blocks']! as List<Object?>).cast<Map<String, Object?>>();

List<Map<String, Object?>> get fields =>
    (measured['fields']! as List<Object?>).cast<Map<String, Object?>>();

const wordFileSha256 =
    '9c7675501badc52a353ca15bf9110466c88c928f8f25019b7ce389bd0079ac96';
const logoSha256 =
    'cc5d2b8202ff4fb91cc7a75d5e5e30af82918537f994e26d84c30b668cb64a0b';

void main() {
  group('S06-17 AC4: the Word file\'s structure, from its bytes', () {
    test('S06-17 AC4: the file was read from TPWD\'s Word file itself: its '
        'address, SHA-256 and size', () {
      final source = measured['source']! as Map<String, Object?>;
      expect(source['sha256'], wordFileSha256);
      expect(source['bytes'], 547840);
      expect(
        source['url'],
        'https://tpwd.texas.gov/publications/pwdforms/media/'
        'pwd_888_w7000_wildlife_management_appraisal_report.doc',
      );
      expect(measured['format'], 1);
      expect(measured['form'], 'pwd888');
      expect(measured['about'], contains('Word file\'s bytes'));
    });

    test('S06-17 AC4: 13 tables and 288 rows, in the summary and counted '
        'from the blocks', () {
      expect(structure['tables'], 13);
      expect(structure['rows'], 288);
      final rows = blocks.where((b) => b['kind'] == 'row').toList();
      expect(rows, hasLength(288));
      expect(
        {for (final r in rows) r['table']},
        {for (var t = 1; t <= 13; t++) t},
      );
      // Tables come in order, each a run of rows.
      final order = [for (final r in rows) r['table']! as int];
      expect(order, [...order]..sort());
      expect(
        blocks.where((b) => b['kind'] == 'paragraph'),
        hasLength(structure['paragraphsOutsideTables']! as int),
      );
      expect(
        [for (final b in blocks) b['n']],
        [for (var n = 1; n <= blocks.length; n++) n],
      );
    });

    test('S06-17 AC4: six page-break characters at the start of four rows: '
        '"2. EROSION CONTROL", "3. PREDATOR CONTROL", "6. PROVIDING '
        'SUPPLEMENTAL SHELTER" and "7. CENSUS"', () {
      expect(structure['pageBreakCharacters'], 6);
      final withBreaks = [
        for (final b in blocks)
          if (b['pageBreakCharacters'] != null) b,
      ];
      expect(withBreaks, hasLength(4));
      expect(
        [for (final b in withBreaks) b['pageBreakCharacters']],
        [2, 1, 1, 2],
      );
      String heading(Map<String, Object?> b) => (b['text']! as String)
          .split(' | ')
          .first
          .replaceAll(RegExp(r'<\d+>'), '')
          .replaceAll('\f', '')
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .join(' ');
      expect(
        [for (final b in withBreaks) heading(b)],
        [
          '2. EROSION CONTROL',
          '3. PREDATOR CONTROL',
          '6. PROVIDING SUPPLEMENTAL SHELTER',
          '7. CENSUS',
        ],
      );
      for (final b in withBreaks) {
        expect(b['kind'], 'row');
        expect(b['text'], startsWith('\f'));
        expect(
          '\f'.allMatches(b['text']! as String),
          hasLength(b['pageBreakCharacters']! as int),
        );
      }
      expect(
        blocks.fold<int>(
          0,
          (sum, b) => sum + '\f'.allMatches(b['text']! as String).length,
        ),
        6,
      );
      expect(
        [
          for (final r in structure['pageBreakRows']! as List<Object?>)
            (r! as Map<String, Object?>)['block'],
        ],
        [for (final b in withBreaks) b['n']],
      );
    });

    test('S06-17 AC4: 476 fields in document order: 280 boxes, 167 blanks '
        'and 29 one-point fields', () {
      expect(structure['fields'], {
        'total': 476,
        'box': 280,
        'blank': 167,
        'hidden': 29,
      });
      expect(
        [for (final f in fields) f['n']],
        [for (var n = 1; n <= 476; n++) n],
      );
      int count(String kind) => fields.where((f) => f['kind'] == kind).length;
      expect((count('box'), count('blank'), count('hidden')), (280, 167, 29));
      for (final f in fields) {
        final size = f['size']! as num;
        switch (f['kind']) {
          case 'box':
            expect(size, 8, reason: 'box ${f['n']}');
          case 'hidden':
            expect(size, 1, reason: 'one-point field ${f['n']}');
          case 'blank':
            expect(size, greaterThan(1), reason: 'blank ${f['n']}');
        }
      }
    });

    test('S06-17 AC4: each field is marked in its block\'s text, once, in '
        'order', () {
      final marks = RegExp(r'([\[{<])(\d+)[\]}>]');
      final listed = <int>[];
      for (final b in blocks) {
        final inText = [
          for (final m in marks.allMatches(b['text']! as String))
            int.parse(m[2]!),
        ];
        expect(inText, b['fields'], reason: 'block ${b['n']}');
        listed.addAll(inText);
        for (final m in marks.allMatches(b['text']! as String)) {
          final field = fields[int.parse(m[2]!) - 1];
          expect(field['block'], b['n']);
          expect(field['kind'], switch (m[1]) {
            '[' => 'box',
            '{' => 'blank',
            _ => 'hidden',
          });
        }
      }
      expect(listed, [for (var n = 1; n <= 476; n++) n]);
    });

    test('S06-17 AC4: the logo: one PNG of 669 by 669 pixels, 3,240 bytes at '
        'byte 343 of the Data stream, placed 47.2 pt square in the first '
        'block, with the hash of the shipped asset', () {
      final logo = measured['logo']! as Map<String, Object?>;
      expect(logo['sha256'], logoSha256);
      expect(logo['pixels'], [669, 669]);
      expect(logo['bytes'], 3240);
      expect(logo['dataStreamOffset'], 343);
      expect(logo['placed'], [47.2, 47.2]);
      expect(logo['block'], 1);
      expect(blocks.first['text'], startsWith('<logo>'));
      final asset = File('assets/forms/pwd_888_logo.png').readAsBytesSync();
      expect(sha256.convert(asset).toString(), logoSha256);
      expect(asset, hasLength(3240));
    });

    test('S06-17 AC4: Letter paper with 1-inch margins and the footer half '
        'an inch from the foot; Word\'s stored page count is 9', () {
      expect(structure['page'], {
        'width': 612.0,
        'height': 792.0,
        'left': 72.0,
        'right': 72.0,
        'top': 72.0,
        'bottom': 72.0,
        'header': 36.0,
        'footer': 36.0,
      });
      expect(structure['storedPageCount'], 9);
    });

    test('S06-17 AC4: every row but TPWD\'s notice states a minimum height '
        '("at least"), none an exact one; nine rows keep their properties '
        'in the Data stream', () {
      final rows = blocks.where((b) => b['kind'] == 'row');
      expect(rows.where((r) => r['heightRule'] == 'exact'), isEmpty);
      final auto = [
        for (final r in rows)
          if (r['heightRule'] != 'atLeast') r,
      ];
      expect([for (final r in auto) r['table']], [13]);
      expect(auto.single['text'], startsWith('Texas Parks and Wildlife'));
      expect(
        rows.where((r) => r['propertiesInDataStream'] == true),
        hasLength(9),
      );
      expect(structure['rowsWithPropertiesInDataStream'], 9);
    });
  });
}
