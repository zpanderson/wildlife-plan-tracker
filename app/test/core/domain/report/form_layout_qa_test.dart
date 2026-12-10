// QA's tests of the form's pages (core/domain/report/form_layout.dart,
// layoutForm; S06-10, design 6.7) (T1: this unit's one QA file).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_page_spec.dart';

import '../../../support/forms/form_fonts.dart';

/// The bundled form file, its last block (b328, empty) marked as starting
/// a page, read through the parser as any form file is.
FormDefinition bundledWithTrailingStart() {
  final json = jsonDecode(
    File('assets/forms/pwd_888.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final blocks =
      ((json['layout']! as Map<String, Object?>)['blocks']! as List<Object?>)
          .cast<Map<String, Object?>>();
  final last = blocks.last;
  expect(last['id'], 'b328');
  expect(last['draw'], isEmpty);
  expect(last['startsPage'], isFalse);
  last['startsPage'] = true;
  return parseFormDefinition(jsonEncode(json));
}

/// A block [height] tall that draws one label, or nothing.
FormBlockSpec block(
  String id,
  double height, {
  bool startsPage = false,
  bool draws = true,
  bool keep = false,
}) => FormBlockSpec(
  id: id,
  height: height,
  basis: FormBasis.measured,
  startsPage: startsPage,
  canSplit: false,
  keepWithNext: keep,
  spaceBefore: 0,
  floating: false,
  draw: [
    if (draws)
      FormTextSpec(
        text: id,
        x: 72,
        y: 10,
        type: const FormType(FormFontFamily.arial, FormFontFace.regular, 11),
        hold: FormHold.top,
      ),
  ],
);

/// The bundled form with [blocks] for its layout.
FormDefinition withBlocks(List<FormBlockSpec> blocks) {
  final form = bundledForm();
  final spec = form.layout!;
  return FormDefinition(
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
}

/// Each placed block (its first part) with its page and top.
List<(String, int, double)> where(FormPages pages) => [
  for (final page in pages.pages)
    for (final b in page.blocks)
      if (b.part == 0) (b.id, page.number, b.top),
];

/// The page of the last block that draws anything.
int pageOfLastDrawing(FormDefinition form, FormPages pages) {
  final blocks = form.layout!.blocks;
  final last = blocks.lastWhere((b) => b.draw.isNotEmpty).id;
  return where(pages).lastWhere((w) => w.$1 == last).$2;
}

void main() {
  group('QA S06-10 AC7 (round 3): rule 7 comes before rule 2', () {
    test('QA S06-10 AC7 (round 3): the bundled form file with its empty last '
        'block (b328) marked as starting a page opens no page: nine pages, '
        'every block where the blank form has it, the page count the page of '
        'the last block that draws; without rule 7 it opens a tenth', () {
      final fonts = bundledFormFonts();
      final marked = bundledWithTrailingStart();
      expect(marked.layout!.blocks.last.startsPage, isTrue);
      final blank = layoutForm(bundledForm(), const {}, fonts);
      final laid = layoutForm(marked, const {}, fonts);
      expect(laid.pageCount, 9);
      expect(laid.pageCount, pageOfLastDrawing(marked, laid));
      expect(where(laid), where(blank));
      expect(laid.pages.last.blocks.last.id, 'b328');
      expect(laid.pageOfField, blank.pageOfField);
      // The check can fail: with rule 7 off, the forced start opens a page.
      final without = layoutForm(
        marked,
        const {},
        fonts,
        noEmptyLastPage: false,
      );
      expect(without.pageCount, 10);
      expect([for (final b in without.pages[9].blocks) b.id], ['b328']);
    });

    test('QA S06-10 AC7 (round 3): with answers that push the notice onto a '
        'tenth page, the marked b328 stays on it and opens no eleventh', () {
      final fonts = bundledFormFonts();
      final marked = bundledWithTrailingStart();
      final laid = layoutForm(marked, {
        'pwd888.part5.attachments': [for (var i = 0; i < 19; i++) 'line$i']
            .join('\n'),
        'pwd888.certification.date': 'a\nb',
      }, fonts);
      expect(laid.pageCount, 10);
      expect([for (final b in laid.pages[9].blocks) b.id], ['b327', 'b328']);
      expect(laid.pageCount, pageOfLastDrawing(marked, laid));
    });

    test('QA S06-10 AC7 (round 3): small layouts: one or two empty blocks at '
        'the end that start a page open none, even past a full page; an empty '
        'block that starts a page and has a drawing block after it still '
        'opens one (rule 2 holds there); a block that stays with the next '
        'keeps its page when the next is a trailing forced start', () {
      final fonts = bundledFormFonts();
      FormPages flow(List<FormBlockSpec> blocks) =>
          layoutForm(withBlocks(blocks), const {}, fonts);

      final one = flow([
        block('a', 100),
        block('end', 14, startsPage: true, draws: false),
      ]);
      expect(one.pageCount, 1);
      expect(where(one), [('a', 1, 72.0), ('end', 1, 172.0)]);

      final two = flow([
        block('a', 100),
        block('end 1', 14, startsPage: true, draws: false),
        block('end 2', 14, startsPage: true, draws: false),
      ]);
      expect(two.pageCount, 1);
      expect([for (final w in where(two)) w.$2], [1, 1, 1]);

      // The page is full: the trailing block lies past 720 pt on it.
      final full = flow([
        block('a', 640),
        block('end', 14, startsPage: true, draws: false),
      ]);
      expect(full.pageCount, 1);
      expect(full.pages.single.contentBottom, 72 + 640 + 14);

      // Not trailing: a drawing block follows, so the forced start holds.
      final middle = flow([
        block('a', 100),
        block('section', 14, startsPage: true, draws: false),
        block('b', 20),
      ]);
      expect(middle.pageCount, 2);
      expect(where(middle), [
        ('a', 1, 72.0),
        ('section', 2, 72.0),
        ('b', 2, 86.0),
      ]);

      final chained = flow([
        block('a', 600),
        block('notice', 40, keep: true),
        block('end', 14, startsPage: true, draws: false),
      ]);
      expect(chained.pageCount, 1);
      expect(where(chained), [
        ('a', 1, 72.0),
        ('notice', 1, 672.0),
        ('end', 1, 712.0),
      ]);

      // Each case opens a page with rule 7 off: the checks can fail.
      for (final blocks in [
        [block('a', 100), block('end', 14, startsPage: true, draws: false)],
        [block('a', 640), block('end', 14, startsPage: true, draws: false)],
      ]) {
        expect(
          layoutForm(
            withBlocks(blocks),
            const {},
            fonts,
            noEmptyLastPage: false,
          ).pageCount,
          2,
        );
      }
    });
  });
}
