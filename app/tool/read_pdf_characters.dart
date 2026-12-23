// Writes each character of a PDF as PDFium reads it, with its rectangle:
// what the app's plan reader sees (`PdfPage.loadText`), for
// `tool/forms/measure_pwd885.py`, which places the PWD-885's wording from
// it (S14-1; plan-reading design 6.3, D99). Run it from app/, with the
// folder tool/forms/fetch_forms.py filled, outside the repository:
//
//   dart run tool/read_pdf_characters.dart /tmp/tpwd-forms/pwd-885.pdf
//
// It writes `pwd-885.characters.json` beside the PDF: for each page its
// `width` and `height` in points and its `characters`, in PDFium's order,
// each `[text, left, top, right, bottom]` from the page's top left, to a
// hundredth of a point.
import 'dart:convert';
import 'dart:io';

import 'package:pdfrx_engine/pdfrx_engine.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1 || !args.single.endsWith('.pdf')) {
    stderr.writeln('Usage: dart run tool/read_pdf_characters.dart <file.pdf>');
    exit(64);
  }
  // PDFium's own files stay in the system's temporary folder.
  final cache = Directory.systemTemp.createTempSync('pdf-characters');
  final pages = <Map<String, Object?>>[];
  try {
    await pdfrxInitialize(tmpPath: cache.path);
    final document = await PdfDocument.openFile(args.single);
    for (final page in document.pages) {
      final text = await page.loadText();
      if (text == null) {
        throw StateError('Page ${page.pageNumber} has no text');
      }
      pages.add({
        'width': _hundredths(page.width),
        'height': _hundredths(page.height),
        'characters': [
          for (final (i, rect) in text.charRects.indexed)
            [
              text.fullText[i],
              _hundredths(rect.left),
              _hundredths(page.height - rect.top),
              _hundredths(rect.right),
              _hundredths(page.height - rect.bottom),
            ],
        ],
      });
    }
    await document.dispose();
  } finally {
    cache.deleteSync(recursive: true);
  }
  final out = File(
    '${args.single.substring(0, args.single.length - '.pdf'.length)}'
    '.characters.json',
  )..writeAsStringSync(jsonEncode({'pages': pages}));
  stdout.writeln('Wrote ${out.path} (${pages.length} pages)');
  exit(0);
}

double _hundredths(double value) => (value * 100).roundToDouble() / 100;
