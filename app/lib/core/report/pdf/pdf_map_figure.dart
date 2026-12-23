/// The report's map, drawn (S13-3; D21, D93; map-work.md 4.6): the page
/// `layoutMapPage` placed, over the scene `reportMapScene` builds from it.
///
/// - **Imagery** is each tile's own file: a JPEG goes in as it is, never
///   decoded, and a PNG is decoded by `pdf`.
/// - **Shapes and pictures** are vectors. The pictures are drawn from path
///   text, Material's glyphs too (`glyph_paths.dart`).
/// - **It reads in black and white**: every line has a black edge, a worked
///   place has a heavy ring as well as its color, and each number is black
///   on a white box over everything else.
library;

import 'dart:typed_data';

import 'package:path_parsing/path_parsing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../domain/map/activity_colors.dart' show boundaryColor;
import '../../domain/map/geo_point.dart';
import '../../domain/map/geometry.dart';
import '../../domain/map/glyph_paths.dart';
import '../../domain/map/map_fit.dart';
import '../../domain/map/symbol_library.dart';
import '../../domain/map/tile_math.dart' show TileId;
import '../../domain/report/report_layout.dart';
import '../../domain/report/report_map.dart';
import '../../map/map_scene.dart';
import '../report_map_scene.dart';

/// The strip over the map that holds the scale bar and the north arrow.
const mapStripHeight = 20.0;

/// The scene's widths are a screen's dp; on the page they are half that.
const _pointsPerDp = 0.5;

/// How far a line's black edge shows on each side.
const _edge = 0.6;

/// How far a tile runs under its neighbor, so no hairline shows between.
const _tileOverlap = 0.25;

const _dash = <num>[5, 3];

/// [page] as a widget as wide as the map's frame, centered, its strip over
/// it. [tiles] are the bytes of its imagery, [images] those already in
/// [document], which it adds to, and [font] is the bold face
/// its numbers were measured in.
pw.Widget mapFigure(
  PdfDocument document,
  MapPage page, {
  required Map<TileId, Uint8List> tiles,
  required Map<TileId, PdfImage?> images,
  required PdfFont font,
}) => pw.Center(
  child: pw.CustomPaint(
    size: PdfPoint(page.frame.width, page.frame.height + mapStripHeight),
    painter: (canvas, size) =>
        _MapDrawing(document, canvas, page, tiles, images, font).draw(),
  ),
);

/// A legend item's mark: a disc as the map's are, or the boundary's line.
pw.Widget legendMark(ReportLegendItem item) => pw.CustomPaint(
  size: const PdfPoint(18, 14),
  painter: (canvas, size) {
    final middle = size.y / 2;
    if (item.color case final color?) {
      _disc(canvas, 9, middle, color, ringed: item.ringed, scale: 0.6);
      if (item.shared) _dots(canvas, 9, middle, scale: 0.6);
    } else {
      void path() => canvas
        ..moveTo(0, middle)
        ..lineTo(18, middle);
      _dashedLine(canvas, path, boundaryOutlineWidth * _pointsPerDp);
    }
  },
);

final class _MapDrawing {
  _MapDrawing(
    this.document,
    this.canvas,
    this.page,
    this.tiles,
    this.images,
    this.font,
  );

  final PdfDocument document;
  final PdfGraphics canvas;
  final MapPage page;
  final Map<TileId, Uint8List> tiles;
  final Map<TileId, PdfImage?> images;
  final PdfFont font;

  /// The map's points on the canvas, whose y goes up from the frame's
  /// bottom.
  double _x(double x) => x - page.frame.left;
  double _y(double y) => page.frame.bottom - y;

  void _go(List<GeoPoint> points, {required bool close}) {
    for (final (index, point) in points.indexed) {
      final (x, y) = page.view.fit.project(point);
      index == 0 ? canvas.moveTo(_x(x), _y(y)) : canvas.lineTo(_x(x), _y(y));
    }
    if (close) canvas.closePath();
  }

