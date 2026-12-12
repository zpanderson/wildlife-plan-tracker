// S06-17 AC6 and AC7: the form file's `layout` and the reference table,
// written by tool/generate_form_layout.dart from the measured file of TPWD's
// PWD-888 (docs/design/data/forms/pwd-888-measured.json) and S06-2's fields;
// and the blank form flowed into pages by design 6.7's rules.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';

import '../../tool/generate_form_layout.dart';

final measuredText = File(formMeasuredFile).readAsStringSync();
final formText = File(formFile).readAsStringSync();
final referenceText = File(formReferenceFile).readAsStringSync();

Map<String, Object?> get layout =>
    (jsonDecode(formText) as Map<String, Object?>)['layout']!
        as Map<String, Object?>;

List<Map<String, Object?>> get layoutBlocks =>
    (layout['blocks']! as List<Object?>).cast<Map<String, Object?>>();

Map<String, Object?> get reference =>
    jsonDecode(referenceText) as Map<String, Object?>;

List<Map<String, Object?>> get referencePages =>
    (reference['pages']! as List<Object?>).cast<Map<String, Object?>>();

/// A block for the flow tests: [height] tall, drawing one label.
Map<String, Object?> block(
  String id,
  double height, {
  bool startsPage = false,
  bool keepWithNext = false,
  double? spaceBefore,
  bool draws = true,
}) => {
  'id': id,
  'height': height,
  'startsPage': startsPage,
  if (keepWithNext) 'keepWithNext': true,
  'spaceBefore': ?spaceBefore,
  'draw': [
    if (draws) {'text': id, 'x': 72.0, 'y': 10.0},
  ],
};

