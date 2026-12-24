// The PWD-885's drawn pages (plan_page_layout.dart) as a PDF with text
// (S14-5). The same pages give the same bytes.
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/report/pdf/exact_width_font.dart';

import 'plan_page_layout.dart';

/// The order a page's words are written in, which is the order PDFium gives
/// them back in.
enum PlanTextOrder {
  /// A cell at a time, with all its lines, as in LibreOffice's PDFs of the
  /// filled form: a label comes before its answer, whose first lines are
  /// over it, and the next cell's label comes straight after the last.
  byCell,

  /// A line at a time from the top, across all the row's cells: a wrapped
  /// answer's lines are apart, with other cells' words between them, and
  /// its first comes before its label.
  byLine,
}

/// How a scanner stores a page's picture in a PDF (D14-3).
enum ScannedAs {
  /// One picture of the whole page.
  whole,

  /// One picture inside the page's margins.
  inMargins,

  /// Strips from the top to the bottom.
  strips,

  /// Only the parts with words on them.
  patches,
}

/// [pages] as a PDF. With [scannedAs], its words are over pictures, as a
/// scanner's own text is.
Future<Uint8List> planPagesPdf(
  PlanPages pages, {
  PlanTextOrder order = PlanTextOrder.byCell,
  ScannedAs? scannedAs,
}) {
  final document = _FixedIdDocument();
  final fonts = <FormFontFile, PdfFont>{};
  final height = pages.form.height;
  for (final marks in pages.pages) {
    final page = PdfPage(
      document,
      pageFormat: PdfPageFormat(pages.form.width, height),
    );
    final canvas = page.getGraphics()
      ..setFillColor(PdfColors.black)
      ..setStrokeColor(PdfColors.black)
      ..setLineWidth(planLineWidth);
    for (final at in _pictures(scannedAs, marks, pages.form.width, height)) {
      final picture = PdfImage(
        document,
        image: Uint8List.fromList(List.filled(4 * 4 * 4, 255)),
        width: 4,
        height: 4,
      );
      canvas.drawImage(picture, at.left, at.bottom, at.width, at.height);
    }
    for (final mark in order == PlanTextOrder.byCell ? marks : _byLine(marks)) {
      switch (mark) {
        case PlanText(:final text, :final x, :final baseline):
          final font = fonts[mark.font] ??= ExactWidthTtfFont(
            document,
            pages.fonts.bytes[mark.font]!,
          );
          canvas.drawString(font, mark.size, text, x, height - baseline);
        case PlanBox(:final place):
          canvas
            ..drawRect(
              place.left + planLineWidth / 2,
              height - place.bottom + planLineWidth / 2,
              place.width - planLineWidth,
              place.height - planLineWidth,
            )
            ..strokePath();
        case PlanRule(:final left, :final right, :final y):
          canvas
            ..drawLine(left, height - y, right, height - y)
            ..strokePath();
      }
    }
  }
  return document.save();
}

/// Where a scanner's pictures are on a page with [marks].
List<PdfRect> _pictures(
  ScannedAs? as,
  List<PlanMark> marks,
  double width,
  double height,
) => switch (as) {
  null => const [],
  ScannedAs.whole => [PdfRect(0, 0, width, height)],
  ScannedAs.inMargins => [
    PdfRect(width / 20, height / 20, width * 0.9, height * 0.87),
  ],
  ScannedAs.strips => [
    for (var i = 0; i < 8; i++) PdfRect(0, height * i / 8, width, height / 8),
  ],
  ScannedAs.patches => [
    for (final mark in marks.whereType<PlanText>())
      PdfRect(
        mark.x - 5,
        height - mark.baseline - 4,
        mark.text.length * mark.size,
        mark.size + 6,
      ),
  ],
};

/// The boxes' borders and the blanks' rules, in points.
const planLineWidth = 0.5;

/// [marks] with their words from the top, and across each line.
List<PlanMark> _byLine(List<PlanMark> marks) {
  final texts = marks.whereType<PlanText>().indexed.toList()
    ..sort((a, b) {
      final byBaseline = a.$2.baseline.compareTo(b.$2.baseline);
      return byBaseline != 0 ? byBaseline : a.$1.compareTo(b.$1);
    });
  final lines = <List<PlanText>>[];
  for (final (_, text) in texts) {
    if (lines.isEmpty || text.baseline - lines.last.first.baseline > 3) {
      lines.add([]);
    }
    lines.last.add(text);
  }
  return [
    for (final line in lines) ...line..sort((a, b) => a.x.compareTo(b.x)),
    ...marks.where((mark) => mark is! PlanText),
  ];
}

/// `pdf` makes a document's ID from the clock and chance.
final class _FixedIdDocument extends PdfDocument {
  @override
  Uint8List get documentID => Uint8List(32);
}
