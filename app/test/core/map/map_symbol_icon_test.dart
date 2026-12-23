import 'dart:io';
import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_parsing/path_parsing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/glyph_paths.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/map/feature_icons.dart';
import 'package:wildlife_plan_tracker/core/map/map_symbol_icon.dart';

/// The space left around each icon, in dp, where nothing may be painted.
const _margin = 12.0;
const _columns = 10;

/// A color no anti-aliased edge can make by accident.
const _paint = Color(0xFF1565C0);

final _paths = [
  for (final picture in symbolPictures.values)
    if (picture is PathPicture) picture,
];

/// Each picture at [size] in its own cell, [_margin] from the next.
Widget _grid(double size) {
  final cell = size + 2 * _margin;
  final rows = (_paths.length / _columns).ceil();
  return Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: RepaintBoundary(
        key: const ValueKey('grid'),
        child: SizedBox(
          width: cell * _columns,
          height: cell * rows,
          child: Stack(
            children: [
              for (final (i, picture) in _paths.indexed)
                Positioned(
                  left: (i % _columns) * cell + _margin,
                  top: (i ~/ _columns) * cell + _margin,
                  child: MapSymbolIcon(picture, size: size, color: _paint),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// [glyph]'s outline of `glyph_paths.dart`, drawn as the report draws it.
class _OutlinePainter extends CustomPainter {
  const _OutlinePainter(this.glyph);

  final String glyph;

  @override
  void paint(Canvas canvas, Size size) {
    final path = _PathOf();
    writeSvgPathDataToPath(materialGlyphPaths[glyph], path);
    canvas
      ..scale(size.width / materialGlyphViewBox)
      ..drawPath(path.path, Paint()..color = _paint);
  }

  @override
  bool shouldRepaint(_OutlinePainter old) => old.glyph != glyph;
}

class _PathOf extends PathProxy {
  final path = Path();

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
  @override
  void lineTo(double x, double y) => path.lineTo(x, y);
  @override
  void cubicTo(double a, double b, double c, double d, double e, double f) =>
      path.cubicTo(a, b, c, d, e, f);
  @override
  void close() => path.close();
}

void main() {
  // S13-3: `pdf` can't embed the icon font, so the report draws these.
  group("S13-3: the report's outlines of Material's glyphs", () {
    test('S13-3: there is one for each glyph the library names, and for the '
        'pin an unknown one shows', () {
      expect(materialGlyphPaths.keys.toSet(), containsAll(materialGlyphs.keys));
      expect(
        materialGlyphPaths.keys,
        containsAll({
          for (final picture in symbolPictures.values)
            if (picture is GlyphPicture) picture.glyph,
          'place',
        }),
      );
    });

    testWidgets('S13-3: each covers the same pixels as its Icon, but for '
        'the edges', (tester) async {
      // The icon font itself: a test draws boxes without it.
      var folder = File(Platform.resolvedExecutable).parent;
      while (!Directory(p.join(folder.path, 'material_fonts')).existsSync()) {
        folder = folder.parent;
      }
      final font = File(
        p.join(folder.path, 'material_fonts/MaterialIcons-Regular.otf'),
      );
      await tester.runAsync(() async {
        final data = ByteData.sublistView(font.readAsBytesSync());
        await (FontLoader('MaterialIcons')..addFont(Future.value(data))).load();
      });
      const size = 96.0;
      final glyphs = materialGlyphs.keys.toList();
      tester.view.physicalSize = Size(2 * size, size * glyphs.length);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: const ValueKey('glyphs'),
            child: Column(
              children: [
                for (final glyph in glyphs)
                  Row(
                    children: [
                      Icon(materialGlyphs[glyph], size: size, color: _paint),
                      CustomPaint(
                        size: const Size(size, size),
                        painter: _OutlinePainter(glyph),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('glyphs')),
      );
      final bytes = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        image.dispose();
        return data!;
      }))!;
      const side = size ~/ 1;
      for (final (row, glyph) in glyphs.indexed) {
        var icon = 0.0;
        var difference = 0.0;
        for (var y = row * side; y < (row + 1) * side; y++) {
          for (var x = 0; x < side; x++) {
            double alpha(int x) =>
                bytes.getUint8((y * 2 * side + x) * 4 + 3) / 255;
            icon += alpha(x);
            difference += (alpha(x) - alpha(x + side)).abs();
          }
        }
        expect(icon, greaterThan(size * size * 0.05), reason: glyph);
        expect(difference / icon, lessThan(0.05), reason: glyph);
      }
    });
  });

  group('S04-6 AC8: MapSymbolIcon', () {
    for (final size in [24.0, 32.0]) {
      testWidgets('S04-6 AC8: each of the 93 path pictures at ${size.toInt()} '
          'dp paints its color inside its box and nothing outside it', (
        tester,
      ) async {
        expect(_paths, hasLength(93));
        tester.view.physicalSize = const Size(2000, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(_grid(size));
        expect(tester.takeException(), isNull);

        const ratio = 2.0;
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('grid')),
        );
        final (bytes, width) = (await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: ratio);
          final data = await image.toByteData(
            format: ui.ImageByteFormat.rawStraightRgba,
          );
          final width = image.width;
          image.dispose();
          return (data!, width);
        }))!;

        final cell = (size + 2 * _margin) * ratio;
        final margin = _margin * ratio;
        final box = size * ratio;
        for (final (i, picture) in _paths.indexed) {
          final left = (i % _columns) * cell;
          final top = (i ~/ _columns) * cell;
          var inside = 0;
          // The painted area, in pixels: each pixel's alpha, summed.
          var coverage = 0.0;
          var outside = 0;
          var wrongColor = 0;
          for (var y = top; y < top + cell; y++) {
            for (var x = left; x < left + cell; x++) {
              final offset = (y.toInt() * width + x.toInt()) * 4;
              final alpha = bytes.getUint8(offset + 3);
              if (alpha == 0) continue;
              final inBox =
                  x >= left + margin &&
                  x < left + margin + box &&
                  y >= top + margin &&
                  y < top + margin + box;
              if (!inBox) {
                outside++;
                continue;
              }
              coverage += alpha / 255;
              if (alpha == 255) {
                // A solid pixel is the icon's color.
                final rgb =
                    bytes.getUint8(offset) << 16 |
                    bytes.getUint8(offset + 1) << 8 |
                    bytes.getUint8(offset + 2);
                if (rgb == _paint.toARGB32() & 0xFFFFFF) {
                  inside++;
                } else {
                  wrongColor++;
                }
              }
            }
          }
          expect(outside, 0, reason: '${picture.id} paints outside its box');
          expect(wrongColor, 0, reason: '${picture.id} paints another color');
          // Something solid in the icon's color, and a visible share of the
          // box: the lightest pictures, game-icons:road and
          // game-icons:crosshair, cover about 7% and 8% of it.
          expect(inside, greaterThan(0), reason: '${picture.id} is not solid');
          expect(
            coverage,
            greaterThan(box * box * 0.04),
            reason: '${picture.id} paints too little',
          );
        }
      });
    }

    testWidgets('S04-6 AC8: a glyph picture draws as Icon does', (
      tester,
    ) async {
      final glyph = symbolPictures['material:propane_tank']! as GlyphPicture;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: MapSymbolIcon(glyph, size: 32, color: _paint)),
        ),
      );
      final icon = tester.widget<Icon>(find.byType(Icon));
      expect(icon.icon, Icons.propane_tank);
      expect(icon.icon, materialGlyphs['propane_tank']);
      expect(icon.size, 32);
      expect(icon.color, _paint);
      expect(
        find.byType(CustomPaint).evaluate().where((e) {
          final w = e.widget as CustomPaint;
          return w.painter != null;
        }),
        isEmpty,
      );
    });

    testWidgets('S04-6 AC8: a path picture is size dp square and silent '
        'unless given a label', (tester) async {
      final boar = symbolPictures['game-icons:boar']!;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MapSymbolIcon(boar, size: 32, color: _paint),
                MapSymbolIcon(
                  boar,
                  size: 20,
                  color: _paint,
                  semanticLabel: 'Predator control',
                ),
              ],
            ),
          ),
        ),
      );
      final icons = find.byType(MapSymbolIcon);
      expect(tester.getSize(icons.first), const Size(32, 32));
      expect(tester.getSize(icons.last), const Size(20, 20));
      expect(find.bySemanticsLabel('Predator control'), findsOneWidget);
    });

    test('S04-6 AC8: the scale is a constant per set: game-icons.net 0.85, '
        'Material Design Icons 1.0', () {
      expect(gameIconsScale, 0.85);
      expect(materialDesignIconsScale, 1.0);
      expect(symbolSetScale('game-icons.net'), gameIconsScale);
      expect(symbolSetScale('Material Design Icons'), materialDesignIconsScale);
      for (final picture in _paths) {
        expect(
          symbolSetScale(picture.set),
          picture.set == 'game-icons.net' ? 0.85 : 1.0,
          reason: picture.id,
        );
      }
    });

    test('S04-6 AC8: each path is built once and kept by id', () {
      final boar = symbolPictures['game-icons:boar']! as PathPicture;
      expect(identical(pathOf(boar), pathOf(boar)), isTrue);
      for (final picture in _paths) {
        final bounds = pathOf(picture).getBounds();
        expect(bounds.isEmpty, isFalse, reason: picture.id);
      }
    });
  });
}
