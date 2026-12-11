// A PDF's words as PDFium reads them, each with where its first letter
// starts and its baseline, for S06-11 AC7's read-back as a test (S06-15
// AC5; design 6.7, "how a test proves it", step 2). QA's script,
// `tool/forms/read_back.py`, reads the same with `pdftotext -bbox`.
//
// It calls PDFium through `pdfium_dart`'s bindings, since `pdfrx_engine`
// gives a letter's drawn box but not where it starts (its origin) or its
// baseline. PDFium is the library `pdfium_dart`'s build hook fetches for
// the host. It isn't safe to call from two isolates at once: use it in a
// test file that doesn't also open PDFs with `pdfrx`.
import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:pdfium_dart/pdfium_dart.dart';

/// A page as PDFium reads it: its size in points and its words.
final class PdfiumPage {
  const PdfiumPage(this.width, this.height, this.words);

  final double width;
  final double height;
  final List<PdfiumWord> words;
}

/// A word: its letters, where its first letter starts across the page
/// ([x], from the left) and its baseline ([y], from the top), in points.
final class PdfiumWord {
  const PdfiumWord(this.text, this.x, this.y);

  final String text;
  final double x;
  final double y;

  @override
  String toString() =>
      '"$text" at ${x.toStringAsFixed(2)}, ${y.toStringAsFixed(2)}';
}

PDFium? _pdfium;

/// The pages of the PDF at [path], each with its words. A word is a run of
/// letters on one baseline with no space between them: white space, a
/// space PDFium adds between pieces of text, or a new baseline ends it.
List<PdfiumPage> pdfiumWords(String path) {
  final pdfium = _pdfium ??= getPdfium()..FPDF_InitLibrary();
  return using((arena) {
    final document = pdfium.FPDF_LoadDocument(
      path.toNativeUtf8(allocator: arena).cast(),
      nullptr,
    );
    if (document == nullptr) {
      throw StateError(
        'PDFium could not open $path (error ${pdfium.FPDF_GetLastError()})',
      );
    }
    final x = arena<Double>();
    final y = arena<Double>();
    try {
      return [
        for (var i = 0; i < pdfium.FPDF_GetPageCount(document); i++)
          _page(pdfium, document, i, x, y),
      ];
    } finally {
      pdfium.FPDF_CloseDocument(document);
    }
  });
}

PdfiumPage _page(
  PDFium pdfium,
  FPDF_DOCUMENT document,
  int index,
  Pointer<Double> x,
  Pointer<Double> y,
) {
  final page = pdfium.FPDF_LoadPage(document, index);
  final text = pdfium.FPDFText_LoadPage(page);
  try {
    final height = pdfium.FPDF_GetPageHeightF(page);
    final words = <PdfiumWord>[];
    StringBuffer? letters;
    late double startX, startY, lastY;
    void end() {
      if (letters != null) {
        words.add(PdfiumWord(letters.toString(), startX, startY));
      }
      letters = null;
    }

    for (var i = 0; i < pdfium.FPDFText_CountChars(text); i++) {
      final code = pdfium.FPDFText_GetUnicode(text, i);
      final letter = String.fromCharCode(code);
      if (pdfium.FPDFText_IsGenerated(text, i) == 1 ||
          _space.hasMatch(letter) ||
          pdfium.FPDFText_GetCharOrigin(text, i, x, y) == 0) {
        end();
        continue;
      }
      final baseline = height - y.value;
      if (letters != null && (baseline - lastY).abs() > 0.01) end();
      if (letters == null) {
        letters = StringBuffer();
        startX = x.value;
        startY = baseline;
      }
      letters!.write(letter);
      lastY = baseline;
    }
    end();
    return PdfiumPage(pdfium.FPDF_GetPageWidthF(page), height, words);
  } finally {
    pdfium.FPDFText_ClosePage(text);
    pdfium.FPDF_ClosePage(page);
  }
}

final _space = RegExp(r'^\s$');
