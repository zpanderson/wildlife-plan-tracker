/// A bundled font, embedded as a tagged subset with its glyphs' exact
/// widths (S06-11 AC2, AC3; D53 as amended, O70; design 6.7, "The renderer
/// and `pdf`").
///
/// **Widths.** `pdf` 3.13.1 writes each glyph's width in the font's `/W`
/// array cut to whole thousandths of an em (`(advanceWidth * 1000).toInt()`),
/// so a viewer draws a line of 11 pt type up to 0.011 pt short per letter:
/// half a point over a long label. This font writes the widths
/// `FontMetrics` reads from the file (`hmtx` over units per em), to five
/// decimals, so the width the PDF draws is the width the layout measured.
/// A test that a plain `PdfTtfFont` still cuts them says when this goes.
///
/// **Name.** `pdf` embeds only the characters drawn, but names the font by
/// its bare PostScript name, which a PDF reserves for a whole font. This
/// font's [fontName], which both `/BaseFont` entries and the descriptor's
/// `/FontName` read, carries a subset tag: six capitals and a plus sign
/// (`ABCDEF+LiberationSans`), worked out from the PostScript name and the
/// characters drawn, so the five faces differ, two reports with different
/// characters differ, and the same report gives the same names.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pdf/pdf.dart';

import 'pdf_internals.dart';

/// A TrueType font, embedded as a tagged subset of the characters drawn in
/// it, whose `/W` widths are exact.
final class ExactWidthTtfFont extends PdfTtfFont {
  ExactWidthTtfFont(PdfDocument document, Uint8List bytes)
    : super(document, ByteData.sublistView(bytes));

  String? _tag;

  /// The tag and the PostScript name: `ABCDEF+LiberationSans`. The tag is
  /// worked out once, when the font is prepared for writing, after every
  /// character has been drawn; read before that, it is the tag of the
  /// characters drawn so far. A font `pdf` writes whole (its simple
  /// TrueType path, never taken for the bundled fonts) keeps its bare name.
  @override
  String get fontName => isCidFont
      ? '${_tag ?? subsetTag(font.fontName, unicodeCMap.cmap)}+${font.fontName}'
      : font.fontName;

  @override
  void prepare() {
    _tag = subsetTag(font.fontName, unicodeCMap.cmap);
    super.prepare();
    // The same entries `pdf` wrote, in its order: one per character drawn
    // (by its index in the font's ToUnicode map), or codes 32 to 255.
    widthsObject.params.values
      ..clear()
      ..addAll([
        if (isCidFont)
          for (final rune in unicodeCMap.cmap) pdfNumber(_width(rune))
        else
          for (var code = 32; code <= 255; code++) pdfNumber(_width(code)),
      ]);
  }

  /// [rune]'s advance in thousandths of an em, exactly.
  double _width(int rune) => glyphMetrics(rune).advanceWidth * 1000;
}

/// A subset tag: six capital letters from a SHA-256 of [postScriptName]
/// and the set of characters [runes] drawn in it (their order and repeats
/// don't count).
String subsetTag(String postScriptName, Iterable<int> runes) {
  final drawn = runes.toSet().toList()..sort();
  final digest = sha256.convert(
    utf8.encode('$postScriptName\n${drawn.join(',')}'),
  );
  return String.fromCharCodes([
    for (final byte in digest.bytes.take(6)) 0x41 + byte % 26,
  ]);
}
