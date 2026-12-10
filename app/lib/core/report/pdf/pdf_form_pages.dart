/// The form's pages, drawn (S06-11 AC2; design 6.7, "The layout rule";
/// D49, D53).
///
/// Each page of `layoutForm`'s result becomes a fixed Letter page, and
/// each placed item is drawn where the layout put it, with `pdf`'s plain
/// canvas calls (`PdfGraphics`): text, filled rectangles and the logo.
/// None of `pdf`'s rows, columns, tables or page lists is used here: this
/// file imports `package:pdf/pdf.dart` only, never its widgets (a scan in
/// the tests holds it).
library;

import 'dart:typed_data';

import 'package:pdf/pdf.dart';

import '../../domain/report/font_metrics.dart';
import '../../domain/report/form_layout.dart';
import 'exact_width_font.dart';

/// A Letter page in points: 612 by 792, as the form's file says.
const formPageFormat = PdfPageFormat.letter;

/// Draws the form's pages into [document], one page for each of
/// [pages]' pages, after any pages it already has.
final class PdfFormPages {
  PdfFormPages(this.document, this._fontBytes, this._logoBytes);

  final PdfDocument document;
  final Map<FormFontFile, Uint8List> _fontBytes;
  final Uint8List? _logoBytes;

  /// The fonts embedded so far: one for each bundled file drawn with.
  final fonts = <FormFontFile, ExactWidthTtfFont>{};

  PdfImage? _logo;

  /// The font for [file], embedded on first use.
  ExactWidthTtfFont font(FormFontFile file) => fonts.putIfAbsent(file, () {
    final bytes = _fontBytes[file];
    if (bytes == null) throw StateError('No bytes for ${file.fileName}');
    return ExactWidthTtfFont(document, bytes);
  });

  /// Draws [pages].
  void draw(FormPages pages) {
    for (final page in pages.pages) {
      _drawPage(page);
    }
  }

  void _drawPage(FormPage formPage) {
    final page = PdfPage(document, pageFormat: formPageFormat);
    final canvas = _Canvas(page.getGraphics(), formPageFormat.height);
    for (final item in formPage.items) {
      switch (item) {
        case PlacedText(:final text) when text.isEmpty:
          break;
        case PlacedText():
          canvas.text(font(item.file), item.type.size, item);
        case PlacedBlank():
          // A blank prints nothing; its answer's lines are PlacedTexts.
          break;
        case PlacedBox():
          // Four edges of `line`, inside the box's outer edges (TPWD's
          // boxes are four filled edges, S06-17).
          final l = item.line;
          canvas
            ..fill(0, item.x, item.y, item.width, l)
            ..fill(0, item.x, item.y + item.height - l, item.width, l)
            ..fill(0, item.x, item.y, l, item.height)
            ..fill(0, item.x + item.width - l, item.y, l, item.height);
        case PlacedRule():
          canvas.fill(
            item.gray,
            item.x0,
            item.y,
            item.x1 - item.x0,
            item.thickness,
          );
        case PlacedUpright():
          canvas.fill(
            item.gray,
            item.x,
            item.top,
            item.thickness,
            item.bottom - item.top,
          );
        case PlacedBand():
          canvas.fill(
            item.gray,
            item.x0,
            item.top,
            item.x1 - item.x0,
            item.bottom - item.top,
          );
        case PlacedLogo():
          final logo = _logoImage();
          if (logo != null) canvas.image(logo, item);
      }
    }
  }

  PdfImage? _logoImage() {
    final bytes = _logoBytes;
    if (bytes == null) return null;
    return _logo ??= PdfImage.file(document, bytes: bytes);
  }
}

/// `PdfGraphics` in the layout's terms: points from the page's top left.
final class _Canvas {
  _Canvas(this._g, this._height);

  final PdfGraphics _g;
  final double _height;
  double? _gray;

  void _fillGray(double gray) {
    if (_gray == gray) return;
    _gray = gray;
    _g.setFillColor(PdfColor(gray, gray, gray));
  }

  /// A filled rectangle, its top left at ([x], [top]).
  void fill(double gray, double x, double top, double width, double height) {
    if (width <= 0 || height <= 0) return;
    _fillGray(gray);
    _g
      ..drawRect(x, _height - top - height, width, height)
      ..fillPath();
  }

  /// A line of text on its baseline.
  void text(PdfFont font, double size, PlacedText item) {
    _fillGray(0);
    _g.drawString(font, size, item.text, item.x, _height - item.y);
  }

  /// The logo in its box.
  void image(PdfImage image, PlacedLogo item) => _g.drawImage(
    image,
    item.x,
    _height - item.y - item.height,
    item.width,
    item.height,
  );
}
