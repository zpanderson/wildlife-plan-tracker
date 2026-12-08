// S06-10: the form's pages (layoutForm): the blank form against the
// reference table of TPWD's page (AC2, AC3), answers that fit (AC4), rows
// that grow (AC5, AC12), wrapping (AC6), where pages end (AC7), the worst
// case (AC8) and what the layout returns beside the pages (AC13). Design
// 6.7; S06-17's reference table, S06-19's room and stretch.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_page_spec.dart';

import '../../../support/forms/form_fonts.dart';

FormDefinition get form => bundledForm();
FormFonts get fonts => bundledFormFonts();
FormPageSpec get spec => form.layout!;

FormPages lay([Map<String, String> values = const {}, bool rule7 = true]) =>
    layoutForm(form, values, fonts, noEmptyLastPage: rule7);

final blank = lay();
final reference = formReference();
List<Map<String, Object?>> get refPages =>
    (reference['pages']! as List<Object?>).cast<Map<String, Object?>>();

List<Map<String, Object?>> refItems(Map<String, Object?> page) =>
    (page['items']! as List<Object?>).cast<Map<String, Object?>>();

/// A reference item's kind, as the layout's items are named.
String refKind(Map<String, Object?> item) {
  if (item['block'] == 'footer') {
    return item['pageNumber'] == true ? 'pageNumber' : 'footer';
  }
  return const [
    'text',
    'blank',
    'box',
    'rule',
    'side',
    'vrule',
    'band',
    'logo',
  ].firstWhere(item.containsKey);
}

/// A placed item's kind.
String kindOf(PlacedItem item) => switch (item) {
  PlacedText(role: PlacedTextRole.label) => 'text',
  PlacedText(role: PlacedTextRole.footer) => 'footer',
  PlacedText(role: PlacedTextRole.pageNumber) => 'pageNumber',
  PlacedText(role: PlacedTextRole.answer) => 'answer',
  PlacedText(role: PlacedTextRole.check) => 'check',
  PlacedBlank() => 'blank',
  PlacedBox() => 'box',
  PlacedRule() => 'rule',
  PlacedUpright(side: true) => 'side',
  PlacedUpright() => 'vrule',
  PlacedBand() => 'band',
  PlacedLogo() => 'logo',
};

/// Each page's items matched to the reference's, in order, of [kind].
Iterable<(int, PlacedItem, Map<String, Object?>)> matched(
  String kind, [
  FormPages? pages,
]) sync* {
  final laid = pages ?? blank;
  for (final (p, page) in refPages.indexed) {
    final mine = laid.pages[p].items.where((i) => kindOf(i) == kind).toList();
    final theirs = refItems(page).where((i) => refKind(i) == kind).toList();
    expect(mine, hasLength(theirs.length), reason: 'page ${p + 1} $kind');
    for (var i = 0; i < mine.length; i++) {
      expect(mine[i].block, theirs[i]['block'], reason: 'page ${p + 1}');
      yield (p + 1, mine[i], theirs[i]);
    }
  }
}

double n(Object? v) => (v! as num).toDouble();
List<double> pair(Object? v) => [
  for (final x in (v! as List<Object?>).cast<num>()) x.toDouble(),
];

/// A signature of where an item is, to tell whether anything moved.
String place(PlacedItem item) {
  String f(double v) => v.toStringAsFixed(3);
  return switch (item) {
    PlacedText() =>
      '${item.block} ${item.role.name} ${item.text} ${f(item.x)} ${f(item.y)}',
    PlacedBlank() =>
      '${item.block} blank ${item.key} ${f(item.x)} ${f(item.y)}',
    PlacedBox() =>
      '${item.block} box ${item.key} ${item.option} ${f(item.x)} ${f(item.y)}',
    PlacedRule() => '${item.block} rule ${f(item.x0)} ${f(item.y)}',
    PlacedUpright() =>
      '${item.block} upright ${f(item.x)} ${f(item.top)} ${f(item.bottom)}',
    PlacedBand() => '${item.block} band ${f(item.x0)} ${f(item.top)}',
    PlacedLogo() => '${item.block} logo ${f(item.x)} ${f(item.y)}',
  };
}

/// Every item with its page, in order.
List<(int, PlacedItem)> all(FormPages pages) => [
  for (final page in pages.pages)
    for (final item in page.items) (page.number, item),
];

/// Where block [id] (its first part) starts: its page and top.
(int, double) blockAt(FormPages pages, String id) {
  for (final page in pages.pages) {
    for (final b in page.blocks) {
      if (b.id == id) return (page.number, b.top);
    }
  }
  throw StateError('No block $id');
}

int blockIndex(String id) => spec.blocks.indexWhere((b) => b.id == id);

FormBlankSpec blankSpec(String key) => spec.blocks
    .expand((b) => b.draw)
    .whereType<FormBlankSpec>()
    .firstWhere((b) => b.key == key);

PlacedBlank placedBlank(FormPages pages, String key) =>
    all(pages)
        .map((e) => e.$2)
        .whereType<PlacedBlank>()
        .firstWhere((b) => b.key == key);

List<PlacedText> answerLines(FormPages pages, String key) => [
  for (final (_, item) in all(pages))
    if (item is PlacedText &&
        item.role == PlacedTextRole.answer &&
        item.field == key)
      item,
];

double pitchOf(FormBlankSpec b) => fonts.forType(b.type).pitch(b.type.size);

/// [count] lines for [key]: typed line breaks between short words.
String linesOf(int count) =>
    [for (var i = 0; i < count; i++) 'line$i'].join('\n');

/// Checks that, from the blank form to [grown], each block before [id]
/// stays where it was and each block after it on the same pages moves down
/// by [growth].
void movesAfter(FormPages grown, String id, double growth) {
  final at = blockIndex(id);
  for (final (k, b) in spec.blocks.indexed) {
    final (p0, t0) = blockAt(blank, b.id);
    final (p1, t1) = blockAt(grown, b.id);
    if (k < at || (k == at && !b.floating)) {
      expect(p1, p0, reason: '${b.id} before');
      expect(t1, closeTo(t0, 1e-6), reason: '${b.id} before');
    } else if (k > at && p0 == blockAt(blank, id).$1 && p1 == p0) {
      expect(t1 - t0, closeTo(growth, 1e-6), reason: '${b.id} after');
    }
  }
}

