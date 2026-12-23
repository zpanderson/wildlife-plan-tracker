/// The report's renderer (S06-11; design 6.5; D52, D53).
///
/// The renderer only draws what the pure steps placed: the form's pages as
/// `layoutForm` laid them out, and the evidence sections' blocks as
/// `layoutReport` laid them out (S06-12), with the photos' report copies. Its `pdf` implementation is in `core/report/pdf/`, the only
/// folder that imports `package:pdf` (the layers test, S06-11 AC1).
/// `render_isolate.dart` runs it in a spawned isolate, with "Stop" and a
/// time limit.
library;

import 'dart:typed_data';

import '../domain/map/tile_math.dart' show TileId;
import '../domain/report/attached_pdfs.dart';
import '../domain/report/font_metrics.dart';
import '../domain/report/form_layout.dart';
import '../domain/report/report_layout.dart';
import '../domain/report/report_properties.dart';

/// What a render draws: plain values, so it can be sent to the isolate that
/// renders it.
final class RenderJob {
  RenderJob({
    required this.form,
    required Map<FormFontFile, Uint8List> fonts,
    required this.logo,
    required this.properties,
    this.sections,
    this.images = ReportImages.none,
    this.mapTiles = const {},
  }) : fonts = Map.unmodifiable(fonts);

  /// The form's pages, as `layoutForm` placed them (S06-10).
  final FormPages form;

  /// The bundled font files' bytes, each embedded as a subset of what the
  /// pages print in it.
  final Map<FormFontFile, Uint8List> fonts;

  /// The form's logo (its asset's bytes, a PNG), or null when the form
  /// file has none: its place stays empty.
  final Uint8List? logo;

  /// The file's own properties (design 6.8).
  final ReportProperties properties;

  /// The evidence sections after the form (S06-12): the cover and index,
  /// the summary, the work, the photos and the documents. Every report the
  /// app builds has them (O68); only the form's own tests leave them out.
  final ReportLayout? sections;

  /// The photos' and documents' report copies, made before the render
  /// (design 6.8, step 2). A photo or document without one prints an empty
  /// frame in its place.
  final ReportImages images;

  /// The map page's tiles (S13-3), the files' bytes as the tile store keeps
  /// them, read before the render: clearing the saved imagery meanwhile
  /// changes nothing.
  final Map<TileId, Uint8List> mapTiles;
}

/// A report copy: a JPEG in the cache folder (S06-12 AC5), read only when
/// the PDF is written, so the render never holds the pictures.
final class ReportImageCopy {
  const ReportImageCopy({
    required this.path,
    required this.width,
    required this.height,
    required this.bytes,
  });

  final String path;

  /// Its size in pixels, from its own header.
  final int width;
  final int height;

  /// Its size in bytes: what goes into the PDF.
  final int bytes;

  @override
  String toString() => 'ReportImageCopy($path, $width × $height, $bytes)';
}

/// The report copies of a build, by row id (S06-12 AC5, AC6).
final class ReportImages {
  const ReportImages({
    this.photos = const {},
    this.thumbnails = const {},
    this.documents = const {},
  });

  /// No copies: a report with no pictures, or the photo-free PDF.
  static const none = ReportImages();

  /// The photo appendix's copies, 1,280 px on the long edge, by photo id.
  final Map<String, ReportImageCopy> photos;

  /// The thumbnails, 320 px on the long edge, by photo id.
  final Map<String, ReportImageCopy> thumbnails;

  /// The documents that are images, as pages, by document id.
  final Map<String, ReportImageCopy> documents;

  /// Every copy.
  Iterable<ReportImageCopy> get all => [
    ...photos.values,
    ...thumbnails.values,
    ...documents.values,
  ];

  /// The copies' total size in bytes.
  int get totalBytes => all.fold(0, (sum, copy) => sum + copy.bytes);
}

/// What a finished render wrote.
final class RenderedReport {
  const RenderedReport({
    required this.pageCount,
    required this.bytes,
    this.attached = const [],
  });

  /// The PDF's pages, the pages left for attached PDFs included.
  final int pageCount;

  /// The file's size in bytes.
  final int bytes;

  /// The pages left empty for the attached PDFs' own pages (S06-15), in
  /// the file's order; the build puts the pages in.
  final List<AttachedPagesPlace> attached;
}

/// Draws a [RenderJob] into a PDF file.
abstract interface class ReportRenderer {
  /// Writes [job] as a new PDF at [path] and says what it wrote. It runs
  /// on the isolate that calls it; `RenderRun` calls it in a spawned one.
  /// Throws when it can't: the caller deletes what it left.
  Future<RenderedReport> render(RenderJob job, String path);
}
