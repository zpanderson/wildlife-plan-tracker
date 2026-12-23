/// The report's renderer with `pdf` (S06-11; design 6.5, 6.8; D52).
///
/// It draws the form's pages ([PdfFormPages]) and the evidence sections
/// after them ([PdfReportSections], S06-12), sets the file's own
/// properties (design 6.8) and writes the document straight to its file
/// with `pdf` 3.13.1's output-stream serialization ([FilePdfStream]), so the
/// whole file is never held in memory. It runs on whatever isolate calls
/// it; `RenderRun` calls it in a spawned one.
library;

import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../report_renderer.dart';
import 'file_pdf_stream.dart';
import 'pdf_internals.dart';
import 'pdf_form_pages.dart';
import 'pdf_report_sections.dart';

/// The renderer the app builds with.
final class PdfReportRenderer implements ReportRenderer {
  const PdfReportRenderer();

  @override
  Future<RenderedReport> render(RenderJob job, String path) async {
    final drawn = drawReport(job);
    final file = File(path).openSync(mode: FileMode.writeOnly);
    try {
      final out = FilePdfStream(file);
      await drawn.document.write(out);
      out.flush();
    } finally {
      file.closeSync();
    }
    return RenderedReport(
      pageCount: drawn.document.pdfPageList.pages.length,
      bytes: File(path).lengthSync(),
      attached: drawn.sections?.attachedPlaces ?? const [],
    );
  }
}

/// [job] drawn into a new document, not yet written: the document, the
/// form pages' drawer (whose `fonts` the tests read) and the sections'
/// drawer (null without sections). Every page is painted here, so writing
/// the document is all that is left. The app's file is compressed; a test
/// may read the drawing uncompressed ([compress]).
({PdfDocument document, PdfFormPages form, PdfReportSections? sections})
drawReport(RenderJob job, {bool compress = true}) {
  final widgets = pw.Document(compress: compress);
  final document = widgets.document;
  final properties = job.properties;
  // The four properties are written here, as UTF-16 text strings (design
  // 6.8; D53 as amended): `pdf`'s own strings write Latin-1 when they can,
  // and add its name to a producer it is given. The producer is the
  // creator's text exactly ("Texts and labels"); `pdf` keeps the date.
  PdfInfo(document).params
    ..['/Title'] = pdfTextString(properties.title)
    ..['/Creator'] = pdfTextString(properties.creator)
    ..['/Producer'] = pdfTextString(properties.producer)
    ..['/Subject'] = pdfTextString(properties.subject);
  final form = PdfFormPages(document, job.fonts, job.logo)..draw(job.form);
  final layout = job.sections;
  final sections = layout == null
      ? null
      : (PdfReportSections(
            widgets,
            form,
            layout,
            job.images,
            mapTiles: job.mapTiles,
          )
          ..generate()
          ..paint());
  return (document: document, form: form, sections: sections);
}
