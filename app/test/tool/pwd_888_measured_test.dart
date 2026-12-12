// S06-17 AC2, AC3 and AC4: the measured file of TPWD's PWD-888,
// docs/design/data/forms/pwd-888-measured.json, written by the hand-run
// reader of the Word file's bytes and TPWD's PDF of the PWD-885
// (tool/forms/measure_pwd888.py, not a conversion). This test reads only
// the committed file and the logo asset; no Python runs here (O65).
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

  group('S06-17 AC2: the form from top to bottom, each block with its '
      'height and what it draws', () {
    List<Map<String, Object?>> draw(Map<String, Object?> b) =>
        (b['draw']! as List<Object?>).cast<Map<String, Object?>>();
    String kindOf(Map<String, Object?> item) => const [
      'text',
      'blank',
      'box',
      'rule',
      'side',
      'vrule',
      'band',
      'logo',
    ].firstWhere(item.containsKey, orElse: () => '?');

    test('S06-17 AC2: all 328 blocks (288 rows, 40 paragraphs) have a '
        'height, a basis, whether they start a page and may split, and '
        'what they draw; only the two floating rows take no height', () {
      expect(blocks, hasLength(328));
      for (final b in blocks) {
        final n = b['n'];
        expect(b['basis'], anyOf('measured', 'computed'), reason: 'block $n');
        expect(b['height'], isA<num>(), reason: 'block $n');
        expect(b['startsPage'], isA<bool>(), reason: 'block $n');
        expect(b['canSplit'], isA<bool>(), reason: 'block $n');
        expect(b['draw'], isA<List<Object?>>(), reason: 'block $n');
        if (b['kind'] == 'row') {
          expect(b['canSplit'], isNot(b['cantSplit']), reason: 'block $n');
        }
      }
      final floating = [
        for (final b in blocks)
          if (b['floating'] != null) b['n'],
      ];
      // The account number's box (table 2) and the date signed (table 12)
      // float beside the paragraph after them.
      expect(floating, [4, 322]);
      for (final b in blocks) {
        if (b['floating'] != null) {
          expect(b['height'], 0, reason: 'block ${b['n']}');
        } else {
          expect(b['height'] as num, greaterThan(0), reason: 'b ${b['n']}');
        }
      }
    });

    test('S06-17 AC2: the four rows with page-break characters start a page, '
        'and no other block does', () {
      expect(
        [
          for (final b in blocks)
            if (b['startsPage'] == true) b['n'],
        ],
        [
          for (final b in blocks)
            if (b['pageBreakCharacters'] != null) b['n'],
        ],
      );
      expect(blocks.where((b) => b['startsPage'] == true), hasLength(4));
    });

    test('S06-17 AC2: each of the 280 boxes and 167 blanks is drawn exactly '
        'once, in its own block, and no one-point field is drawn', () {
      final boxes = <int>[];
      final blanks = <int>[];
      for (final b in blocks) {
        for (final item in draw(b)) {
          for (final (kind, list) in [('box', boxes), ('blank', blanks)]) {
            final n = item[kind] as int?;
            if (n == null) continue;
            list.add(n);
            final field = fields[n - 1];
            expect(field['kind'], kind, reason: 'field $n');
            expect(field['block'], b['n'], reason: 'field $n');
          }
        }
      }
      int count(String kind) => fields.where((f) => f['kind'] == kind).length;
      expect(boxes, hasLength(280));
      expect(boxes.toSet(), hasLength(280));
      expect(blanks, hasLength(167));
      expect(blanks.toSet(), hasLength(167));
      expect((count('box'), count('blank')), (280, 167));
    });

    test('S06-17 AC2: each drawn thing has its place, face, size, thickness '
        'or gray and what it holds to, and lies inside its block', () {
      const holds = {'top', 'center', 'bottom'};
      for (final b in blocks) {
        final height = (b['height']! as num).toDouble();
        for (final item in draw(b)) {
          final where = 'block ${b['n']} $item';
          final kind = kindOf(item);
          expect(kind, isNot('?'), reason: where);
          switch (kind) {
            case 'text' || 'blank':
              expect(item['x'], isA<num>(), reason: where);
              expect(item['y'], isA<num>(), reason: where);
              expect(item['font'], anyOf('Arial', 'Times New Roman'));
              expect(
                item['face'],
                anyOf('regular', 'bold', 'italic', 'boldItalic'),
              );
              expect(item['size'], anyOf(7, 9, 10, 11, 12, 14), reason: where);
              expect(holds, contains(item['hold']), reason: where);
              if (kind == 'blank') {
                expect(item['width'] as num, greaterThan(20), reason: where);
              } else {
                expect((item['text']! as String).trim(), item['text']);
                expect(item['text'], isNotEmpty, reason: where);
              }
            case 'box':
              expect((item['width']! as num) - 9.84, closeTo(0, 0.1));
              expect(item['height'], anyOf(10.14, 10.38), reason: where);
              expect(item['line'], 0.48, reason: where);
              expect(holds, contains(item['hold']), reason: where);
            case 'rule':
              final x = (item['rule']! as List<Object?>).cast<num>();
              expect(x[1], greaterThan(x[0]), reason: where);
              expect(item['thickness'] as num, inInclusiveRange(0.06, 3.0));
              expect(item['gray'], 0, reason: where);
              expect(holds, contains(item['hold']), reason: where);
            case 'side':
              expect(item['thickness'] as num, inInclusiveRange(0.4, 2.3));
              expect(item['gray'], 0, reason: where);
            case 'vrule':
              // S06-19 AC2: an upright rule that spans its block's middle
              // stretches with it.
              expect(
                item['hold'],
                anyOf('top', 'bottom', 'stretch'),
                reason: where,
              );
            case 'band':
              expect(item['gray'], closeTo(0.88, 0.01), reason: where);
              expect(
                item['hold'],
                anyOf('top', 'bottom', 'stretch'),
                reason: where,
              );
            case 'logo':
              expect(b['n'], 1);
          }
          if (b['floating'] != null) continue;
          final y = item['y'];
          for (final v in [
            if (y is num) y,
            if (y is List<Object?>) ...y.cast<num>(),
          ]) {
            expect(v, inInclusiveRange(-0.01, height + 0.1), reason: where);
          }
        }
      }
    });

    test('S06-17 AC2: Word\'s cells say what holds to the top, the center '
        'or the bottom: Part I\'s labels hold to the center, Part IV\'s to '
        'the bottom', () {
      Map<String, Object?> block(int n) => blocks[n - 1];
      final owner = draw(block(7)).firstWhere((i) => i['text'] != null);
      expect(owner['text'], 'Owner’s Name:');
      expect(owner['hold'], 'center');
      final grazing = draw(block(39)).firstWhere((i) => i['text'] != null);
      expect(grazing['text'], 'Grazing management');
      expect(grazing['hold'], 'bottom');
      final tally = <String, int>{};
      for (final b in blocks) {
        for (final item in draw(b)) {
          if (item['text'] == null) continue;
          tally.update(
            item['hold']! as String,
            (v) => v + 1,
            ifAbsent: () => 1,
          );
        }
      }
      expect(tally['bottom']! > tally['top']! + tally['center']!, isTrue);
    });

    test('S06-17 AC2 (reading 4): the year and the account number print in '
        'Times New Roman, as measured; every other label and blank is '
        'Arial', () {
      final times = [
        for (final b in blocks)
          for (final item in draw(b))
            if (item['font'] == 'Times New Roman')
              (item['blank'], item['face'], item['size']),
      ];
      expect(times, [(1, 'bold', 10), (2, 'regular', 12)]);
    });

    test('S06-17 AC2 (reading 5): the habitat heading prints "1.  HABITAT '
        'CONTROL" from 47.70, as Word clips the first "1.  " its negative '
        'indent puts left of the cell', () {
      final heading = draw(blocks[37]).where((i) => i['text'] != null);
      expect(blocks[37]['text'], startsWith('1.  1.  HABITAT CONTROL'));
      expect(heading.single['text'], '1.  HABITAT CONTROL');
      expect(heading.single['x'], 47.7);
      expect(
        blocks.expand(draw).where((i) => i.containsKey('pdfText')),
        isEmpty,
      );
    });

    test('S06-17 AC2 (reading 6): keep with next on the Part I, II and IV '
        'headings, Part III\'s first row, the shelter row and the last '
        'paragraph', () {
      expect(
        [
          for (final b in blocks)
            if (b['keepWithNext'] == true) b['n'],
        ],
        [5, 14, 29, 35, 226, 328],
      );
    });

    test('S06-17 AC2: TPWD\'s footer: the form\'s number at 72, the page '
        'number centered on 306 in Times New Roman, and a period', () {
      expect(measured['footer'], [
        {
          'text': 'PWD 888-W7000 (07/08)',
          'x': 72.0,
          'y': 744.96,
          'font': 'Arial',
          'face': 'regular',
          'size': 8.0,
        },
        {
          'pageNumber': true,
          'center': 306.0,
          'y': 748.68,
          'font': 'Times New Roman',
          'face': 'regular',
          'size': 12.0,
        },
        {
          'text': '.',
          'x': 72.0,
          'y': 754.2,
          'font': 'Arial',
          'face': 'regular',
          'size': 8.0,
        },
      ]);
      expect(measured['page'], {
        'width': 612.0,
        'height': 792.0,
        'top': 72.0,
        'bottom': 720.0,
      });
    });

    test('S06-17 AC2: the logo is drawn once, in the title row, where TPWD\'s '
        'PDF of the PWD-885 places the same picture', () {
      final logos = [
        for (final b in blocks)
          for (final item in draw(b))
            if (item['logo'] != null) (b['n'], item),
      ];
      expect(logos, hasLength(1));
      expect(logos.single.$1, 1);
      expect(logos.single.$2['logo'], [50.4, 0.0, 47.52, 47.22]);
      expect(logos.single.$2['basis'], 'measured');
    });
  });

  group('S06-17 AC3: where each block\'s numbers came from', () {
    test('S06-17 AC3: a measured block names the PWD-885 block, page and top '
        'it was read from; a computed block names none', () {
      for (final b in blocks) {
        final from = b['from'] as Map<String, Object?>?;
        if (b['basis'] == 'measured') {
          expect(from, isNotNull, reason: 'block ${b['n']}');
          expect(from!['block'] as int, inInclusiveRange(1, 380));
          expect(from['page'] as int, inInclusiveRange(1, 10));
          expect(from['top'] as num, inInclusiveRange(60, 720));
        } else {
          expect(from, isNull, reason: 'block ${b['n']}');
        }
      }
      final order = [
        for (final b in blocks)
          if (b['from'] != null) (b['from']! as Map<String, Object?>)['block'],
      ];
      expect(order, [...order.cast<int>()]..sort());
    });

    test('S06-17 AC3: the computed blocks are the title row, Part II\'s nine '
        'rows, Part III\'s four, Part V\'s box and the paragraphs between '
        'them that differ from the PWD-885\'s', () {
      final computed = [
        for (final b in blocks)
          if (b['basis'] == 'computed') b['n'],
      ];
      expect(computed, [
        1, 2, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 27, 29, 30, 31, //
        32, 33, 34, 35, 37, 317, 318, 319, 320, 325,
      ]);
      final rows = [
        for (final b in blocks)
          if (b['basis'] == 'computed' && b['kind'] == 'row')
            (b['n'], b['table']),
      ];
      expect(rows, [
        (1, 1),
        for (var n = 16; n <= 24; n++) (n, 4),
        for (var n = 29; n <= 32; n++) (n, 5),
        (318, 11),
      ]);
      expect(blocks.where((b) => b['basis'] == 'measured'), hasLength(301));
    });

    test('S06-17 AC3: the PWD-885 files the measuring read, by SHA-256 '
        '(design section 2)', () {
      expect(
        [
          for (final s in measured['measuredOn']! as List<Object?>)
            (s! as Map<String, Object?>)['sha256'],
        ],
        [
          '22e5151bb6de2d89f122247f76a8973cac977746126d8c95a187b2da9bb9d66b',
          '426efb0d2d09715a278223ebd47faa3c55ba2287454ee2f7d2bfeffd950d6141',
        ],
      );
    });

    test('S06-17 AC3: the checks the measuring recorded: the PWD-885\'s 380 '
        'blocks flowed by design 6.7\'s rules give TPWD\'s ten pages, each '
        'block on its page at its top; the height rule is within half a '
        'point of most measured blocks', () {
      final checks = measured['checks']! as Map<String, Object?>;
      final pwd885 = checks['pwd885']! as Map<String, Object?>;
      expect(pwd885['blocks'], 380);
      expect(pwd885['sharedWithPwd888'], 301);
      expect(pwd885['flowedPages'], 10);
      expect(pwd885['pdfPages'], 10);
      expect(pwd885['blocksNotOnTheirPdfPageAndTop'], 0);
      expect(pwd885['splits'], 0);
      final rule = checks['heightRule']! as Map<String, Object?>;
      Map<String, Object?> stat(String k) => rule[k]! as Map<String, Object?>;
      expect(stat('blockHeight')['median'] as num, lessThan(0.1));
      expect(stat('labelStart')['median'] as num, lessThan(0.1));
      expect(stat('labelStart')['p95'] as num, lessThan(0.5));
      expect(stat('fieldStart')['max'] as num, lessThan(0.5));
    });
  });

  group('S06-19: the measured file says how a row grows', () {
    List<Map<String, Object?>> draw(Map<String, Object?> b) =>
        (b['draw']! as List<Object?>).cast<Map<String, Object?>>();
    // One line's pitch: the fonts' ascender less descender plus line gap,
    // 2,355 units of 2,048 to the em (design 6.5), at the blank's size.
    double pitch(Map<String, Object?> blank) => double.parse(
      ((blank['size']! as num) * 2355 / 2048).toStringAsFixed(2),
    );
    List<(int, Map<String, Object?>)> blanks() => [
      for (final b in blocks)
        for (final item in draw(b))
          if (item['blank'] != null) (b['n']! as int, item),
    ];
    num roomOf(int field) =>
        blanks().firstWhere((e) => e.$2['blank'] == field).$2['room']! as num;

    test('S06-19 AC1: each of the 167 blanks has a room of at least its '
        'line\'s pitch', () {
      expect(blanks(), hasLength(167));
      for (final (n, blank) in blanks()) {
        expect(blank['room'], isA<num>(), reason: 'block $n $blank');
        expect(
          blank['room']! as num,
          greaterThanOrEqualTo(pitch(blank)),
          reason: 'block $n $blank',
        );
      }
    });

    test('S06-19 AC1: 31 blanks have room for one line only (within half a '
        'point of one pitch); every other blank has at least 0.75 pt more', () {
      final one = [
        for (final (n, blank) in blanks())
          if ((blank['room']! as num) - pitch(blank) < 0.5) (n, blank['blank']),
      ];
      expect(one, hasLength(31));
      for (final (n, blank) in blanks()) {
        final beyond = (blank['room']! as num) - pitch(blank);
        expect(
          beyond < 0.05 || beyond >= 0.75,
          isTrue,
          reason: 'block $n $blank',
        );
      }
    });

    test('S06-19 AC1: Part V\'s box has 227.35 pt, the year 47.2 pt and the '
        'account number 18.0 pt', () {
      // Word fields 471, 1 and 2 (S06-2's wordField).
      expect(roomOf(471), 227.35);
      expect(roomOf(1), 47.2);
      expect(roomOf(2), 18.0);
      // The year holds four lines of 10 pt; Part V's box 17 of 11 pt.
      expect((roomOf(1) / 11.5).floor(), 4);
      expect((roomOf(471) / 12.65).floor(), 17);
    });

    test('S06-19 AC1: Part I\'s seven blanks have between 17.25 and 22.25 pt '
        '(the model\'s numbers), each within the height rule\'s error of '
        '1.44 pt', () {
      final partOne = [
        for (final (n, blank) in blanks())
          if (n >= 6 && n <= 12) blank,
      ];
      expect([for (final b in partOne) b['blank']], [4, 5, 6, 7, 8, 9, 10]);
      for (final b in partOne) {
        expect(
          b['room']! as num,
          inInclusiveRange(17.25 - 1.44, 22.25 + 1.44),
          reason: '$b',
        );
      }
      // As measured: each row's height on TPWD's PDF less the model's.
      expect(
        [for (final b in partOne) b['room']],
        [19.74, 17.4, 17.46, 21.06, 22.2, 22.2, 17.22],
      );
    });

    test('S06-19 AC1: a measured row\'s room is the model\'s moved by its '
        'measured height less the model\'s; a computed row and a floating '
        'row keep the model\'s', () {
      // Computed rows: the title row (the year) and Part V's box. Floating:
      // the account number's box. Their rooms are the model's to the
      // hundredth.
      final byField = {for (final (n, b) in blanks()) b['blank']: n};
      expect(blocks[byField[1]! - 1]['basis'], 'computed');
      expect(blocks[byField[471]! - 1]['basis'], 'computed');
      expect(blocks[byField[2]! - 1]['floating'], isNotNull);
      // The habitat rows that state 15.75 pt and hold one 12.65 pt line
      // have 3.1 pt beyond one line (design 6.7's table); measured, each
      // is within the height rule's error of it.
      final at31 = [
        for (final (_, blank) in blanks())
          if (((blank['room']! as num) - pitch(blank) - 3.1).abs() < 0.05)
            blank,
      ];
      expect(at31.length, greaterThanOrEqualTo(40));
    });

    test('S06-19 AC2: 44 of the 53 upright rules, in 22 blocks, span their '
        'block\'s middle and are marked stretch; the others keep top or '
        'bottom', () {
      var all = 0;
      final stretching = <int>{};
      var stretch = 0;
      for (final b in blocks) {
        final height = (b['height']! as num).toDouble();
        for (final item in draw(b)) {
          if (item['vrule'] == null) continue;
          all++;
          final y = (item['y']! as List<Object?>).cast<num>();
          final spans = y[0] < height / 2 && y[1] > height / 2;
          final where = 'block ${b['n']} $item';
          if (spans) {
            expect(item['hold'], 'stretch', reason: where);
            stretch++;
            stretching.add(b['n']! as int);
          } else {
            expect(item['hold'], anyOf('top', 'bottom'), reason: where);
          }
        }
      }
      expect(all, 53);
      expect(stretch, 44);
      expect(stretching, hasLength(22));
      // Part I's rows that hold a blank (b8 to b12) keep their borders.
      expect(stretching.containsAll([8, 9, 10, 11, 12]), isTrue);
    });

    test('S06-19 AC2: a band that runs its block\'s height stays stretch, and '
        'a side carries no hold', () {
      var bands = 0;
      for (final b in blocks) {
        final height = (b['height']! as num).toDouble();
        for (final item in draw(b)) {
          if (item['side'] != null) {
            expect(item.containsKey('hold'), isFalse, reason: '$item');
          }
          if (item['band'] == null) continue;
          final y = (item['y']! as List<Object?>).cast<num>();
          if (y[0] <= 2.4 && y[1] >= height - 0.1) {
            expect(item['hold'], 'stretch', reason: 'block ${b['n']} $item');
            bands++;
          }
        }
      }
      expect(bands, greaterThan(0));
    });
  });
}
