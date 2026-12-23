/// The evidence sections, drawn (S06-12; design 6.7; D52, D53 as amended,
/// O70).
///
/// Each section of `layoutReport`'s result is one `MultiPage` of `pdf`'s
/// widgets, starting a page, every block drawn as it is:
///
/// - **A paragraph** ([ReportParagraph]) is a `Text` with `overflow: span`,
///   a direct child of the page list (inside its padding only), so text a
///   person can make long crosses a page (D53). Rows, headings and photos
///   hold only what the layout put in their cells, 200 characters or fewer.
/// - **The fonts** are the document's own: each `pw.Font` here returns, from
///   `buildFont`, the font object the form's pages draw with
///   ([PdfFormPages.font]), so the package embeds one tagged subset with
///   exact widths for each bundled file, never two (design 6.7).
/// - **Pictures** go in as their JPEG bytes with `PdfImage.jpegStream`,
///   read from the report copy when the file is written; never decoded
///   (design 6.7).
/// - **The cover and index** is laid out after the sections it lists and
///   inserted after the form; a section's page in the index and the
///   footer's "Page 12 of 38" are read when the pages are drawn, from the
///   finished page list. Each section is a bookmark.
/// - **Every `MultiPage` sets `maxPages`** (S06-12 AC1; a scan holds it).
/// - **An attached PDF's pages** ([ReportAttachedPages], S06-15) are left
///   as that many empty Letter pages, each a page of the file with no
///   footer, between the `MultiPage`s of the blocks around them; the page
///   list counts them, so the index and "Page 12 of 38" do. The build puts
///   the PDF's own pages in their place ([attachedPlaces]).
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/map/tile_math.dart' show TileId;
import '../../domain/report/attached_pdfs.dart';
import '../../domain/report/font_metrics.dart';
import '../../domain/report/report_layout.dart';
import '../../domain/report/year_report.dart';
import '../report_renderer.dart';
import 'pdf_form_pages.dart';
import 'pdf_map_figure.dart';

/// The most pages one block may run across before `pdf` stops the build
/// (checked in debug builds): a paragraph is at most 2,000 characters,
/// under two pages.
const blockMaxPages = 10;

/// The sections' margins, in points: three quarters of an inch.
const sectionMargin = 54.0;

/// The width inside the margins: 504 pt on Letter.
const sectionWidth = 612 - 2 * sectionMargin;

/// The largest a photo of the appendix is drawn: the width, and 270 pt
/// high, so two fit on a page with their details and captions.
const photoMaxHeight = 270.0;

/// The same for a place's photo in the map's key (S13-4).
const keyPhotoMaxHeight = 170.0;

/// A thumbnail's box.
const thumbnailSize = 88.0;

/// The largest a document's page picture is drawn.
const documentMaxHeight = 540.0;

/// Draws [layout]'s sections into [document], after the form's pages that
/// [form] drew, with [images]' report copies. The pages are generated
/// here and painted by [PdfReportSections.paint].
final class PdfReportSections {
  PdfReportSections(
    this.document,
    this.form,
    this.layout,
    this.images, {
    this.mapTiles = const {},
  });

  final pw.Document document;
  final PdfFormPages form;
  final ReportLayout layout;
  final ReportImages images;

  /// The map page's tiles (S13-3).
  final Map<TileId, Uint8List> mapTiles;

  final _fonts = <FormFontFile, pw.Font>{};
  final _pictures = <String, PdfImage>{};

  /// The tiles drawn so far; null for one that can't be read. Maps that
  /// share a tile share its image.
  final _tileImages = <TileId, PdfImage?>{};
  final _pages = <pw.Page>[];

  /// Each section's first page, the form's included.
  final firstPages = <ReportSection, PdfPage>{};

  /// The pages left for each attached PDF: its first, and how many.
  final _attached = <({String documentId, PdfPage first, int count})>[];

  /// Where the attached PDFs' pages go, from the finished page list.
  List<AttachedPagesPlace> get attachedPlaces {
    final pages = _pdf.pdfPageList.pages;
    return [
      for (final left in _attached)
        AttachedPagesPlace(
          documentId: left.documentId,
          firstPage: pages.indexOf(left.first) + 1,
          pageCount: left.count,
        ),
    ];
  }

