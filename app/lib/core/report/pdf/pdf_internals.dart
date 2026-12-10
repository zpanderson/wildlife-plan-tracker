/// What the renderer needs from inside `pdf` that `package:pdf/pdf.dart`
/// doesn't export (S06-11 AC1; D52 as amended, O70; design 6.7, "The
/// renderer and `pdf`").
///
/// This is the only file in `lib/` that imports `package:pdf/src/` (the
/// layers test holds it), and it gives the rest two things: a number for a
/// font's `/W` widths ([pdfNumber]) and a text string for the file's
/// properties ([pdfTextString]). If `pdf` moves or changes either, the app
/// stops compiling here, on the commit that changes `pdf`'s version, which
/// is a commit of its own (D52 as amended).
library;

import 'dart:typed_data';

// ignore: implementation_imports
import 'package:pdf/src/pdf/format/num.dart';
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/string.dart';

/// [value] as a PDF number, written to five decimals: a glyph's exact width
/// in thousandths of an em (D53 as amended).
PdfNum pdfNumber(double value) => PdfNum(value);

/// [text] as a PDF text string in UTF-16 (big-endian, after its byte order
/// mark), with [text]'s code units as they are: a surrogate pair stays a
/// pair, and a half without its partner becomes U+FFFD (design 6.8). It is
/// written in hex, so no byte needs escaping.
///
/// `pdf`'s own `PdfString.fromString` writes Latin-1 when it can, which a
/// viewer reads as PDFDocEncoding (a no-break space shows as "€"), and
/// otherwise turns each half of a pair into U+FFFD.
PdfString pdfTextString(String text) =>
    PdfString(utf16TextBytes(text), format: PdfStringFormat.binary);

/// [text] as UTF-16BE after the byte order mark `FE FF`: each code unit as
/// it is, a lone surrogate replaced by U+FFFD.
Uint8List utf16TextBytes(String text) {
  final units = text.codeUnits;
  final out = BytesBuilder(copy: false)..add(const [0xfe, 0xff]);
  void add(int unit) => out
    ..addByte(unit >> 8)
    ..addByte(unit & 0xff);
  for (var i = 0; i < units.length; i++) {
    final unit = units[i];
    if (_isLead(unit) && i + 1 < units.length && _isTrail(units[i + 1])) {
      add(unit);
      add(units[++i]);
    } else if (_isLead(unit) || _isTrail(unit)) {
      add(0xfffd);
    } else {
      add(unit);
    }
  }
  return out.takeBytes();
}

bool _isLead(int unit) => unit >= 0xd800 && unit <= 0xdbff;

bool _isTrail(int unit) => unit >= 0xdc00 && unit <= 0xdfff;
