// S06-10 AC9: the printable-text function replaces each character the
// fonts lack with "?", returns what it replaced and where, and leaves the
// rest unchanged, taking its coverage from FontMetrics (design 6.7,
// "Characters"; P7).
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/printable_text.dart';

import '../../../support/forms/form_fonts.dart';

FontMetrics get sans => bundledFormFonts()[FormFontFile.sansRegular];

void main() {
  group('S06-10 AC9: printable text', () {
    test('S06-10 AC9: text the font has is returned unchanged, with nothing '
        'replaced', () {
      const text = 'Café “north” pasture — 42.5 acres, €120\n2nd line';
      final out = printableText(text, sans);
      expect(out.text, same(text));
      expect(out.replaced, isEmpty);
    });

    test('S06-10 AC9: each character the font lacks becomes "?", and what '
        'was replaced is returned with where it was', () {
      // An emoji (two UTF-16 units), Chinese, a replacement character.
      const text = 'Deer 🦌 seen 中 at the tank\uFFFD.';
      final out = printableText(text, sans);
      expect(out.text, 'Deer ? seen ? at the tank?.');
      expect(out.replaced, [
        const UnprintableCharacter(5, '🦌'),
        const UnprintableCharacter(13, '中'),
        const UnprintableCharacter(26, '\uFFFD'),
      ]);
      for (final r in out.replaced) {
        expect(text.substring(r.index).startsWith(r.character), isTrue);
        expect(sans.has(r.character.runes.single), isFalse);
      }
      expect(out.replaced.first.toString(), 'U+1F98C at 5');
    });

    test('S06-10 AC9: its coverage is the font file\'s: what one bundled file '
        'has, it keeps', () {
      final fonts = bundledFormFonts();
      for (final file in FormFontFile.values) {
        final m = fonts[file];
        final some = m.codePoints.where((c) => c > 0x20).take(400);
        final text = String.fromCharCodes(some);
        expect(printableText(text, m).replaced, isEmpty, reason: file.fileName);
      }
      // A character none of them has.
      for (final file in FormFontFile.values) {
        expect(
          printableText('\u{1F600}', fonts[file]).text,
          unprintableReplacement,
        );
      }
    });

    test('S06-10 AC9: a typed line break is kept, not replaced', () {
      final out = printableText('one\ntwo\r\nthree', sans);
      expect(out.text, 'one\ntwo\r\nthree');
      expect(out.replaced, isEmpty);
    });

    test('S06-10 AC9: layoutForm prints the replaced text and says, by field, '
        'what it replaced', () {
      const key = 'pwd888.part1.tract_name';
      final laid = layoutForm(bundledForm(), {
        key: 'Rancho 🦌',
      }, bundledFormFonts());
      final lines = [
        for (final page in laid.pages)
          for (final item in page.items)
            if (item is PlacedText && item.field == key) item.text,
      ];
      expect(lines, ['Rancho ?']);
      expect(laid.unprintable, {
        key: [const UnprintableCharacter(7, '🦌')],
      });
    });
  });
  group(
    'S06-21 AC5: printable text, built only when something is replaced',
    () {
      test('S06-21 AC5: characters the font lacks at the start, at the end, '
          'side by side and a lone surrogate are each replaced once, with '
          'where they were', () {
        const text = '🦌a🦌🦌b\uD800c中';
        final out = printableText(text, sans);
        expect(out.text, '?a??b?c?');
        expect(out.replaced, [
          const UnprintableCharacter(0, '🦌'),
          const UnprintableCharacter(3, '🦌'),
          const UnprintableCharacter(5, '🦌'),
          const UnprintableCharacter(8, '\uD800'),
          const UnprintableCharacter(10, '中'),
        ]);
        expect(printableText('', sans).text, '');
        expect(printableText('🦌', sans).text, '?');
      });
    },
  );
}