  PdfDocument get _pdf => document.document;

  pw.Font _font(FormFontFile file) =>
      _fonts.putIfAbsent(file, () => _DocumentFont(form, file));

  pw.TextStyle _style(ReportTextStyle style) {
    final font = _font(style.file);
    return pw.TextStyle(
      font: font,
      fontNormal: font,
      fontBold: font,
      fontItalic: font,
      fontBoldItalic: font,
      fontSize: style.size,
      lineSpacing: style.size * 0.25,
    );
  }

  late final _theme = pw.ThemeData.withFont(
    base: _font(FormFontFile.sansRegular),
    bold: _font(FormFontFile.sansBold),
    italic: _font(FormFontFile.sansItalic),
    boldItalic: _font(FormFontFile.sansBoldItalic),
  );

  /// Generates every section's pages: the sections after the form in order,
  /// then the cover and index, inserted after the form.
  void generate() {
    final pages = _pdf.pdfPageList.pages;
    if (pages.isNotEmpty) firstPages[ReportSection.form] = pages.first;
    for (final section in layout.sections) {
      if (section.section == ReportSection.cover) continue;
      final before = pages.length;
      _generate(section, null);
      firstPages[section.section] = pages[before];
    }
    for (final section in layout.sections) {
      if (section.section != ReportSection.cover) continue;
      _generate(section, layout.formPageCount);
      firstPages[section.section] = pages[layout.formPageCount];
    }
  }

  /// Generates [section]'s pages, inserted at [index] or after the pages
  /// there are: its blocks in `MultiPage`s, and at each attached PDF the
  /// pages left for it.
  void _generate(ReportSectionLayout section, int? index) {
    final pages = _pdf.pdfPageList.pages;
    var at = index;
    var run = <ReportBlock>[];
    void flush() {
      if (run.isEmpty) return;
      final before = pages.length;
      _generateBlocks(run, at);
      if (at case final i?) at = i + pages.length - before;
      run = [];
    }

    for (final block in section.blocks) {
      if (block is! ReportAttachedPages) {
        run.add(block);
        continue;
      }
      flush();
      final first = PdfPage(_pdf, pageFormat: PdfPageFormat.letter, index: at);
      if (at case final i?) at = i + 1;
      for (var i = 1; i < block.pageCount; i++) {
        PdfPage(_pdf, pageFormat: PdfPageFormat.letter, index: at);
        if (at case final i?) at = i + 1;
      }
      _attached.add((
        documentId: block.documentId,
        first: first,
        count: block.pageCount,
      ));
    }
    flush();
  }

  void _generateBlocks(List<ReportBlock> blocks, int? index) {
    final page = pw.MultiPage(
      pageTheme: pw.PageTheme(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(sectionMargin),
        theme: _theme,
      ),
      maxPages: blockMaxPages,
      footer: _footer,
      build: (_) => [for (final block in blocks) _block(block)],
    );
    page.generate(document, index: index);
    _pages.add(page);
  }

  /// Draws the generated pages, now that the page list is complete, and adds
  /// the sections' bookmarks in the package's order.
  void paint() {
    for (final page in _pages) {
      page.postProcess(document);
    }
    for (final section in layout.index) {
      final page = firstPages[section];
      final title = reportSectionTitle(section);
      if (page == null || title == null) continue;
      _pdf.outline.add(PdfOutline(_pdf, title: title, dest: page));
    }
  }

  pw.Widget _footer(pw.Context context) => pw.Container(
    alignment: pw.Alignment.center,
    padding: const pw.EdgeInsets.only(top: 12),
    child: pw.Text(
      layout.footer(context.pageNumber, context.pagesCount),
      style: _style(ReportTextStyle.footer),
    ),
  );

