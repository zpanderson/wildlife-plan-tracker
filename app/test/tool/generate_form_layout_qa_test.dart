// QA's tests of tool/generate_form_layout.dart's flowForm (S06-17 AC7;
// design 6.7, rules 1 to 7), on the committed layout and on small cases
// (T1: this unit's one QA file).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/generate_form_layout.dart';

List<Map<String, Object?>> get layoutBlocks =>
    (((jsonDecode(File(formFile).readAsStringSync())
                    as Map<String, Object?>)['layout']!
                as Map<String, Object?>)['blocks']!
            as List<Object?>)
        .cast<Map<String, Object?>>();

bool draws(Map<String, Object?> block) =>
    (block['draw']! as List<Object?>).isNotEmpty;

/// A block [height] tall that draws one label, or nothing.
Map<String, Object?> block(
  String id,
  double height, {
  bool startsPage = false,
  bool draws = true,
}) => {
  'id': id,
  'height': height,
  'startsPage': startsPage,
  'draw': [
    if (draws) {'text': id, 'x': 72.0, 'y': 10.0},
  ],
};

void main() {
  group('QA S06-17 AC7 (round 2): rule 7 on the blank form', () {
    test('QA S06-17 AC7 (round 2): rule 7 moves no ink: without the blocks '
        'after the last one that draws, every other block keeps its page and '
        'top; every block that draws ends by 720 pt; the last one that draws '
        'is on page 9', () {
      final blocks = layoutBlocks;
      final last = blocks.lastIndexWhere(draws);
      expect(blocks.length - 1 - last, 1, reason: 'b328 alone trails');
      expect(blocks.last['id'], 'b328');
      final all = flowForm(blocks);
      final drawing = flowForm(blocks.sublist(0, last + 1));
      for (var k = 0; k <= last; k++) {
        expect(
          (all[k].page, all[k].top),
          (drawing[k].page, drawing[k].top),
          reason: '${blocks[k]['id']}',
        );
        if (draws(blocks[k])) {
          final bottom = all[k].top + (blocks[k]['height']! as num);
          expect(
            bottom,
            lessThanOrEqualTo(formTextBottom + 0.01),
            reason: '${blocks[k]['id']}',
          );
        }
      }
      expect(all[last].page, 9);
      expect(all.last.page, 9);
    });

    test('QA S06-17 AC7 (round 2): the certification date and the signature '
        "line are on page 9, the form's last page (the page to sign)", () {
      final blocks = layoutBlocks;
      final flowed = flowForm(blocks);
      int pageOf(bool Function(Map<String, Object?>) test) =>
          flowed[blocks.indexWhere(
                (b) => (b['draw']! as List<Object?>)
                    .cast<Map<String, Object?>>()
                    .any(test),
              )]
              .page;
      expect(pageOf((d) => d['blank'] == 'pwd888.certification.date'), 9);
      expect(pageOf((d) => d['text'] == 'Signature'), 9);
    });
  });

  group('QA S06-17 AC7 (round 2): rule 7 on small cases', () {
    test('QA S06-17 AC7 (round 2): several empty blocks at the end stay on '
        'the last page that draws, even past its bottom', () {
      final flowed = flowForm([
        block('a', 600),
        block('notice', 40),
        block('empty 1', 14, draws: false),
        block('empty 2', 14, draws: false),
      ]);
      expect([for (final f in flowed) f.page], [1, 1, 1, 1]);
      expect(flowed.last.top, 72 + 600 + 40 + 14);
    });

    // Replaces QA's "(round 2, as built, observation 13)" test, which
    // pinned the opposite; observation 13 is fixed (2026-12-10, Q234, T3).
    test('S06-17 AC7 (Q234, observation 13): a block after the last one '
        'that draws opens no page, even one that starts a page (rule 7 '
        'before rule 2), as layoutForm', () {
      final flowed = flowForm([
        block('a', 100),
        block('empty section', 14, startsPage: true, draws: false),
        block('empty 2', 14, startsPage: true, draws: false),
      ]);
      expect(
        [for (final f in flowed) (f.page, f.top)],
        [(1, 72.0), (1, 172.0), (1, 186.0)],
      );
      // One condition: an empty block that starts a page before a block
      // that draws still opens one, as does a block that draws.
      final inside = flowForm([
        block('a', 100),
        block('empty section', 14, startsPage: true, draws: false),
        block('b', 10),
        block('section', 10, startsPage: true),
      ]);
      expect([for (final f in inside) f.page], [1, 2, 2, 3]);
    });
  });
}
