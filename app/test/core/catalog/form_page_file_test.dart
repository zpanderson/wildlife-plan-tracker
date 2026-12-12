// S06-10 AC14: the form file's `layout`, read into domain types
// (core/catalog/form_page_file.dart) with design 6.4's tolerance (D16): a
// property it doesn't know is ignored; a drawn thing whose first name it
// doesn't know is skipped; a hold, font or face it doesn't know reads as
// top, Arial and regular; a blank without room reads as one line's pitch;
// a block, or a known drawn thing, without its required numbers makes the
// file unreadable (D13).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_file.dart';
import 'package:wildlife_plan_tracker/core/catalog/form_page_file.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_definition.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_page_spec.dart';

import '../../support/forms/form_fonts.dart';

/// A small layout: the page, TPWD's footer and one block that draws one
/// of each thing. [edit] changes it before it is read.
Map<String, Object?> layoutJson([
  void Function(Map<String, Object?> json)? edit,
]) {
  final json = <String, Object?>{
    'page': {'width': 612, 'height': 792, 'top': 72, 'bottom': 720},
    'footer': [
      {
        'text': 'PWD 888-W7000 (07/08)',
        'x': 72,
        'y': 744.96,
        'font': 'Arial',
        'face': 'regular',
        'size': 8,
      },
      {
        'pageNumber': true,
        'center': 306,
        'y': 748.68,
        'font': 'Times New Roman',
        'face': 'regular',
        'size': 12,
      },
    ],
    'blocks': [
      {
        'id': 'b1',
        'height': 20.5,
        'basis': 'measured',
        'startsPage': false,
        'canSplit': true,
        'draw': [
          {
            'band': [50, 560],
            'y': [0, 20.5],
            'gray': 0.88,
            'hold': 'stretch',
          },
          {'side': 52.86, 'thickness': 2.22, 'gray': 0},
          {
            'vrule': 400,
            'y': [0.24, 20.5],
            'thickness': 0.24,
            'gray': 0,
            'hold': 'stretch',
          },
          {
            'rule': [60, 500],
            'y': 0,
            'thickness': 0.24,
            'gray': 0,
            'hold': 'top',
          },
          {
            'box': 'fixture.item.check',
            'x': 60,
            'y': 4,
            'width': 9.84,
            'height': 10.14,
            'line': 0.48,
            'hold': 'bottom',
          },
          {
            'box': 'fixture.item.choice',
            'option': 'yes',
            'x': 80,
            'y': 4,
            'width': 9.84,
            'height': 10.14,
            'line': 0.48,
            'hold': 'center',
          },
          {
            'logo': [50.4, 0, 47.52, 47.22],
          },
          {
            'text': 'Acres:',
            'x': 100,
            'y': 14,
            'font': 'Arial',
            'face': 'bold',
            'size': 11,
            'hold': 'bottom',
          },
          {
            'blank': 'fixture.item.acres',
            'x': 140,
            'y': 14,
            'width': 200,
            'font': 'Times New Roman',
            'face': 'regular',
            'size': 12,
            'hold': 'bottom',
            'room': 18.0,
          },
        ],
      },
      {
        'id': 'b2',
        'height': 0,
        'basis': 'computed',
        'startsPage': true,
        'canSplit': false,
        'keepWithNext': true,
        'spaceBefore': 12,
        'floating': true,
        'draw': <Object?>[],
      },
    ],
  };
  edit?.call(json);
  return json;
}

Map<String, Object?> block(Map<String, Object?> json, [int i = 0]) =>
    (json['blocks']! as List<Object?>)[i]! as Map<String, Object?>;

List<Object?> drawOf(Map<String, Object?> json, [int i = 0]) =>
    block(json, i)['draw']! as List<Object?>;

Map<String, Object?> item(Map<String, Object?> json, String first) =>
    drawOf(json)
        .cast<Map<String, Object?>>()
        .firstWhere((i) => i.containsKey(first));