  pw.Widget _block(ReportBlock block) => switch (block) {
    ReportParagraph() => _paragraph(block),
    ReportHeading(:final text, :final style) => pw.Padding(
      padding: pw.EdgeInsets.only(top: style.size * 0.4, bottom: 4),
      child: pw.Text(text, style: _style(style)),
    ),
    ReportRow() => pw.Padding(
      padding: pw.EdgeInsets.only(left: block.indent, bottom: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          for (final (i, cell) in block.cells.indexed)
            pw.Expanded(
              flex: block.flex[i],
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(right: 8),
                child: pw.Text(
                  cell,
                  style: _style(i == 0 ? block.firstStyle : block.style),
                ),
              ),
            ),
        ],
      ),
    ),
    ReportIndexLine(:final section, :final title) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 2),
      child: pw.Row(
        children: [
          pw.Expanded(
            child: pw.Text(title, style: _style(ReportTextStyle.body)),
          ),
          _FirstPageOf(() => firstPages[section], _style(ReportTextStyle.body)),
        ],
      ),
    ),
    ReportPhotoBlock(
      :final photoId,
      :final details,
      :final missingCopyText,
      :final inKey,
    ) =>
      pw.Padding(
        padding: pw.EdgeInsets.only(left: inKey ? keyIndent : 0),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _picture(
              images.photos[photoId],
              inKey ? sectionWidth - keyIndent : sectionWidth,
              inKey ? keyPhotoMaxHeight : photoMaxHeight,
              missingCopyText: missingCopyText,
            ),
            pw.SizedBox(height: 4),
            pw.Text(details, style: _style(ReportTextStyle.detail)),
          ],
        ),
      ),
    ReportMissingPhoto() => pw.Container(
      width: sectionWidth,
      padding: pw.EdgeInsets.fromLTRB(8, 8, 8, block.closed ? 8 : 4),
      decoration: pw.BoxDecoration(
        border: block.closed
            ? pw.Border.all(width: 0.75)
            : const pw.Border(
                top: pw.BorderSide(width: 0.75),
                left: pw.BorderSide(width: 0.75),
                right: pw.BorderSide(width: 0.75),
              ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(block.message, style: _style(ReportTextStyle.body)),
          if (block.details.isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(block.details, style: _style(ReportTextStyle.detail)),
          ],
        ],
      ),
    ),
    ReportThumbnails(:final photoIds, :final indent) => pw.Padding(
      padding: pw.EdgeInsets.only(left: indent, top: 2, bottom: 4),
      child: pw.Row(
        children: [
          for (final id in photoIds)
            pw.Padding(
              padding: const pw.EdgeInsets.only(right: 6),
              child: pw.SizedBox(
                width: thumbnailSize,
                height: thumbnailSize,
                child: _picture(
                  images.thumbnails[id],
                  thumbnailSize,
                  thumbnailSize,
                ),
              ),
            ),
        ],
      ),
    ),
    ReportDocumentImage(:final documentId, :final missingCopyText) =>
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6),
        child: _picture(
          images.documents[documentId],
          sectionWidth,
          documentMaxHeight,
          missingCopyText: missingCopyText,
        ),
      ),
    ReportMapFigure(:final page) => mapFigure(
      _pdf,
      page,
      tiles: mapTiles,
      images: _tileImages,
      font: form.font(FormFontFile.sansBold),
    ),
    ReportMapLegend(:final items) => pw.Wrap(
      spacing: 14,
      runSpacing: 4,
      crossAxisAlignment: pw.WrapCrossAlignment.center,
      children: [
        for (final item in items)
          pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              legendMark(item),
              pw.SizedBox(width: 5),
              pw.Text(item.label, style: _style(ReportTextStyle.body)),
            ],
          ),
      ],
    ),
    // Left as pages of their own by [_generate]; never in a MultiPage.
    ReportAttachedPages() => pw.SizedBox(),
    ReportPageBreak(:final unlessFree) => pw.NewPage(freeSpace: unlessFree),
    ReportGap(:final height) => pw.SizedBox(height: height),
  };

  /// A paragraph: a `Text` that may cross a page (D53), straight in the
  /// page list but for its padding (and, closing a box, its sides).
  pw.Widget _paragraph(ReportParagraph block) {
    final text = pw.Text(
      block.text,
      style: _style(block.style),
      overflow: pw.TextOverflow.span,
    );
    if (block.closesBox) {
      // As wide as the box above it; its sides and bottom close it.
      return pw.ConstrainedBox(
        constraints: const pw.BoxConstraints(minWidth: sectionWidth),
        child: pw.DecoratedBox(
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              left: pw.BorderSide(width: 0.75),
              right: pw.BorderSide(width: 0.75),
              bottom: pw.BorderSide(width: 0.75),
            ),
          ),
          child: pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: text,
          ),
        ),
      );
    }
    return pw.Padding(
      padding: pw.EdgeInsets.only(
        left: block.indent,
        bottom: block.style.size * 0.4,
      ),
      child: text,
    );
  }

  /// [copy] drawn as large as fits [maxWidth] by [maxHeight], keeping its
  /// shape; without a copy, a frame, 4:3, as large as fits, with
  /// [missingCopyText] in its center (a photo or an image document,
  /// S06-12 AC5 and AC6) or empty (a thumbnail).
  pw.Widget _picture(
    ReportImageCopy? copy,
    double maxWidth,
    double maxHeight, {
    String? missingCopyText,
  }) {
    if (copy == null) {
      final width = maxWidth < maxHeight * 4 / 3 ? maxWidth : maxHeight * 4 / 3;
      return pw.Container(
        width: width,
        height: width * 3 / 4,
        alignment: pw.Alignment.center,
        padding: const pw.EdgeInsets.all(8),
        child: missingCopyText == null
            ? null
            : pw.Text(
                missingCopyText,
                style: _style(ReportTextStyle.body),
                textAlign: pw.TextAlign.center,
              ),
        decoration: pw.BoxDecoration(
          // A mid gray.
          border: pw.Border.all(
            width: 0.5,
            color: const PdfColor(0.46, 0.46, 0.46),
          ),
        ),
      );
    }
    final scale = [
      maxWidth / copy.width,
      maxHeight / copy.height,
    ].reduce((a, b) => a < b ? a : b);
    final picture = _pictures.putIfAbsent(
      copy.path,
      () => PdfImage.jpegStream(
        _pdf,
        width: copy.width,
        height: copy.height,
        length: copy.bytes,
        write: (out) => _copyFile(copy.path, out),
      ),
    );
    return pw.Image(
      pw.ImageProxy(picture),
      width: copy.width * scale,
      height: copy.height * scale,
      fit: pw.BoxFit.contain,
    );
  }
}

