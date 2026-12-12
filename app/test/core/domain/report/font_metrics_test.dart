// S06-10 AC1: the five bundled font files (Liberation 2.1.5), read by
// FontMetrics from their own tables, and the mapping from the layout's
// type names to the files (design 6.5, 6.7; D49, O65, Q230).
//
// The widths pinned here were read independently of FontMetrics, from the
// same files, by a short Python reader of `cmap` and `hmtx` (recorded in
// S06-10's handoff).
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_page_spec.dart';

import '../../../support/forms/form_fonts.dart';

FontMetrics metrics(FormFontFile file) => bundledFormFonts()[file];

void main() {
  group('S06-10 AC1: the five bundled files', () {
    test('S06-10 AC1: each file is the asset its size and SHA-256 say, '
        '2,044,108 bytes in all', () {
      expect(FormFontFile.values.map((f) => f.fileName), [
        'LiberationSans-Regular.ttf',
        'LiberationSans-Bold.ttf',
        'LiberationSans-Italic.ttf',
        'LiberationSans-BoldItalic.ttf',
        'LiberationSerif-Regular.ttf',
      ]);
      var total = 0;
      for (final file in FormFontFile.values) {
        final bytes = File(file.asset).readAsBytesSync();
        expect(bytes.length, file.bytes, reason: file.fileName);
        expect(sha256.convert(bytes).toString(), file.sha256);
        total += bytes.length;
      }
      expect(total, 2044108);
      expect(
        {for (final f in FormFontFile.values) f.fileName: f.bytes},
        {
          'LiberationSans-Regular.ttf': 410820,
          'LiberationSans-Bold.ttf': 414568,
          'LiberationSans-Italic.ttf': 415920,
          'LiberationSans-BoldItalic.ttf': 409108,
          'LiberationSerif-Regular.ttf': 393692,
        },
      );
      // Nothing else is in the folder.
      expect(
        Directory('assets/fonts')
            .listSync()
            .map((e) => e.uri.pathSegments.last)
            .toSet(),
        FormFontFile.values.map((f) => f.fileName).toSet(),
      );
    });

    test('S06-10 AC1: each file\'s own name table says version 2.1.5 and the '
        'SIL Open Font License 1.1', () {
      for (final file in FormFontFile.values) {
        final names = metrics(file).names;
        expect(names[5], 'Version 2.1.5', reason: file.fileName);
        expect(
          names[13],
          startsWith('Licensed under the SIL Open Font License, Version 1.1'),
        );
        expect(names[0], contains('Copyright (c) 2012 Red Hat, Inc.'));
      }
    });
  });

  group('S06-10 AC1: FontMetrics reads the file\'s own tables', () {
    test('S06-10 AC1: a line\'s pitch from hhea and head: 12.65 pt at 11 pt '
        'in each Sans face, 13.80 at 12 pt and 11.50 at 10 pt in Serif', () {
      for (final file in [
        FormFontFile.sansRegular,
        FormFontFile.sansBold,
        FormFontFile.sansItalic,
        FormFontFile.sansBoldItalic,
      ]) {
        final m = metrics(file);
        expect(m.unitsPerEm, 2048);
        expect((m.ascender, m.descender, m.lineGap), (1854, -434, 67));
        expect(m.pitch(11), closeTo(12.65, 0.005), reason: file.fileName);
      }
      final serif = metrics(FormFontFile.serifRegular);
      expect(
        (serif.ascender, serif.descender, serif.lineGap),
        (1825, -443, 87),
      );
      expect(serif.pitch(12), closeTo(13.80, 0.005));
      expect(serif.pitch(10), closeTo(11.50, 0.005));
      // 1.149902 em in every file.
      for (final file in FormFontFile.values) {
        expect(metrics(file).pitch(1), closeTo(2355 / 2048, 1e-12));
      }
    });

    test('S06-10 AC1: known widths of sample strings in each of the five', () {
      const pinned = {
        FormFontFile.sansRegular: {
          'Owner’s Name:': 75.796875,
          'Additional Information:': 109.452148,
          'PWD 888-W7000 (07/08)': 123.497559,
          'été — €5': 44.639160,
        },
        FormFontFile.sansBold: {
          'Owner’s Name:': 80.083008,
          'Additional Information:': 120.983887,
          'Part I.  Owner Information': 134.459961,
        },
        FormFontFile.sansItalic: {
          'Additional Information:': 109.452148,
          'R-0001 (Example County)': 127.166016,
        },
        FormFontFile.sansBoldItalic: {
          'Wildlife Management Annual Report for the Year(s)': 265.858398,
          'été — €5': 45.246094,
        },
        FormFontFile.serifRegular: {
          'R-0001 (Example County)': 117.315430,
          '2026': 22.0,
          'Owner’s Name:': 69.947754,
        },
      };
      for (final MapEntry(key: file, value: samples) in pinned.entries) {
        for (final MapEntry(key: text, value: width) in samples.entries) {
          expect(
            metrics(file).width(text, 11),
            closeTo(width, 1e-6),
            reason: '${file.fileName} "$text"',
          );
        }
      }
      // At 10 and 12 pt the width scales with the size.
      final serif = metrics(FormFontFile.serifRegular);
      expect(serif.width('2026', 10), closeTo(20.0, 1e-9));
      expect(
        serif.width('R-0001 (Example County)', 12),
        closeTo(127.980469, 1e-6),
      );
      expect(
        metrics(FormFontFile.sansRegular).advance(0x58, 8),
        closeTo(5.335938, 1e-6),
      );
    });

    test('S06-10 AC1: which characters each file has, from its cmap', () {
      for (final file in FormFontFile.values) {
        final m = metrics(file);
        for (final c in 'Aaé€—’  '.runes) {
          expect(
            m.has(c),
            isTrue,
            reason: '${file.fileName} U+${c.toRadixString(16)}',
          );
        }
        // No emoji, no Chinese, no replacement character.
        for (final c in const [0x1F600, 0x4E2D, 0xFFFD]) {
          expect(m.has(c), isFalse, reason: file.fileName);
        }
      }
      expect(metrics(FormFontFile.sansRegular).codePoints, hasLength(2327));
      expect(metrics(FormFontFile.serifRegular).codePoints, hasLength(2321));
    });

    test('S06-10 AC1: bytes that aren\'t a font are refused', () {
      expect(
        () => FontMetrics.parse(Uint8List.fromList([0, 1, 0, 0])),
        throwsFormatException,
      );
      final cut = File(FormFontFile.sansRegular.asset).readAsBytesSync();
      expect(
        () => FontMetrics.parse(Uint8List.sublistView(cut, 0, 400)),
        throwsFormatException,
      );
    });
  });

  group('S06-10 AC1: the layout\'s type names map to the files', () {
    FormFontFile file(FormFontFamily family, FormFontFace face) =>
        fontFileFor(FormType(family, face, 11));

    test('S06-10 AC1: Arial prints in Liberation Sans, the file picked by '
        'face', () {
      expect(
        file(FormFontFamily.arial, FormFontFace.regular),
        FormFontFile.sansRegular,
      );
      expect(
        file(FormFontFamily.arial, FormFontFace.bold),
        FormFontFile.sansBold,
      );
      expect(
        file(FormFontFamily.arial, FormFontFace.italic),
        FormFontFile.sansItalic,
      );
      expect(
        file(FormFontFamily.arial, FormFontFace.boldItalic),
        FormFontFile.sansBoldItalic,
      );
    });

    test('S06-10 AC1: Times New Roman prints in Liberation Serif; a face the '
        'app doesn\'t bundle (the year\'s bold, Q230) prints in its family\'s '
        'regular file', () {
      for (final face in FormFontFace.values) {
        expect(
          file(FormFontFamily.timesNewRoman, face),
          FormFontFile.serifRegular,
          reason: face.name,
        );
      }
      expect(
        FormFontFamily.fromName('Times New Roman'),
        FormFontFamily.timesNewRoman,
      );
      expect(FormFontFamily.fromName('Arial'), FormFontFamily.arial);
      // The bundled form's year is Times New Roman bold.
      final year = bundledForm().layout!.blocks.first.draw.firstWhere(
        (d) => d is FormBlankSpec,
      ) as FormBlankSpec;
      expect(year.key, 'pwd888.part1.year');
      expect(
        year.type,
        const FormType(FormFontFamily.timesNewRoman, FormFontFace.bold, 10),
      );
      expect(fontFileFor(year.type), FormFontFile.serifRegular);
    });

    test('S06-10 AC1: FormFonts holds one metrics for each file', () {
      final fonts = bundledFormFonts();
      expect(
        fonts.forType(
          const FormType(FormFontFamily.arial, FormFontFace.bold, 11),
        ),
        same(fonts[FormFontFile.sansBold]),
      );
      expect(
        () => FormFonts({
          FormFontFile.sansRegular: fonts[FormFontFile.sansRegular],
        }),
        throwsArgumentError,
      );
    });
  });
}
