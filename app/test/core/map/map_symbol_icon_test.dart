import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

void main() {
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
