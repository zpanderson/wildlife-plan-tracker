/// The report's renderer (S06-11; design 6.5; D52, D53).
///
/// The renderer only draws what the pure steps placed: the form's pages as
/// `layoutForm` laid them out (and, from S06-12, the evidence sections'
/// blocks). Its `pdf` implementation is in `core/report/pdf/`, the only
/// folder that imports `package:pdf` (the layers test, S06-11 AC1).
/// `render_isolate.dart` runs it in a spawned isolate, with "Stop" and a
/// time limit.
library;

import 'dart:typed_data';

import '../domain/report/font_metrics.dart';
import '../domain/report/form_layout.dart';
import '../domain/report/report_properties.dart';

/// What a render draws: plain values, so it can be sent to the isolate that
/// renders it.
final class RenderJob {
  RenderJob({
    required this.form,
    required Map<FormFontFile, Uint8List> fonts,
    required this.logo,
    required this.properties,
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
}

/// What a finished render wrote.
final class RenderedReport {
  const RenderedReport({required this.pageCount, required this.bytes});

  /// The PDF's pages.
  final int pageCount;

  /// The file's size in bytes.
  final int bytes;
}

/// Draws a [RenderJob] into a PDF file.
abstract interface class ReportRenderer {
  /// Writes [job] as a new PDF at [path] and says what it wrote. It runs
  /// on the isolate that calls it; `RenderRun` calls it in a spawned one.
  /// Throws when it can't: the caller deletes what it left.
  Future<RenderedReport> render(RenderJob job, String path);
}