void main() {
  group('S06-10 AC14: the parser reads the layout into domain types', () {
    test('S06-10 AC14: every name of design 6.4\'s table is read', () {
      final spec = parseFormPageSpec(layoutJson());
      expect(
        (spec.page.width, spec.page.height, spec.page.top, spec.page.bottom),
        (612.0, 792.0, 72.0, 720.0),
      );
      expect(spec.page.textHeight, 648);
      final number = spec.footer[1];
      expect(spec.footer.first.text, 'PWD 888-W7000 (07/08)');
      expect(spec.footer.first.x, 72);
      expect(number.pageNumber, isTrue);
      expect(number.center, 306);
      expect(
        number.type,
        const FormType(FormFontFamily.timesNewRoman, FormFontFace.regular, 12),
      );
      final b1 = spec.blocks.first;
      expect((b1.id, b1.height, b1.basis), ('b1', 20.5, FormBasis.measured));
      expect(
        (b1.startsPage, b1.canSplit, b1.keepWithNext),
        (false, true, false),
      );
      expect((b1.spaceBefore, b1.floating), (0.0, false));
      final b2 = spec.blocks[1];
      expect(
        (b2.basis, b2.startsPage, b2.keepWithNext),
        (FormBasis.computed, true, true),
      );
      expect((b2.spaceBefore, b2.floating), (12.0, true));
      expect(b2.draw, isEmpty);
      final [
        band as FormBandSpec,
        side as FormSideSpec,
        upright as FormUprightSpec,
        rule as FormRuleSpec,
        box as FormBoxSpec,
        choice as FormBoxSpec,
        logo as FormLogoSpec,
        text as FormTextSpec,
        blank as FormBlankSpec,
      ] = b1.draw;
      expect(
        (band.x0, band.x1, band.top, band.bottom, band.gray, band.hold),
        (50.0, 560.0, 0.0, 20.5, 0.88, FormHold.stretch),
      );
      expect((side.x, side.thickness, side.gray), (52.86, 2.22, 0.0));
      expect(
        (upright.x, upright.top, upright.bottom, upright.hold),
        (400.0, 0.24, 20.5, FormHold.stretch),
      );
      expect(
        (rule.x0, rule.x1, rule.y, rule.thickness, rule.hold),
        (60.0, 500.0, 0.0, 0.24, FormHold.top),
      );
      expect(
        (box.key, box.option, box.width, box.height, box.line),
        ('fixture.item.check', null, 9.84, 10.14, 0.48),
      );
      expect(box.hold, FormHold.bottom);
      expect((choice.option, choice.hold), ('yes', FormHold.center));
      expect(
        (logo.x, logo.y, logo.width, logo.height),
        (50.4, 0.0, 47.52, 47.22),
      );
      expect(
        (text.text, text.x, text.y, text.hold),
        ('Acres:', 100.0, 14.0, FormHold.bottom),
      );
      expect(
        text.type,
        const FormType(FormFontFamily.arial, FormFontFace.bold, 11),
      );
      expect(
        (blank.key, blank.width, blank.room),
        ('fixture.item.acres', 200.0, 18.0),
      );
      expect(blank.type.family, FormFontFamily.timesNewRoman);
    });

    test('S06-10 AC14: the bundled file\'s layout: 328 blocks, TPWD\'s '
        'footer, every box and blank with its key, every blank with its '
        'room', () {
      final form = parseFormDefinition(
        File('assets/forms/pwd_888.json').readAsStringSync(),
      );
      final spec = form.layout!;
      expect(spec.blocks, hasLength(328));
      expect(spec.footer, hasLength(3));
      final draw = spec.blocks.expand((b) => b.draw).toList();
      expect(draw.whereType<FormBoxSpec>(), hasLength(280));
      final blanks = draw.whereType<FormBlankSpec>().toList();
      expect(blanks, hasLength(167));
      expect(blanks.every((b) => b.room != null), isTrue);
      expect(draw.whereType<FormUprightSpec>(), hasLength(53));
      expect(
        draw.whereType<FormUprightSpec>().where(
          (u) => u.hold == FormHold.stretch,
        ),
        hasLength(44),
      );
      expect(draw.whereType<FormLogoSpec>(), hasLength(1));
      expect(
        [
          for (final b in spec.blocks)
            if (b.floating) b.id,
        ],
        ['b4', 'b322'],
      );
      expect(
        [
          for (final b in spec.blocks)
            if (b.keepWithNext) b.id,
        ],
        ['b5', 'b14', 'b29', 'b35', 'b226', 'b328'],
      );
      expect(
        [
          for (final b in spec.blocks)
            if (b.startsPage) b.id,
        ],
        ['b113', 'b152', 'b226', 'b265'],
      );
      expect(spec.blocks[13].spaceBefore, 12);
      // Every box and blank names a field of `parts`.
      for (final d in draw) {
        final key = switch (d) {
          FormBoxSpec(:final key) => key,
          FormBlankSpec(:final key) => key,
          _ => null,
        };
        if (key != null) expect(form.fieldByKey(key), isNotNull, reason: key);
      }
    });
  });

  group('S06-10 AC14: what this build doesn\'t know is read, not refused '
      '(D16)', () {
    test('S06-10 AC14: a property it doesn\'t know is ignored', () {
      final plain = parseFormPageSpec(layoutJson());
      final extra = parseFormPageSpec(
        layoutJson((json) {
          json['later'] = {'anything': 1};
          (json['page']! as Map<String, Object?>)['bleed'] = 9;
          block(json)['shade'] = 'light';
          item(json, 'text')['kerning'] = true;
          item(json, 'blank')['maxLines'] = 3;
        }),
      );
      expect(
        extra.blocks.first.draw,
        hasLength(plain.blocks.first.draw.length),
      );
      final text = extra.blocks.first.draw.whereType<FormTextSpec>().single;
      expect(text.text, 'Acres:');
    });

    test('S06-10 AC14: a drawn thing whose first name it doesn\'t know is '
        'skipped, and so is a footer item that is neither a text nor the '
        'page\'s number', () {
      final spec = parseFormPageSpec(
        layoutJson((json) {
          drawOf(json).insert(0, {
            'circle': [100, 10],
            'r': 3,
            'hold': 'top',
          });
          drawOf(json).add({'barcode': 'x'});
          (json['footer']! as List<Object?>).add({'image': 'seal.png'});
        }),
      );
      expect(spec.blocks.first.draw, hasLength(9));
      expect(spec.footer, hasLength(2));
    });

    test('S06-10 AC14: a hold, font or face it doesn\'t know reads as top, '
        'Arial and regular', () {
      final spec = parseFormPageSpec(
        layoutJson((json) {
          item(json, 'text')
            ..['hold'] = 'baseline'
            ..['font'] = 'Helvetica Neue'
            ..['face'] = 'semibold';
          item(json, 'rule')['hold'] = 7;
          item(json, 'blank')
            ..remove('font')
            ..remove('face')
            ..remove('hold');
        }),
      );
      final draw = spec.blocks.first.draw;
      final text = draw.whereType<FormTextSpec>().single;
      expect(text.hold, FormHold.top);
      expect(
        text.type,
        const FormType(FormFontFamily.arial, FormFontFace.regular, 11),
      );
      expect(draw.whereType<FormRuleSpec>().single.hold, FormHold.top);
      final blank = draw.whereType<FormBlankSpec>().single;
      expect(
        (blank.type.family, blank.type.face, blank.hold),
        (FormFontFamily.arial, FormFontFace.regular, FormHold.top),
      );
    });

    test('S06-10 AC14: a blank without room reads as one line\'s pitch: a '
        'second line grows its row by one pitch', () {
      final spec = parseFormPageSpec(
        layoutJson((json) => item(json, 'blank').remove('room')),
      );
      final blank = spec.blocks.first.draw.whereType<FormBlankSpec>().single;
      expect(blank.room, isNull);
      final fonts = bundledFormFonts();
      final form = bundledForm();
      final small = FormDefinition(
        format: form.format,
        version: form.version,
        form: form.form,
        number: form.number,
        revision: form.revision,
        source: form.source,
        logo: null,
        catalogNotOnForm: const [],
        parts: const [],
        layout: FormPageSpec(
          page: spec.page,
          footer: spec.footer,
          blocks: [spec.blocks.first],
        ),
      );
      final pitch = fonts.forType(blank.type).pitch(blank.type.size);
      final one = layoutForm(small, {blank.key: 'one'}, fonts);
      expect(one.grown, isEmpty);
      expect(one.pages.single.blocks.single.height, 20.5);
      final placed = one.pages.single.items.whereType<PlacedBlank>().single;
      expect(placed.room, pitch);
      final two = layoutForm(small, {blank.key: 'one\ntwo'}, fonts);
      expect(two.grown.single.growth, closeTo(pitch, 1e-9));
    });
  });

  group('S06-10 AC14: what makes the file unreadable', () {
    void unreadable(void Function(Map<String, Object?> json) edit) {
      expect(() => parseFormPageSpec(layoutJson(edit)), throwsFormatException);
    }

    test('S06-10 AC14: a block without its id, height or draw list', () {
      unreadable((json) => block(json).remove('height'));
      unreadable((json) => block(json)['height'] = '20');
      unreadable((json) => block(json).remove('id'));
      unreadable((json) => block(json).remove('draw'));
      unreadable((json) => block(json)['spaceBefore'] = 'twelve');
    });

    test('S06-10 AC14: the page or the footer without their numbers', () {
      unreadable(
        (json) => (json['page']! as Map<String, Object?>).remove('bottom'),
      );
      unreadable((json) => json.remove('blocks'));
      unreadable(
        (json) =>
            ((json['footer']! as List<Object?>)[1]! as Map<String, Object?>)
                .remove('center'),
      );
      unreadable(
        (json) =>
            ((json['footer']! as List<Object?>)[0]! as Map<String, Object?>)
                .remove('size'),
      );
    });

    test('S06-10 AC14: a known drawn thing without its required numbers', () {
      for (final (first, name) in const [
        ('text', 'x'),
        ('text', 'size'),
        ('blank', 'width'),
        ('blank', 'y'),
        ('box', 'height'),
        ('box', 'line'),
        ('rule', 'thickness'),
        ('rule', 'y'),
        ('side', 'thickness'),
        ('vrule', 'y'),
        ('band', 'gray'),
        ('band', 'y'),
      ]) {
        unreadable((json) => item(json, first).remove(name));
      }
      unreadable((json) => item(json, 'blank')['room'] = 'one line');
      unreadable((json) => item(json, 'blank')['blank'] = 7);
      unreadable((json) => item(json, 'vrule')['y'] = [0.24]);
      unreadable((json) => item(json, 'logo')['logo'] = [1, 2, 3]);
      unreadable((json) => item(json, 'text')['text'] = 5);
    });

    test(
      'S06-10 AC14: a form file whose layout is unreadable is unreadable',
      () {
        final file = jsonDecode(
          File('assets/forms/pwd_888.json').readAsStringSync(),
        ) as Map<String, Object?>;
        final blocks =
            (file['layout']! as Map<String, Object?>)['blocks']!
                as List<Object?>;
        (blocks.first! as Map<String, Object?>).remove('height');
        expect(
          () => parseFormDefinition(jsonEncode(file)),
          throwsFormatException,
        );
      },
    );
  });
}