void main() {
  group('S06-17 AC6: the generator writes the form file\'s layout and the '
      'reference table', () {
    test('S06-17 AC6: the committed form file and reference table are what '
        'the generator writes from the committed measured file', () {
      final out = generateFormLayout(measuredText, formText);
      expect(out.formFile, formText);
      expect(out.reference, referenceText);
      expect(out.blocks, 328);
      expect(out.pages, 9);
    });

    test('S06-17 AC6: the generator gives the same files whether or not the '
        'form file has a layout already', () {
      final withoutLayout = formText.replaceFirst(
        RegExp(r'\n  "layout": \{.*?\n  \},\n', dotAll: true),
        '\n',
      );
      expect(withoutLayout, isNot(contains('"layout"')));
      expect(
        generateFormLayout(measuredText, withoutLayout).formFile,
        formText,
      );
    });

    test('S06-17 AC6: the form file still parses, keeps its parts, and its '
        'layout has the page, TPWD\'s footer and the 328 blocks in order', () {
      final form = parseFormDefinition(formText);
      expect(form.parts, hasLength(12));
      expect(layout['page'], {
        'width': 612.0,
        'height': 792.0,
        'top': 72.0,
        'bottom': 720.0,
      });
      expect(layout['footer'], hasLength(3));
      expect(
        [for (final b in layoutBlocks) b['id']],
        [for (var n = 1; n <= 328; n++) 'b$n'],
      );
    });

    test('S06-17 AC6: the layout draws every box and blank of the form\'s '
        'fields exactly once, by key (a choice\'s boxes by option), and '
        'nothing else with a key', () {
      final form = parseFormDefinition(formText);
      final expected = <String>[];
      for (final field in form.allFields) {
        if (field.wordField != null) expected.add(field.fullKey);
        for (final option in field.options) {
          expected.add('${field.fullKey}#${option.key}');
        }
      }
      final drawn = <String>[];
      for (final b in layoutBlocks) {
        for (final item
            in (b['draw']! as List<Object?>).cast<Map<String, Object?>>()) {
          for (final kind in const ['box', 'blank']) {
            final key = item[kind] as String?;
            if (key == null) continue;
            final option = item['option'] as String?;
            drawn.add(option == null ? key : '$key#$option');
            final field = form.fieldByKey(key)!;
            expect(
              kind,
              field.kind == FormFieldKind.text ||
                      field.kind == FormFieldKind.longText
                  ? 'blank'
                  : 'box',
              reason: key,
            );
          }
        }
      }
      expect(drawn, hasLength(280 + 167));
      expect(drawn.toSet(), hasLength(drawn.length));
      expect(drawn.toSet(), expected.toSet());
    });

    test('S06-17 AC6: the generator refuses a box drawn twice and a field '
        'the page never draws', () {
      final measured = jsonDecode(measuredText) as Map<String, Object?>;
      final blocks = (measured['blocks']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final draw = (blocks[16]['draw']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final box = draw.firstWhere((i) => i['box'] != null);
      draw.add(Map.of(box));
      expect(
        () => generateFormLayout(jsonEncode(measured), formText),
        throwsA(isA<StateError>()),
      );
      draw
        ..removeLast()
        ..remove(box);
      expect(
        () => generateFormLayout(jsonEncode(measured), formText),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('S06-19 AC3: the generator carries room and stretch', () {
    List<Map<String, Object?>> items(Map<String, Object?> b) =>
        (b['draw']! as List<Object?>).cast<Map<String, Object?>>();

    test('S06-19 AC3: the layout\'s 167 blanks carry the measured file\'s '
        'room, and its upright rules its stretch', () {
      final measured = jsonDecode(measuredText) as Map<String, Object?>;
      final measuredBlocks = (measured['blocks']! as List<Object?>)
          .cast<Map<String, Object?>>();
      var blanks = 0;
      var stretching = 0;
      for (final (k, b) in layoutBlocks.indexed) {
        final from = items(measuredBlocks[k]);
        for (final (i, item) in items(b).indexed) {
          if (item['blank'] != null) {
            blanks++;
            expect(item['room'], isA<num>(), reason: '$item');
            expect(item['room'], from[i]['room'], reason: '$item');
          }
          if (item['vrule'] != null) {
            expect(item['hold'], from[i]['hold'], reason: '$item');
            if (item['hold'] == 'stretch') stretching++;
          }
        }
      }
      expect(blanks, 167);
      expect(stretching, 44);
    });

    test('S06-19 AC3: the reference table keeps each blank\'s room and each '
        'stretching item\'s hold, and no other hold', () {
      var rooms = 0;
      var stretch = 0;
      for (final p in referencePages) {
        for (final item
            in (p['items']! as List<Object?>).cast<Map<String, Object?>>()) {
          if (item['blank'] != null) {
            expect(item['room'], isA<num>(), reason: '$item');
            rooms++;
          }
          if (item.containsKey('hold')) {
            expect(item['hold'], 'stretch', reason: '$item');
            stretch++;
          }
        }
      }
      expect(rooms, 167);
      // 44 upright rules and the bands that run their block's height.
      expect(stretch, greaterThan(44));
    });

    test('S06-19 AC3: room and stretch place nothing: without them the '
        'generator places every item of the blank form where it does with '
        'them, with the same size', () {
      final measured = jsonDecode(measuredText) as Map<String, Object?>;
      for (final b
          in (measured['blocks']! as List<Object?>)
              .cast<Map<String, Object?>>()) {
        for (final item in items(b)) {
          item.remove('room');
          if (item['vrule'] != null && item['hold'] == 'stretch') {
            item['hold'] = 'bottom';
          }
        }
      }
      final before = generateFormLayout(jsonEncode(measured), formText);
      expect(before.formFile, isNot(contains('"room"')));
      Map<String, Object?> plain(Map<String, Object?> item) => Map.of(item)
        ..remove('room')
        ..remove('hold');
      final old = jsonDecode(before.reference) as Map<String, Object?>;
      final oldPages = (old['pages']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(old['pageCount'], reference['pageCount']);
      for (final (p, page) in referencePages.indexed) {
        expect(oldPages[p]['blocks'], page['blocks']);
        expect(oldPages[p]['contentBottom'], page['contentBottom']);
        final now = (page['items']! as List<Object?>)
            .cast<Map<String, Object?>>();
        final then = (oldPages[p]['items']! as List<Object?>)
            .cast<Map<String, Object?>>();
        expect(
          [for (final i in now) plain(i)],
          [for (final i in then) plain(i)],
        );
      }
    });
  });

  group('S06-17 AC7: the blank form flowed by design 6.7\'s rules', () {
    test('S06-17 AC7: nine pages, the count Word stored in TPWD\'s file', () {
      final measured = jsonDecode(measuredText) as Map<String, Object?>;
      final structure = measured['structure']! as Map<String, Object?>;
      final flowed = flowForm(layoutBlocks);
      expect(flowed.map((b) => b.page).toSet(), {1, 2, 3, 4, 5, 6, 7, 8, 9});
      expect(reference['pageCount'], 9);
      expect(referencePages, hasLength(9));
      expect(structure['storedPageCount'], 9);
    });

    test('S06-17 AC7: each page\'s first and last block', () {
      expect(
        [
          for (final p in referencePages)
            (
              ((p['blocks']! as List<Object?>).first! as Map)['id'],
              ((p['blocks']! as List<Object?>).last! as Map)['id'],
            ),
        ],
        [
          ('b1', 'b34'),
          ('b35', 'b75'),
          ('b76', 'b112'),
          ('b113', 'b151'),
          ('b152', 'b189'),
          ('b190', 'b225'),
          ('b226', 'b264'),
          ('b265', 'b302'),
          ('b303', 'b328'),
        ],
      );
    });

    test('S06-17 AC7: page 1\'s content runs to 709.43 pt (the number Q226 '
        'checks), so "Part IV" heads page 2', () {
      expect(referencePages.first['contentBottom'], 709.43);
      // What prints ends with Part III's box; two empty paragraphs follow.
      expect(referencePages.first['drawnBottom'], 681.83);
      final page2 = referencePages[1]['blocks']! as List<Object?>;
      expect((page2.first! as Map)['id'], 'b35');
      final measured = jsonDecode(measuredText) as Map<String, Object?>;
      final b35 = (measured['blocks']! as List<Object?>)[34]! as Map;
      expect(b35['text'], startsWith('Part IV.  Wildlife Management'));
    });

    test('S06-17 AC7: the four section rows start pages 4, 5, 7 and 8; page '
        '6 starts with supplemental food after a full page', () {
      String first(int page) =>
          ((referencePages[page - 1]['blocks']! as List<Object?>).first!
                  as Map)['id']!
              as String;
      final starts = [
        for (final b in layoutBlocks)
          if (b['startsPage'] == true) b['id'],
      ];
      expect(starts, ['b113', 'b152', 'b226', 'b265']);
      expect([first(4), first(5), first(7), first(8)], starts);
      expect(first(6), 'b190');
    });

    test('S06-17 AC7: every page of the reference has TPWD\'s footer with '
        'its own number, and nothing else below the text area', () {
      for (final p in referencePages) {
        final items = (p['items']! as List<Object?>)
            .cast<Map<String, Object?>>();
        final footer = items.where((i) => i['block'] == 'footer').toList();
        expect(footer, hasLength(3));
        expect(footer[0]['text'], 'PWD 888-W7000 (07/08)');
        expect(footer[1]['text'], '${p['page']}');
        expect(footer[1]['pageNumber'], isTrue);
        for (final item in items.where((i) => i['block'] != 'footer')) {
          final y = item['y'];
          final ys = [
            if (y is num) y,
            if (y is List<Object?>) ...y.cast<num>(),
            if (item['logo'] != null)
              ...(item['logo']! as List<Object?>).cast<num>().skip(1).take(1),
          ];
          for (final v in ys) {
            expect(v, inInclusiveRange(60, 720.1), reason: '$item');
          }
        }
      }
    });

    test('S06-17 AC7: a block that doesn\'t fit starts the next page, a '
        'block that stays with the next moves with it, and a paragraph\'s '
        'space before it is dropped at the top of a page', () {
      final flowed = flowForm([
        block('a', 600),
        block('heading', 20, keepWithNext: true),
        block('row', 90),
        block('para', 30, spaceBefore: 12),
        block('section', 10, startsPage: true),
      ]);
      expect(
        [for (final f in flowed) (f.page, f.top)],
        [(1, 72.0), (2, 72.0), (2, 92.0), (2, 182.0), (3, 72.0)],
      );
      final atTop = flowForm([
        block('a', 640),
        block('para', 30, spaceBefore: 12),
        block('next', 10),
      ]);
      expect(atTop[1].page, 2);
      expect(atTop[2].top, 72 + 30 - 12);
    });

    test('S06-17 AC7: blocks at the form\'s end that draw nothing open no '
        'page; one that draws is never cut', () {
      final flowed = flowForm([
        block('a', 640),
        block('notice', 5),
        block('hidden fields', 14, draws: false),
      ]);
      expect([for (final f in flowed) f.page], [1, 1, 1]);
      expect(
        () => flowForm([block('a', 640), block('b', 20, draws: true)]),
        returnsNormally,
      );
      expect(() => flowForm([block('tall', 700)]), throwsStateError);
    });
  });
}