  void draw() {
    final width = page.frame.width;
    final height = page.frame.height;
    final scene = reportMapScene(page.map);
    canvas
      ..saveContext()
      ..drawRect(0, 0, width, height)
      ..clipPath();
    _imagery();
    scene.areas.forEach(_area);
    scene.lines.forEach(_line);
    for (final boundary in scene.boundary) {
      _dashedLine(
        canvas,
        () => _rings(boundary),
        boundary.strokeWidth * _pointsPerDp,
      );
    }
    canvas
      ..restoreContext()
      ..setStrokeColor(PdfColors.black)
      ..setLineWidth(0.75)
      ..drawRect(0, 0, width, height)
      ..strokePath();
    _markers();
    _strip(width, height);
  }

  void _imagery() {
    for (final (:tile, :box) in page.tiles) {
      final image = images.putIfAbsent(tile, () => _imageOf(tile));
      if (image == null) continue;
      canvas.drawImage(
        image,
        _x(box.left),
        _y(box.bottom) - _tileOverlap,
        box.width + _tileOverlap,
        box.height + _tileOverlap,
      );
    }
  }

  /// Null for a damaged file, or none: its square stays bare, and the build
  /// goes on.
  PdfImage? _imageOf(TileId tile) {
    final bytes = tiles[tile];
    if (bytes == null) return null;
    try {
      return PdfImage.file(document, bytes: bytes);
    } on Object {
      return null;
    }
  }

  void _rings(SceneArea area) {
    for (final part in area.parts) {
      for (final ring in part.rings) {
        _go(ring, close: true);
      }
    }
  }

  void _area(SceneArea area) {
    for (final AreaPart(:rings) in area.parts) {
      for (final ring in rings) {
        _go(ring, close: true);
      }
      canvas
        ..setGraphicState(
          PdfGraphicState(fillOpacity: _opacity(area.fillColor)),
        )
        ..setFillColor(_color(area.fillColor))
        ..fillPath(evenOdd: true)
        ..setGraphicState(const PdfGraphicState(fillOpacity: 1));
    }
    _edged(() => _rings(area), area.strokeColor, area.strokeWidth);
  }

  void _line(SceneLine line) =>
      _edged(() => _go(line.points, close: false), line.color, line.width);

  /// [path] stroked in [color] with a black edge.
  void _edged(void Function() path, int color, double widthDp) {
    final width = widthDp * _pointsPerDp;
    canvas.setLineJoin(PdfLineJoin.round);
    path();
    canvas
      ..setStrokeColor(PdfColors.black)
      ..setLineWidth(width + 2 * _edge)
      ..strokePath();
    path();
    canvas
      ..setStrokeColor(_color(color))
      ..setLineWidth(width)
      ..strokePath();
  }

  /// The places' discs, the worked ones over the rest, then every number
  /// over them all.
  void _markers() {
    final map = page.map;
    for (final marker in [
      ...page.markers.where((m) => !m.worked),
      ...page.markers.where((m) => m.worked),
    ]) {
      final x = _x(marker.x);
      final y = _y(marker.y);
      final place = marker.places.first;
      if (map.looksAlike(marker)) {
        _disc(canvas, x, y, map.colorOf(place), ringed: marker.worked);
        _picture(map.pictureOf(place), x, y);
      } else {
        _disc(canvas, x, y, boundaryColor, ringed: marker.worked);
        _dots(canvas, x, y);
      }
    }
    for (final marker in page.markers) {
      final box = marker.numberBox;
      final bottom = _y(box.bottom);
      canvas
        ..setFillColor(PdfColors.white)
        ..setStrokeColor(PdfColors.black)
        ..setLineWidth(0.6)
        ..drawRRect(_x(box.left), bottom, box.width, box.height, 2, 2)
        ..fillAndStrokePath()
        ..setFillColor(PdfColors.black)
        ..drawString(
          font,
          mapNumberSize,
          marker.number,
          _x(box.left) + mapNumberMargin,
          // A digit is about 0.7 em tall.
          bottom + (box.height - 0.7 * mapNumberSize) / 2,
        );
    }
  }

