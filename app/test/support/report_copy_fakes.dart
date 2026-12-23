// Fakes for the report's copies (S06-12 AC5, AC6): a copy maker that writes
// a JPEG whose header gives the size asked for, a size reader that reads
// headers, and the job of a whole report (the form's pages and the evidence
// sections). The PDF takes a copy's bytes as they are, so a fake JPEG's
// bytes are what its size check counts.
//
// Imports only `lib/` and packages (T2).
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart'
    show TileId;
import 'package:wildlife_plan_tracker/core/domain/photos/display_copy.dart';
import 'package:wildlife_plan_tracker/core/domain/report/font_metrics.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_layout.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_map.dart'
    show MapImagery;
import 'package:wildlife_plan_tracker/core/domain/report/report_properties.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/platform/display_copy_maker.dart';
import 'package:wildlife_plan_tracker/core/platform/image_size_reader.dart';
import 'package:wildlife_plan_tracker/core/report/report_renderer.dart';

/// A baseline JPEG's markers with a frame header of [width] by [height] and
/// three components, then [payload] bytes of a pattern from [seed], then
/// the end marker. Not a picture a viewer can show; its header reads as
/// one, and its bytes go into a PDF as they are.
Uint8List headerJpeg(
  int width,
  int height, {
  int payload = 2000,
  int seed = 1,
}) {
  final bytes = BytesBuilder()
    ..add(const [0xFF, 0xD8]) // SOI
    ..add(const [0xFF, 0xE0, 0x00, 0x10]) // APP0, JFIF
    ..add(const [0x4A, 0x46, 0x49, 0x46, 0x00, 0x01, 0x01, 0x00])
    ..add(const [0x00, 0x01, 0x00, 0x01, 0x00, 0x00])
    ..add(const [0xFF, 0xC0, 0x00, 0x11, 0x08]) // SOF0, 8 bits
    ..add([height >> 8, height & 0xFF, width >> 8, width & 0xFF])
    ..add(const [0x03, 0x01, 0x22, 0x00, 0x02, 0x11, 0x01, 0x03, 0x11, 0x01])
    ..add(const [0xFF, 0xDA, 0x00, 0x08, 0x01, 0x01, 0x00, 0x00, 0x3F, 0x00]);
  bytes.add([for (var i = 0; i < payload; i++) (i * 7 + seed) % 251]);
  bytes.add(const [0xFF, 0xD9]); // EOI
  return bytes.takeBytes();
}

/// A [DisplayCopyMaker] that writes a [headerJpeg] of the size asked for,
/// [bytesFor] its long edge, and records each request; it fails (writing
/// nothing) for a source in [failing].
final class HeaderJpegCopyMaker implements DisplayCopyMaker {
  HeaderJpegCopyMaker({int Function(int longEdge)? bytesFor})
    : bytesFor = bytesFor ?? ((long) => long * 40);

  final int Function(int longEdge) bytesFor;
  final failing = <String>{};
  final requests =
      <({String sourcePath, String targetPath, PixelSize size, int quality})>[];

  @override
  Future<int?> make({
    required String sourcePath,
    required String targetPath,
    required PixelSize size,
    int quality = displayCopyJpegQuality,
  }) async {
    requests.add((
      sourcePath: sourcePath,
      targetPath: targetPath,
      size: size,
      quality: quality,
    ));
    if (failing.contains(sourcePath)) return null;
    final long = size.width > size.height ? size.width : size.height;
    final bytes = headerJpeg(size.width, size.height, payload: bytesFor(long));
    File(targetPath)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    return bytes.length;
  }
}

/// A [DisplayCopyMaker] that makes copies as [HeaderJpegCopyMaker] does,
/// noting each copy's target in [started] when it starts, and holds copy
/// number [holdAt] (counted from 1; none when null) until [release]:
/// [holding] completes when that copy starts (S06-23).
final class HeldCopyMaker implements DisplayCopyMaker {
  HeldCopyMaker({this.holdAt});

  final int? holdAt;
  final maker = HeaderJpegCopyMaker(bytesFor: (_) => 64);
  final started = <String>[];
  final _holding = Completer<void>();
  final _gate = Completer<void>();

  /// Completes when copy number [holdAt] has started.
  Future<void> get holding => _holding.future;

  /// Lets the held copy end.
  void release() => _gate.complete();

  @override
  Future<int?> make({
    required String sourcePath,
    required String targetPath,
    required PixelSize size,
    int quality = displayCopyJpegQuality,
  }) async {
    started.add(targetPath);
    if (started.length == holdAt) {
      _holding.complete();
      await _gate.future;
    }
    return maker.make(
      sourcePath: sourcePath,
      targetPath: targetPath,
      size: size,
      quality: quality,
    );
  }
}

/// An [ImageSizeReader] that reads each file's header (as the app's does)
/// and knows no upright size, so an original's header size is used.
final class HeaderSizeReader implements ImageSizeReader {
  @override
  Future<PixelSize?> read(String path) async {
    final file = await File(path).open();
    try {
      return await storedSizeFromHeader(file);
    } finally {
      await file.close();
    }
  }

  @override
  Future<PixelSize?> readUpright(String path) async => null;
}

/// The bundled font files' bytes.
Map<FormFontFile, Uint8List> bundledFontBytes() => {
  for (final file in FormFontFile.values)
    file: File(file.asset).readAsBytesSync(),
};

/// The whole report's job for [report]: its form's pages, laid out from
/// the form worked out, and its evidence sections, with [images] and the
/// attached PDFs' page counts [attachedPdfs] (S06-15), printed by the app
/// at 0.6.0, in [fonts].
RenderJob reportRenderJob(
  YearReport report,
  FormFonts fonts, {
  ReportImages images = ReportImages.none,
  String appVersion = '0.6.0+7',
  Map<String, int> attachedPdfs = const {},
  MapImagery? mapImagery,
  Map<TileId, Uint8List> mapTiles = const {},
}) {
  final form = layoutForm(report.form, report.filledForm.printedValues, fonts);
  return RenderJob(
    form: form,
    fonts: bundledFontBytes(),
    logo: switch (report.form.logo) {
      final logo? => File(logo.asset).readAsBytesSync(),
      null => null,
    },
    properties: reportProperties(
      year: report.year,
      propertyName: report.cover.propertyName,
      form: report.form,
      appVersion: appVersion,
    ),
    sections: layoutReport(
      report,
      form: form,
      fonts: fonts,
      appVersion: appVersion,
      attachedPdfs: attachedPdfs,
      mapImagery: mapImagery,
    ),
    images: images,
    mapTiles: mapTiles,
  );
}