/// Writes the file at [path] into [out], 64 KB at a time.
void _copyFile(String path, PdfStream out) {
  final file = File(path).openSync();
  try {
    final buffer = Uint8List(1 << 16);
    for (var read = file.readIntoSync(buffer); read > 0;) {
      out.putBytes(Uint8List.sublistView(buffer, 0, read));
      read = file.readIntoSync(buffer);
    }
  } finally {
    file.closeSync();
  }
}

/// A font of `pdf`'s widgets that is the document's own: [buildFont] gives
/// the font object the form's pages draw with, embedded once (design 6.7,
/// "The renderer and `pdf`").
final class _DocumentFont extends pw.Font {
  _DocumentFont(this._form, this._file);

  final PdfFormPages _form;
  final FormFontFile _file;

  @override
  PdfFont buildFont(PdfDocument pdfDocument) {
    if (pdfDocument != _form.document) {
      throw StateError('The report\'s fonts belong to its own document');
    }
    return _form.font(_file);
  }

  @override
  String get fontName => _file.fileName;

  @override
  String toString() => '<Report font ${_file.fileName}>';
}

/// A section's first page number in the index, right-aligned: as wide as
/// four digits when laid out, and read from the finished page list when
/// drawn, since the cover is inserted before the sections it lists.
final class _FirstPageOf extends pw.Widget {
  _FirstPageOf(this._page, this._style);

  final PdfPage? Function() _page;
  final pw.TextStyle _style;

  @override
  void layout(
    pw.Context context,
    pw.BoxConstraints constraints, {
    bool parentUsesSize = false,
  }) {
    final probe = pw.Text('0000', style: _style)
      ..layout(context, const pw.BoxConstraints());
    box = PdfRect(0, 0, probe.box!.width, probe.box!.height);
  }

  @override
  void paint(pw.Context context) {
    super.paint(context);
    final page = _page();
    if (page == null) return;
    final number = context.document.pdfPageList.pages.indexOf(page) + 1;
    final text = pw.Text('$number', style: _style)
      ..layout(context, const pw.BoxConstraints());
    text.box = PdfRect(
      box!.right - text.box!.width,
      box!.bottom,
      text.box!.width,
      text.box!.height,
    );
    text.paint(context);
  }
}