  /// [picture] in black, centered at ([x], [y]).
  void _picture(SymbolPicture picture, double x, double y) {
    final (paths, viewBox) = switch (picture) {
      GlyphPicture(:final glyph) => (
        [materialGlyphPaths[glyph] ?? materialGlyphPaths['place']!],
        materialGlyphViewBox,
      ),
      PathPicture(:final paths, :final viewBox) => (paths, viewBox),
    };
    final scale = mapPictureSize / viewBox * symbolSetScale(picture.set);
    final half = viewBox / 2 * scale;
    // Each text on its own: one may start with a relative move, which
    // counts from 0,0 only at the start of a parse (`pathOf`).
    for (final text in paths) {
      writeSvgPathDataToPath(
        text,
        _PicturePath(canvas, x - half, y + half, scale),
      );
    }
    canvas
      ..setFillColor(PdfColors.black)
      ..fillPath();
  }

  /// The scale bar and the north arrow, over the map's right end.
  void _strip(double width, double bottom) {
    final MapScaleBar(:length, :label) = page.scaleBar;
    final base = bottom + 6;
    final arrow = width - 8;
    final end = arrow - 32;
    final start = end - length;
    canvas
      ..setFillColor(PdfColors.black)
      ..setStrokeColor(PdfColors.black)
      ..setLineWidth(1)
      // The bar, with a tick at each end.
      ..moveTo(start, base + 4)
      ..lineTo(start, base)
      ..lineTo(end, base)
      ..lineTo(end, base + 4)
      ..strokePath()
      // The arrow points up the page, which is north.
      ..moveTo(arrow, base + 12)
      ..lineTo(arrow - 4, base - 1)
      ..lineTo(arrow, base + 2)
      ..lineTo(arrow + 4, base - 1)
      ..closePath()
      ..fillPath()
      ..drawString(font, 10, northLabel, arrow - 14, base + 1);
    final labelWidth = font.stringMetrics(label).advanceWidth * 8;
    canvas.drawString(font, 8, label, start - labelWidth - 5, base);
  }
}

/// Path text drawn on the canvas, its box's top left at ([left], [top]).
final class _PicturePath implements PathProxy {
  _PicturePath(this.canvas, this.left, this.top, this.scale);

  final PdfGraphics canvas;
  final double left;
  final double top;
  final double scale;

  double _x(double x) => left + x * scale;
  double _y(double y) => top - y * scale;

  @override
  void moveTo(double x, double y) => canvas.moveTo(_x(x), _y(y));

  @override
  void lineTo(double x, double y) => canvas.lineTo(_x(x), _y(y));

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => canvas.curveTo(_x(x1), _y(y1), _x(x2), _y(y2), _x(x3), _y(y3));

  @override
  void close() => canvas.closePath();
}

/// A place's disc of [color] at ([x], [y]), in a ring when [ringed].
void _disc(
  PdfGraphics canvas,
  double x,
  double y,
  int color, {
  required bool ringed,
  double scale = 1,
}) {
  void circle(double radius, PdfColor fill) => canvas
    ..setFillColor(fill)
    ..drawEllipse(x, y, radius * scale, radius * scale)
    ..fillPath();
  if (ringed) {
    circle(mapRingRadius, PdfColors.black);
    circle(mapRingRadius - 1.6, PdfColors.white);
  }
  circle(mapDiscRadius, PdfColors.black);
  circle(mapDiscRadius - 0.7, _color(color));
}

/// Three dots on the disc at ([x], [y]): places that look different share
/// it.
void _dots(PdfGraphics canvas, double x, double y, {double scale = 1}) {
  canvas.setFillColor(PdfColors.black);
  for (final (dx, dy) in const [(0.0, 3.0), (-3.0, -2.0), (3.0, -2.0)]) {
    canvas
      ..drawEllipse(x + dx * scale, y + dy * scale, 1.7 * scale, 1.7 * scale)
      ..fillPath();
  }
}

/// The boundary's line: white dashes on black, which shows on imagery and
/// on paper.
void _dashedLine(PdfGraphics canvas, void Function() path, double width) {
  canvas.setLineJoin(PdfLineJoin.round);
  path();
  canvas
    ..setStrokeColor(PdfColors.black)
    ..setLineWidth(width + 2 * _edge)
    ..strokePath();
  path();
  canvas
    ..setStrokeColor(PdfColors.white)
    ..setLineWidth(width)
    ..setLineDashPattern(_dash)
    ..strokePath()
    ..setLineDashPattern();
}

PdfColor _color(int argb) => PdfColor.fromInt(argb | 0xFF000000);

double _opacity(int argb) => (argb >>> 24) / 255;