void main() {
  group('S06-10 AC2: the blank form matches TPWD\'s page (the reference '
      'table)', () {
    test('S06-10 AC2: nine pages, each block on the page and at the top '
        'the reference has it', () {
      expect(blank.pageCount, 9);
      expect(reference['pageCount'], 9);
      for (final (p, page) in refPages.indexed) {
        final mine = blank.pages[p].blocks;
        final theirs = (page['blocks']! as List<Object?>)
            .cast<Map<String, Object?>>();
        expect([for (final b in mine) b.id], [for (final b in theirs) b['id']]);
        for (final (i, b) in mine.indexed) {
          expect(b.top, closeTo(n(theirs[i]['top']), 0.005), reason: b.id);
          expect(b.part, 0);
        }
        expect(
          blank.pages[p].contentBottom,
          closeTo(n(page['contentBottom']), 0.005),
        );
      }
    });

    test('S06-10 AC2 (rule 7): page 9\'s blocks end at 726.88 pt, and '
        'without rule 7 the blank form has ten pages, the tenth holding '
        'only the last paragraph and the footer', () {
      expect(blank.pages[8].contentBottom, closeTo(726.88, 0.005));
      expect(blank.pages[8].blocks.last.id, 'b328');
      final without = lay(const {}, false);
      expect(without.pageCount, 10);
      expect([for (final b in without.pages[9].blocks) b.id], ['b328']);
      expect(
        [for (final i in without.pages[9].items) kindOf(i)],
        ['footer', 'pageNumber', 'footer'],
      );
      // Pages 1 to 9 are the same either way.
      for (var p = 0; p < 9; p++) {
        expect(
          [for (final i in without.pages[p].items) place(i)],
          [for (final i in blank.pages[p].items) place(i)],
        );
      }
    });

    test('S06-10 AC2: each label starts within 0.5 pt and its baseline is '
        'within 0.25 pt, in the same face and size', () {
      var count = 0;
      for (final (page, item, ref) in matched('text')) {
        final t = item as PlacedText;
        final where = 'page $page ${t.block} ${t.text}';
        expect(t.text, ref['text'], reason: where);
        expect(
          (t.x - n(ref['x'])).abs(),
          lessThanOrEqualTo(0.5),
          reason: where,
        );
        expect(
          (t.y - n(ref['y'])).abs(),
          lessThanOrEqualTo(0.25),
          reason: where,
        );
        expect(t.type.family.wordName, ref['font'], reason: where);
        expect(t.type.face.name, ref['face'], reason: where);
        expect(t.type.size, n(ref['size']), reason: where);
        count++;
      }
      expect(count, greaterThan(400));
    });

    test('S06-10 AC2: each word of each label is within 0.75 pt of where '
        'TPWD\'s PDF starts it (the reference table\'s "words", for the '
        'labels of measured blocks)', () {
      var words = 0;
      var labels = 0;
      for (final (page, item, ref) in matched('text')) {
        final t = item as PlacedText;
        final theirs = ref['words'];
        if (theirs == null) continue;
        labels++;
        final font = fonts[t.file];
        final starts = RegExp(r'\S+').allMatches(t.text).toList();
        final pdf = pair(theirs);
        expect(starts, hasLength(pdf.length), reason: t.text);
        for (final (i, m) in starts.indexed) {
          final mine =
              t.x + font.width(t.text.substring(0, m.start), t.type.size);
          expect(
            (mine - pdf[i]).abs(),
            lessThanOrEqualTo(0.75),
            reason: 'page $page ${t.block} "${t.text}" word "${m[0]}"',
          );
          words++;
        }
      }
      expect(labels, 307);
      expect(words, greaterThan(1000));
    });

    test('S06-10 AC2: each rule, side border, upright rule and band within '
        '0.5 pt, its thickness within 0.1 pt, and the same gray', () {
      for (final (page, item, ref) in matched('rule')) {
        final r = item as PlacedRule;
        final x = pair(ref['rule']);
        expect((r.x0 - x[0]).abs(), lessThanOrEqualTo(0.5));
        expect((r.x1 - x[1]).abs(), lessThanOrEqualTo(0.5));
        expect((r.y - n(ref['y'])).abs(), lessThanOrEqualTo(0.5));
        expect(
          (r.thickness - n(ref['thickness'])).abs(),
          lessThanOrEqualTo(0.1),
        );
        expect(r.gray, n(ref['gray']), reason: 'page $page ${r.block}');
      }
      for (final kind in const ['side', 'vrule']) {
        for (final (page, item, ref) in matched(kind)) {
          final u = item as PlacedUpright;
          final y = pair(ref['y']);
          final where = 'page $page ${u.block}';
          expect((u.x - n(ref[kind])).abs(), lessThanOrEqualTo(0.5));
          expect((u.top - y[0]).abs(), lessThanOrEqualTo(0.5), reason: where);
          expect(
            (u.bottom - y[1]).abs(),
            lessThanOrEqualTo(0.5),
            reason: where,
          );
          expect(
            (u.thickness - n(ref['thickness'])).abs(),
            lessThanOrEqualTo(0.1),
          );
          expect(u.gray, n(ref['gray']), reason: where);
        }
      }
      for (final (page, item, ref) in matched('band')) {
        final b = item as PlacedBand;
        final x = pair(ref['band']);
        final y = pair(ref['y']);
        final where = 'page $page ${b.block}';
        expect((b.x0 - x[0]).abs(), lessThanOrEqualTo(0.5), reason: where);
        expect((b.x1 - x[1]).abs(), lessThanOrEqualTo(0.5), reason: where);
        expect((b.top - y[0]).abs(), lessThanOrEqualTo(0.5), reason: where);
        expect((b.bottom - y[1]).abs(), lessThanOrEqualTo(0.5), reason: where);
        expect(b.gray, n(ref['gray']), reason: where);
      }
    });

    test('S06-10 AC2: each box\'s corners within 0.5 pt and its size within '
        '0.25 pt', () {
      var count = 0;
      for (final (page, item, ref) in matched('box')) {
        final b = item as PlacedBox;
        final where = 'page $page ${b.key} ${b.option}';
        expect(b.key, ref['box'], reason: where);
        expect(b.option, ref['option'], reason: where);
        final x = n(ref['x']), y = n(ref['y']);
        final w = n(ref['width']), h = n(ref['height']);
        expect((b.x - x).abs(), lessThanOrEqualTo(0.5), reason: where);
        expect((b.y - y).abs(), lessThanOrEqualTo(0.5), reason: where);
        expect((b.x + b.width - x - w).abs(), lessThanOrEqualTo(0.5));
        expect((b.y + b.height - y - h).abs(), lessThanOrEqualTo(0.5));
        expect((b.width - w).abs(), lessThanOrEqualTo(0.25), reason: where);
        expect((b.height - h).abs(), lessThanOrEqualTo(0.25), reason: where);
        expect(b.checked, isFalse);
        count++;
      }
      expect(count, 280);
    });

    test('S06-10 AC2: the logo\'s box within 0.5 pt, on page 1', () {
      final logos = matched('logo').toList();
      expect(logos, hasLength(1));
      final (page, item, ref) = logos.single;
      expect(page, 1);
      final l = item as PlacedLogo;
      final box = pair(ref['logo']);
      expect((l.x - box[0]).abs(), lessThanOrEqualTo(0.5));
      expect((l.y - box[1]).abs(), lessThanOrEqualTo(0.5));
      expect((l.width - box[2]).abs(), lessThanOrEqualTo(0.5));
      expect((l.height - box[3]).abs(), lessThanOrEqualTo(0.5));
    });

    test('S06-10 AC2: TPWD\'s footer on every page: the form\'s number, the '
        'page\'s number centered where TPWD has it, and the period', () {
      for (final (p, page) in refPages.indexed) {
        final mine = blank.pages[p].items
            .where((i) => i.block == 'footer')
            .cast<PlacedText>()
            .toList();
        final theirs = refItems(page)
            .where((i) => i['block'] == 'footer')
            .toList();
        expect(mine, hasLength(3));
        for (final (i, t) in mine.indexed) {
          final ref = theirs[i];
          expect(t.text, ref['text']);
          expect(t.y, n(ref['y']));
          expect(t.type.family.wordName, ref['font']);
          expect(t.type.size, n(ref['size']));
          if (t.role == PlacedTextRole.pageNumber) {
            final width = fonts[t.file].width(t.text, t.type.size);
            expect(t.x + width / 2, closeTo(n(ref['center']), 1e-9));
            expect(t.file, FormFontFile.serifRegular);
          } else {
            expect(t.x, n(ref['x']));
            expect(t.file, FormFontFile.sansRegular);
          }
        }
        expect(mine[1].text, '${p + 1}');
        expect(mine.first.text, 'PWD 888-W7000 (07/08)');
      }
    });
  });

  group('S06-10 AC3: nothing else is on a form page', () {
    test('S06-10 AC3: what the blank form places is the reference table\'s '
        'list, item for item, with nothing added', () {
      for (final (p, page) in refPages.indexed) {
        final mine = blank.pages[p].items;
        final theirs = refItems(page);
        expect(
          [for (final i in mine) '${i.block} ${kindOf(i)}'],
          [for (final i in theirs) '${i['block']} ${refKind(i)}'],
          reason: 'page ${p + 1}',
        );
      }
      // No answer and no X on the blank form; each blank prints nothing.
      expect(
        all(blank)
            .where((e) => kindOf(e.$2) == 'answer' || kindOf(e.$2) == 'check'),
        isEmpty,
      );
    });
  });

  group('S06-10 AC4: an answer that fits moves nothing', () {
    final before = [for (final (p, i) in all(blank)) '$p ${place(i)}'];

    test('S06-10 AC4: each of the 167 blanks in turn with a one-character '
        'answer: every other item stays where the blank form has it, and the '
        'answer is on the blank\'s baseline where it starts', () {
      final blanks = spec.blocks
          .expand((b) => b.draw)
          .whereType<FormBlankSpec>()
          .toList();
      expect(blanks, hasLength(167));
      for (final b in blanks) {
        final filled = lay({b.key: 'Q'});
        final placed = all(filled);
        final answers = [
          for (final (p, i) in placed)
            if (kindOf(i) == 'answer') (p, i as PlacedText),
        ];
        expect(answers, hasLength(1), reason: b.key);
        final (page, line) = answers.single;
        expect(line.text, 'Q');
        expect(line.field, b.key);
        final at = placedBlank(blank, b.key);
        expect((page, line.x), (blank.pageOfField[b.key], at.x), reason: b.key);
        expect(line.y, closeTo(at.y, 1e-9), reason: b.key);
        expect(line.file, fontFileFor(b.type));
        expect(
          [
            for (final (p, i) in placed)
              if (kindOf(i) != 'answer') '$p ${place(i)}',
          ],
          before,
          reason: b.key,
        );
        expect(filled.grown, isEmpty, reason: b.key);
      }
    });

    test('S06-10 AC4: each box checked: an X in 8 pt centered in it, and '
        'nothing moves', () {
      final boxes = spec.blocks
          .expand((b) => b.draw)
          .whereType<FormBoxSpec>()
          .toList();
      expect(boxes, hasLength(280));
      // Every check box, and each choice's options in turn.
      final choices = <String, List<String>>{};
      for (final b in boxes) {
        if (b.option != null) (choices[b.key] ??= []).add(b.option!);
      }
      final rounds = choices.values.map((o) => o.length).fold(1, math.max);
      final checked = <String>{};
      for (var r = 0; r < rounds; r++) {
        final values = {
          for (final b in boxes)
            if (b.option == null) b.key: 'yes',
          for (final MapEntry(:key, :value) in choices.entries)
            key: value[math.min(r, value.length - 1)],
        };
        final filled = lay(values);
        final placed = all(filled);
        expect([
          for (final (p, i) in placed)
            if (kindOf(i) != 'check') '$p ${place(i)}',
        ], before);
        final xs = [
          for (final (_, i) in placed)
            if (i is PlacedText && i.role == PlacedTextRole.check) i,
        ];
        for (final (_, item) in placed) {
          if (item is! PlacedBox) continue;
          final want = item.option == null
              ? true
              : values[item.key] == item.option;
          expect(item.checked, want, reason: '${item.key} ${item.option}');
          if (!item.checked) continue;
          checked.add('${item.key}#${item.option}');
          final x = xs.firstWhere(
            (t) =>
                t.field == item.key &&
                t.x > item.x &&
                t.x < item.x + item.width &&
                t.y > item.y &&
                t.y < item.y + item.height,
          );
          expect(x.text, 'X');
          expect(x.type.size, 8);
          expect(x.file, FormFontFile.sansRegular);
          final font = fonts[x.file];
          final width = font.width('X', 8);
          // Centered across, and the capital's middle on the box's middle.
          expect(x.x + width / 2, closeTo(item.x + item.width / 2, 1e-9));
          expect(
            x.y - font.capHeightAt(8) / 2,
            closeTo(item.y + item.height / 2, 1e-9),
          );
        }
      }
      expect(checked, hasLength(280));
    });
  });

  group('S06-10 AC5: an answer longer than its blank grows its row by what '
      'no longer fits in its room', () {
    test('S06-10 AC5: a blank with room for one line (riparian management\'s '
        '"Additional Information"): the second line adds one pitch and the '
        'first stays on the blank\'s baseline', () {
      const key = 'pwd888.habitat.riparian_management.additional';
      final b = blankSpec(key);
      final pitch = pitchOf(b);
      expect(b.room! - pitch, lessThan(0.05));
      final grown = lay({key: 'first line\nsecond line'});
      final growth = grown.grown.single;
      expect(growth.block, 'b85');
      expect(growth.fields, [key]);
      expect(growth.growth, closeTo(pitch, 0.02));
      expect(growth.growth, 2 * pitch - b.room!);
      final lines = answerLines(grown, key);
      expect([for (final l in lines) l.text], ['first line', 'second line']);
      final at = placedBlank(blank, key);
      // Within the room's measuring (12.66 pt against a pitch of 12.649).
      expect(lines[0].y, closeTo(at.y, 0.02));
      expect(lines[1].y - lines[0].y, closeTo(pitch, 1e-9));
      movesAfter(grown, 'b85', growth.growth);
    });

    test('S06-10 AC5: a bottom-held blank with spare room (riparian '
        'management\'s tree species, 15.72 pt): the row grows by less than a '
        'pitch and the last line sits on the rule', () {
      const key = 'pwd888.habitat.riparian_management.vegetation.trees.species';
      final b = blankSpec(key);
      final pitch = pitchOf(b);
      expect(b.hold, FormHold.bottom);
      expect(b.room, 15.72);
      final grown = lay({key: 'live oak\npecan'});
      final growth = grown.grown.single.growth;
      expect(growth, closeTo(2 * pitch - 15.72, 1e-9));
      expect(growth, lessThan(pitch));
      final lines = answerLines(grown, key);
      expect(lines, hasLength(2));
      final at = placedBlank(blank, key);
      // The rule under the blank: the next row's top border, across it.
      PlacedRule under(FormPages pages, double below) =>
          all(pages)
              .map((e) => e.$2)
              .whereType<PlacedRule>()
              .where((r) => r.x0 <= at.x && r.x1 >= at.x && r.y > below)
              .reduce((a, b) => a.y <= b.y ? a : b);
      final rule0 = under(blank, at.y);
      final rule1 = under(grown, lines.last.y);
      expect(rule1.y - rule0.y, closeTo(growth, 1e-9));
      // The last line is as far above the row's bottom rule as the blank
      // form's line was; the first went up into the room.
      expect(rule1.y - lines.last.y, closeTo(rule0.y - at.y, 1e-9));
      expect(lines.first.y, lessThan(at.y + growth));
      movesAfter(grown, 'b82', growth);
    });

    test('S06-10 AC5: Part I\'s "Current mailing address" (centered): the '
        'label moves down by half the growth and the lines stay centered', () {
      const key = 'pwd888.part1.mailing_address';
      final b = blankSpec(key);
      final pitch = pitchOf(b);
      expect(b.hold, FormHold.center);
      final grown = lay({key: '1 Ranch Road\nBox 2'});
      final growth = grown.grown.single.growth;
      expect(growth, closeTo(2 * pitch - b.room!, 1e-9));
      PlacedText label(FormPages pages) =>
          all(pages)
              .map((e) => e.$2)
              .whereType<PlacedText>()
              .firstWhere((t) => t.text == 'Current mailing address:');
      expect(label(grown).y - label(blank).y, closeTo(growth / 2, 1e-9));
      final lines = answerLines(grown, key);
      final at = placedBlank(blank, key);
      expect(
        (lines.first.y + lines.last.y) / 2,
        closeTo(at.y + growth / 2, 1e-9),
      );
      movesAfter(grown, 'b8', growth);
    });

    test('S06-10 AC5: the account number (floating, Liberation Serif at 12 '
        'pt, 13.80 pt between lines): its growth is added to the "Part I" '
        'line\'s block, and Part I\'s table moves down by it', () {
      const key = 'pwd888.part1.account_number';
      final b = blankSpec(key);
      expect(b.type.family, FormFontFamily.timesNewRoman);
      expect(fontFileFor(b.type), FormFontFile.serifRegular);
      final pitch = pitchOf(b);
      expect(pitch, closeTo(13.80, 0.005));
      final grown = lay({
        key: 'R-0001 (Example County), R-0002 (Other County)',
      });
      final lines = answerLines(grown, key);
      expect(lines, hasLength(2));
      expect(lines[1].y - lines[0].y, closeTo(pitch, 1e-9));
      final growth = grown.grown.single;
      expect(growth.block, 'b4');
      expect(growth.growth, closeTo(2 * pitch - 18.0, 1e-9));
      // The "Part I" line's block holds it: it is that much taller, and
      // Part I's table (b6 on) moves down by it.
      final b5 = grown.pages.first.blocks.firstWhere((x) => x.id == 'b5');
      expect(b5.height, closeTo(12.57 + growth.growth, 1e-9));
      expect(blockAt(grown, 'b5'), blockAt(blank, 'b5'));
      expect(
        blockAt(grown, 'b6').$2 - blockAt(blank, 'b6').$2,
        closeTo(growth.growth, 1e-9),
      );
      movesAfter(grown, 'b5', growth.growth);
    });

    test('S06-10 AC5: the year (47.2 pt of room): four lines of 10 pt fit '
        'before the title row grows; the fifth grows it', () {
      const key = 'pwd888.part1.year';
      final b = blankSpec(key);
      final pitch = pitchOf(b);
      expect(pitch, closeTo(11.50, 0.005));
      final four = lay({key: '2023\n2024\n2025\n2026'});
      expect(four.grown, isEmpty);
      expect(answerLines(four, key), hasLength(4));
      // The last line sits where the blank form's line is.
      expect(
        answerLines(four, key).last.y,
        closeTo(placedBlank(blank, key).y, 1e-9),
      );
      movesAfter(four, 'b1', 0);
      final five = lay({key: '2022\n2023\n2024\n2025\n2026'});
      final growth = five.grown.single.growth;
      expect(growth, closeTo(5 * pitch - 47.2, 1e-9));
      movesAfter(five, 'b1', growth);
    });

    test('S06-10 AC5: Part V\'s box (227.35 pt): 17 lines move nothing; the '
        '18th grows the box by what it needs', () {
      const key = 'pwd888.part5.attachments';
      final b = blankSpec(key);
      final pitch = pitchOf(b);
      final seventeen = lay({key: linesOf(17)});
      expect(seventeen.grown, isEmpty);
      expect(answerLines(seventeen, key), hasLength(17));
      movesAfter(seventeen, 'b318', 0);
      final eighteen = lay({key: linesOf(18)});
      final growth = eighteen.grown.single.growth;
      expect(growth, closeTo(18 * pitch - 227.35, 1e-9));
      expect(growth, lessThan(0.5));
      movesAfter(eighteen, 'b318', growth);
    });
  });

  group('S06-10 AC12: no border opens', () {
    /// For each block whose upright rules and side borders met the rules
    /// above and below them on the blank form, they still do in [grown].
    void bordersMeet(FormPages grown, List<String> ids) {
      for (final id in ids) {
        final (page, top) = blockAt(grown, id);
        final next = spec.blocks[blockIndex(id) + 1].id;
        final (nextPage, nextTop) = blockAt(grown, next);
        expect(nextPage, page);
        final uprights = grown.pages[page - 1].items
            .whereType<PlacedUpright>()
            .where((u) => u.block == id)
            .toList();
        expect(uprights, isNotEmpty, reason: id);
        final blank0 = blank.pages[blockAt(blank, id).$1 - 1].items
            .whereType<PlacedUpright>()
            .where((u) => u.block == id)
            .toList();
        final blankBottom = blockAt(blank, next).$2;
        for (final (i, u) in uprights.indexed) {
          // Its top keeps its distance from the block's top, and its
          // bottom reaches the next block's top as it did.
          expect(
            u.top - top,
            closeTo(blank0[i].top - blockAt(blank, id).$2, 1e-9),
          );
          expect(
            nextTop - u.bottom,
            closeTo(blankBottom - blank0[i].bottom, 1e-9),
          );
        }
      }
    }

    test('S06-10 AC12: Part I\'s rows, each grown by a long answer', () {
      final grown = lay({
        'pwd888.part1.owner_name': linesOf(3),
        'pwd888.part1.mailing_address': linesOf(4),
        'pwd888.part1.city_state_zip': linesOf(2),
        'pwd888.part1.phone': linesOf(3),
        'pwd888.part1.tract_name': linesOf(2),
        'pwd888.part1.additional_counties': linesOf(5),
      });
      expect([
        for (final g in grown.grown) g.block,
      ], containsAll(['b7', 'b8', 'b9', 'b10', 'b11', 'b12']));
      bordersMeet(grown, ['b7', 'b8', 'b9', 'b10', 'b11', 'b12']);
    });

    test('S06-10 AC12: a Part IV row with upright rules (pond construction\'s '
        'dam length and date, b116)', () {
      final grown = lay({
        'pwd888.erosion.pond_construction.dam_length': linesOf(3),
      });
      expect(grown.grown.single.block, 'b116');
      bordersMeet(grown, ['b116']);
    });
  });

  group('S06-10 AC6: wrapping', () {
    final sans = fonts[FormFontFile.sansRegular];

    test('S06-10 AC6: lines break at spaces, and no line is wider than its '
        'blank', () {
      final lines = wrapText(
        'Mesquite and cedar cleared from the north pasture by hand',
        120,
        sans,
        11,
      );
      expect(lines.length, greaterThan(1));
      expect(
        lines.join(' '),
        'Mesquite and cedar cleared from the north pasture by hand',
      );
      for (final l in lines) {
        expect(sans.width(l, 11), lessThanOrEqualTo(120));
        expect(l, isNot(startsWith(' ')));
        expect(l, isNot(endsWith(' ')));
      }
      // Each line is as full as it can be: the next word doesn't fit.
      for (var i = 0; i + 1 < lines.length; i++) {
        final next = lines[i + 1].split(' ').first;
        expect(sans.width('${lines[i]} $next', 11), greaterThan(120));
      }
    });

    test('S06-10 AC6: a word wider than its blank breaks between letters', () {
      const word = 'Supercalifragilisticexpialidocious';
      final lines = wrapText('A $word here', 50, sans, 11);
      expect(lines.first, 'A');
      expect(lines.join().replaceAll(' ', ''), 'A${word}here');
      for (final l in lines) {
        expect(sans.width(l, 11), lessThanOrEqualTo(50));
      }
      expect(lines.length, greaterThan(3));
    });

    test('S06-10 AC6: a typed line break starts a line, an empty line '
        'included', () {
      expect(wrapText('one\ntwo\r\nthree\n\nfive', 300, sans, 11), [
        'one',
        'two',
        'three',
        '',
        'five',
      ]);
      expect(wrapText('', 300, sans, 11), isEmpty);
    });

    test('S06-10 AC6: in the form, every answer line is within its blank', () {
      final values = {
        for (final b in spec.blocks.expand((b) => b.draw))
          if (b is FormBlankSpec)
            b.key:
                'Brush management on the north pasture, '
                'Supercalifragilisticexpialidocious, with a\nbreak',
      };
      final laid = lay(values);
      for (final (_, item) in all(laid)) {
        if (item is! PlacedText || item.role != PlacedTextRole.answer) {
          continue;
        }
        final b = blankSpec(item.field!);
        expect(item.x, b.x);
        expect(
          fonts[item.file].width(item.text, item.type.size),
          lessThanOrEqualTo(b.width + 1e-9),
          reason: '${item.field} "${item.text}"',
        );
      }
    });
  });

  group('S06-10 AC7: where a page ends', () {
    test('S06-10 AC7: the four section rows start a page whatever the '
        'answers', () {
      final values = {
        'pwd888.part1.mailing_address': linesOf(8),
        'pwd888.habitat.riparian_management.additional': linesOf(5),
        'pwd888.erosion.revegetation.additional': linesOf(30),
        'pwd888.predator.predator_control_method.other.describe': linesOf(40),
        'pwd888.food.food_plots.additional': linesOf(25),
      };
      final laid = lay(values);
      for (final id in const ['b113', 'b152', 'b226', 'b265']) {
        final (page, top) = blockAt(laid, id);
        expect(top, 72, reason: id);
        expect(laid.pages[page - 1].blocks.first.id, id);
      }
    });

    test(
      'S06-10 AC7: a long answer under habitat control gives ten pages: '
      'pages 4 on are pages 3 on of the blank form, but for their numbers',
      () {
        final laid = lay({
          'pwd888.habitat.riparian_management.additional': linesOf(3),
        });
        expect(laid.pageCount, 10);
        expect(laid.pages[3].blocks.first.id, isNot('b113'));
        expect(laid.pages[4].blocks.first.id, 'b113');
        for (var p = 4; p < 10; p++) {
          final mine = laid.pages[p].items;
          final theirs = blank.pages[p - 1].items;
          expect(mine.length, theirs.length);
          for (var i = 0; i < mine.length; i++) {
            if (kindOf(mine[i]) == 'pageNumber') {
              expect((mine[i] as PlacedText).text, '${p + 1}');
              continue;
            }
            expect(place(mine[i]), place(theirs[i]));
          }
        }
      },
    );

    test('S06-10 AC7: a block that doesn\'t fit moves whole, and a heading '
        'moves with the block it stays with (Part III\'s first row, b29)', () {
      // Grow Part I until b30 no longer fits on page 1 but b29 would.
      const key = 'pwd888.part1.mailing_address';
      final b29 = spec.blocks[blockIndex('b29')];
      final b30 = spec.blocks[blockIndex('b30')];
      FormPages? found;
      for (var lines = 2; lines < 60 && found == null; lines++) {
        final laid = lay({key: linesOf(lines)});
        final (p29, t29) = blockAt(laid, 'b29');
        final (p28, t28) = blockAt(laid, 'b28');
        final b28 = spec.blocks[blockIndex('b28')];
        final after28 = t28 + b28.height;
        if (p29 == 2 &&
            p28 == 1 &&
            after28 + b29.height <= 720 &&
            after28 + b29.height + b30.height > 720) {
          found = laid;
          expect(t29, 72);
          expect(blockAt(laid, 'b30'), (2, 72 + b29.height));
        }
      }
      expect(found, isNotNull);
      // Every block of the form is whole: none of page 1's is divided.
      for (final page in found!.pages) {
        for (final b in page.blocks) {
          expect(b.part, 0, reason: b.id);
        }
      }
    });

    test('S06-10 AC7: a block that may split divides between its lines, with '
        'its borders on both parts (Part V\'s box)', () {
      const key = 'pwd888.part5.attachments';
      final laid = lay({key: linesOf(40)});
      final parts = [
        for (final page in laid.pages)
          for (final b in page.blocks)
            if (b.id == 'b318') (page.number, b),
      ];
      expect(parts, hasLength(2));
      expect(parts[0].$1, 9);
      expect(parts[1].$1, 10);
      expect(parts[1].$2.top, 72);
      expect(parts[0].$2.top + parts[0].$2.height, lessThanOrEqualTo(720));
      for (final (page, part) in parts) {
        final sides = laid.pages[page - 1].items
            .whereType<PlacedUpright>()
            .where((u) => u.block == 'b318' && u.side)
            .toList();
        expect(sides, hasLength(2), reason: 'page $page');
        for (final s in sides) {
          expect(s.top, closeTo(part.top, 1e-9));
          expect(s.bottom, closeTo(part.top + part.height, 1e-9));
        }
      }
      // Between lines: each line whole on one page, all 40 in order.
      final lines = answerLines(laid, key);
      expect(
        [for (final l in lines) l.text],
        [for (var i = 0; i < 40; i++) 'line$i'],
      );
      for (final (page, item) in all(laid)) {
        if (item is PlacedText && item.field == key) {
          expect(item.y, lessThanOrEqualTo(720), reason: 'page $page');
        }
      }
    });

    test('S06-10 AC7: a block taller than a page divides even when it may '
        'not split (riparian management\'s "Additional Information", 60 '
        'lines)', () {
      const key = 'pwd888.habitat.riparian_management.additional';
      expect(spec.blocks[blockIndex('b85')].canSplit, isFalse);
      final laid = lay({key: linesOf(60)});
      final parts = [
        for (final page in laid.pages)
          for (final b in page.blocks)
            if (b.id == 'b85') b,
      ];
      expect(parts.length, greaterThanOrEqualTo(2));
      expect(answerLines(laid, key), hasLength(60));
      // Every page but the last ends inside the text area (the last holds
      // the form's trailing paragraph, rule 7).
      for (final page in laid.pages.take(laid.pageCount - 1)) {
        expect(page.contentBottom, lessThanOrEqualTo(720 + 1e-6));
      }
    });

    test(
      'S06-10 AC7: every page has TPWD\'s footer, and the numbers run on',
      () {
        final laid = lay({
          'pwd888.habitat.riparian_management.additional': linesOf(120),
          'pwd888.part5.attachments': linesOf(60),
        });
        expect(laid.pageCount, greaterThan(11));
        for (final page in laid.pages) {
          final footer = page.items
              .where((i) => i.block == 'footer')
              .cast<PlacedText>()
              .toList();
          expect(
            [for (final f in footer) f.text],
            ['PWD 888-W7000 (07/08)', '${page.number}', '.'],
          );
        }
        expect(
          [for (final p in laid.pages) p.number],
          [for (var i = 1; i <= laid.pageCount; i++) i],
        );
      },
    );

    test('S06-10 AC7 (rule 3): a floating row is on its next block\'s page, '
        'placed from that block\'s top, and never divided', () {
      final (p4, t4) = blockAt(blank, 'b4');
      expect(blockAt(blank, 'b5'), (p4, t4));
      final account = placedBlank(blank, 'pwd888.part1.account_number');
      expect(account.y, closeTo(t4 + blankSpec(account.key).y, 1e-9));
      final (p322, t322) = blockAt(blank, 'b322');
      expect(blockAt(blank, 'b323'), (p322, t322));
      // A chain that moves the anchor moves the floating row with it.
      final laid = lay({'pwd888.part5.attachments': linesOf(19)});
      expect(blockAt(laid, 'b322').$1, blockAt(laid, 'b323').$1);
      for (final page in laid.pages) {
        for (final b in page.blocks.where((b) => b.id == 'b322')) {
          expect(b.part, 0);
          expect(b.height, 0);
        }
      }
    });

    test('S06-10 AC7 (rule 3): a chain of blocks that stay with the next moves '
        'together, never across a forced page start; a chain that wouldn\'t '
        'fit on an empty page is flowed block by block', () {
      FormBlockSpec block(
        String id,
        double height, {
        bool keep = false,
        bool starts = false,
        bool split = false,
      }) => FormBlockSpec(
        id: id,
        height: height,
        basis: FormBasis.measured,
        startsPage: starts,
        canSplit: split,
        keepWithNext: keep,
        spaceBefore: 0,
        floating: false,
        draw: [
          FormTextSpec(
            text: id,
            x: 72,
            y: 10,
            type: const FormType(
              FormFontFamily.arial,
              FormFontFace.regular,
              11,
            ),
            hold: FormHold.top,
          ),
        ],
      );
      FormPages flow(List<FormBlockSpec> blocks) =>
          layoutForm(_withBlocks(blocks), const {}, fonts);
      List<(String, int, double)> where(FormPages pages) => [
        for (final page in pages.pages)
          for (final b in page.blocks) (b.id, page.number, b.top),
      ];
      // a fills most of page 1; the chain h1, h2, row needs 60 pt and goes
      // to page 2 together.
      expect(
        where(
          flow([
            block('a', 600),
            block('h1', 20, keep: true),
            block('h2', 20, keep: true),
            block('row', 20),
          ]),
        ),
        [('a', 1, 72), ('h1', 2, 72), ('h2', 2, 92), ('row', 2, 112)],
      );
      // The chain stops at a forced start: h1 stays, the section starts
      // page 2.
      expect(
        where(
          flow([
            block('a', 600),
            block('h1', 20, keep: true),
            block('section', 20, starts: true),
          ]),
        ),
        [('a', 1, 72), ('h1', 1, 672), ('section', 2, 72)],
      );
      // A chain taller than a page: block by block.
      expect(
        where(
          flow([
            block('a', 100),
            block('h1', 400, keep: true),
            block('h2', 300),
          ]),
        ),
        [('a', 1, 72), ('h1', 1, 172), ('h2', 2, 72)],
      );
    });

    test('S06-10 AC7 (rule 6): b14\'s 12 pt space before is dropped when a '
        'long Part I answer pushes "Part II" to the top of page 2, and kept '
        'otherwise', () {
      final b14 = spec.blocks[blockIndex('b14')];
      expect(b14.spaceBefore, 12);
      PlacedText heading(FormPages pages) =>
          all(pages)
              .map((e) => e.$2)
              .whereType<PlacedText>()
              .firstWhere((t) => t.block == 'b14');
      final label = b14.draw.whereType<FormTextSpec>().first;
      // Kept on the blank form: the heading is 12 pt below the block's top.
      final (p0, t0) = blockAt(blank, 'b14');
      expect(p0, 1);
      expect(heading(blank).y, closeTo(t0 + label.y, 1e-9));
      FormPages? pushed;
      for (var lines = 2; lines < 80 && pushed == null; lines++) {
        final laid = lay({'pwd888.part1.mailing_address': linesOf(lines)});
        final (p, top) = blockAt(laid, 'b14');
        if (p == 2) {
          pushed = laid;
          expect(top, 72);
          expect(laid.pages[1].blocks.first.id, 'b14');
        }
      }
      expect(pushed, isNotNull);
      expect(heading(pushed!).y, closeTo(72 + label.y - 12, 1e-9));
    });

    test('S06-10 AC7 (rule 7): a filled-in form whose notice ends within '
        '13.8 pt of 720 has no extra page; when the notice itself doesn\'t '
        'fit, it starts a page and the count includes it', () {
      const key = 'pwd888.part5.attachments';
      final close = lay({key: linesOf(18)});
      expect(close.pageCount, 9);
      final notice = close.pages[8].blocks.firstWhere((b) => b.id == 'b327');
      final end = notice.top + notice.height;
      expect(720 - end, inExclusiveRange(0, 13.8));
      expect(close.pages[8].blocks.last.id, 'b328');
      // Part V's box a line more, and the date signed two lines: the
      // signature line still fits on page 9, the notice's first line
      // doesn't.
      final over = lay({
        key: linesOf(19),
        'pwd888.certification.date': linesOf(2),
      });
      final b326 = over.pages[8].blocks.firstWhere((b) => b.id == 'b326');
      expect(b326.top + b326.height, lessThanOrEqualTo(720));
      expect(over.pageCount, 10);
      expect([for (final b in over.pages[9].blocks) b.id], ['b327', 'b328']);
      expect(over.pageOfField['pwd888.certification.date'], 9);
    });
  });

  group('S06-10 AC8: the worst case', () {
    test('S06-10 AC8: the longest allowed value in every field, with a typed '
        'line break after every character in one longText: laid out within '
        '5 s, every character on the pages in order, and nothing but the '
        'footer outside the text area', () {
      const words =
          'Mesquite and cedar cleared, 42.5 acres; '
          'Supercalifragilisticexpialidocious fences ';
      String longest(int length) =>
          (words * (length ~/ words.length + 1)).substring(0, length);
      final values = <String, String>{};
      String? stepped;
      for (final field in form.allFields) {
        switch (field.kind) {
          case FormFieldKind.text:
            values[field.fullKey] = longest(formTextMaxLength);
          case FormFieldKind.longText:
            if (stepped == null) {
              stepped = field.fullKey;
              values[field.fullKey] = [
                for (var i = 0; i < formLongTextMaxLength ~/ 2; i++)
                  String.fromCharCode(0x41 + i % 26),
              ].join('\n');
            } else {
              values[field.fullKey] = longest(formLongTextMaxLength);
            }
          case FormFieldKind.check:
            values[field.fullKey] = 'yes';
          case FormFieldKind.choice:
            values[field.fullKey] = field.options.first.key;
          case FormFieldKind.unknown:
            break;
        }
      }
      expect(stepped, isNotNull);
      final clock = Stopwatch()..start();
      final laid = lay(values);
      clock.stop();
      // ignore: avoid_print
      print(
        'S06-10 AC8: ${laid.pageCount} pages, '
        '${values.values.fold(0, (s, v) => s + v.length)} characters, laid '
        'out in ${clock.elapsedMilliseconds} ms',
      );
      expect(clock.elapsed, lessThan(const Duration(seconds: 5)));
      for (final MapEntry(:key, :value) in values.entries) {
        if (value == 'yes' || blankSpecOrNull(key) == null) continue;
        final printed = answerLines(laid, key).map((l) => l.text).join();
        expect(
          printed.replaceAll(RegExp(r'\s'), ''),
          value.replaceAll(RegExp(r'\s'), ''),
          reason: key,
        );
      }
      expect(
        answerLines(laid, stepped!),
        hasLength(formLongTextMaxLength ~/ 2),
      );
      for (final (page, item) in all(laid)) {
        if (item.block == 'footer') continue;
        final ys = switch (item) {
          PlacedText() => [item.y],
          PlacedBlank() => [item.y],
          PlacedBox() => [item.y, item.y + item.height],
          PlacedRule() => [item.y, item.y + item.thickness],
          PlacedUpright() => [item.top, item.bottom],
          PlacedBand() => [item.top, item.bottom],
          PlacedLogo() => [item.y, item.y + item.height],
        };
        for (final y in ys) {
          expect(
            y,
            inInclusiveRange(72 - 1e-6, 720 + 1e-6),
            reason: 'page $page ${place(item)}',
          );
        }
      }
    });
  });

  group('S06-10 AC13: beside the pages, each field\'s page and the rows '
      'that grew', () {
    test('S06-10 AC13: the page each field is drawn on, for every field the '
        'page draws', () {
      final keys = <String>{
        for (final b in spec.blocks)
          for (final d in b.draw)
            if (d is FormBlankSpec) d.key else if (d is FormBoxSpec) d.key,
      };
      expect(blank.pageOfField.keys.toSet(), keys);
      expect(blank.pageOfField['pwd888.part1.year'], 1);
      expect(blank.pageOfField['pwd888.certification.date'], 9);
      for (final (page, item) in all(blank)) {
        if (item is PlacedBlank) {
          expect(blank.pageOfField[item.key], page);
        }
      }
    });

    test('S06-10 AC13: the rows that grew, by how much, and which answers '
        'made them grow; the page to sign moves with the answers', () {
      final laid = lay({
        'pwd888.part1.tract_name': linesOf(3),
        'pwd888.part1.majority_county': linesOf(2),
        'pwd888.part1.phone': 'x',
        'pwd888.part5.attachments': linesOf(21),
      });
      expect([for (final g in laid.grown) g.block], ['b11', 'b318']);
      final b11 = laid.grown.first;
      expect(b11.fields, [
        'pwd888.part1.tract_name',
        'pwd888.part1.majority_county',
      ]);
      final pitch = pitchOf(blankSpec('pwd888.part1.tract_name'));
      expect(
        b11.growth,
        closeTo(3 * pitch - blankSpec('pwd888.part1.tract_name').room!, 1e-9),
      );
      // The certification's date is on page 9; the form has ten.
      expect(laid.pageCount, 10);
      expect(laid.pageOfField['pwd888.certification.date'], 9);
    });
  });
}

FormBlankSpec? blankSpecOrNull(String key) {
  for (final b in spec.blocks) {
    for (final d in b.draw) {
      if (d is FormBlankSpec && d.key == key) return d;
    }
  }
  return null;
}

/// The bundled form with [blocks] as its layout and no footer but the page
/// number.
FormDefinition _withBlocks(List<FormBlockSpec> blocks) => FormDefinition(
  format: form.format,
  version: form.version,
  form: form.form,
  number: form.number,
  revision: form.revision,
  source: form.source,
  logo: null,
  catalogNotOnForm: const [],
  parts: const [],
  layout: FormPageSpec(page: spec.page, footer: spec.footer, blocks: blocks),
);
