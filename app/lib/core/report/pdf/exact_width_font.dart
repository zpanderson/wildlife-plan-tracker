/// A bundled font, embedded with its glyphs' exact widths (S06-11 AC3;
/// D53: what is measured is what is drawn).
///
/// `pdf` 3.13.1 writes each glyph's width in the font's `/W` array cut to
/// whole thousandths of an em (`(advanceWidth * 1000).toInt()`), so a
/// viewer draws a line of 11 pt type up to 0.011 pt short per letter: half
/// a point over a long label. This font writes the widths `FontMetrics`
/// reads from the file (`hmtx` over units per em), to five decimals, so
/// the width the PDF draws is the width the layout measured.
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
// `PdfNum`, the PDF's number, isn't exported by `package:pdf/pdf.dart`; the
// widths it writes are this file's only use of it.
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/num.dart';

/// A TrueType font, embedded as a subset of the characters drawn in it,
/// whose `/W` widths are exact.
final class ExactWidthTtfFont extends PdfTtfFont {
  ExactWidthTtfFont(PdfDocument document, Uint8List bytes)
    : super(document, ByteData.sublistView(bytes));

  @override
  void prepare() {
    super.prepare();
    // The same entries `pdf` wrote, in its order: one per character drawn
    // (by its index in the font's ToUnicode map), or codes 32 to 255.
    widthsObject.params.values
      ..clear()
      ..addAll([
        if (isCidFont)
          for (final rune in unicodeCMap.cmap) _width(rune)
        else
          for (var code = 32; code <= 255; code++) _width(code),
      ]);
  }

  /// [rune]'s advance in thousandths of an em, exactly.
  PdfNum _width(int rune) => PdfNum(glyphMetrics(rune).advanceWidth * 1000);
}
