// S05-31 (D47; `docs/design/map-overlays-small-screens.md` 5.2): the map's
// buttons are whole or absent. `mapButtonsThatFit` says how many 48 dp
// buttons, 8 dp apart, fit whole in a box, in columns filled top to bottom
// (AC1), and `MapButtons` builds the first that many of its list, in order,
// and no other (AC2).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/map_buttons.dart';

void main() {
  group('S05-31 AC1: how many map buttons fit whole', () {
    test('S05-31 AC1: a column holds one button from 48 dp, two from 104 '
        'and three from 160; a row the same across', () {
      for (final (height, perColumn) in const [
        (47.0, 0),
        (48.0, 1),
        (103.0, 1),
        (104.0, 2),
        (159.9, 2),
        (160.0, 3),
      ]) {
        expect(
          mapButtonsThatFit(9, width: 48, height: height),
          perColumn,
          reason: 'height $height',
        );
      }
      for (final (width, columns) in const [
        (47.0, 0),
        (48.0, 1),
        (103.0, 1),
        (104.0, 2),
        (120.0, 2),
        (216.0, 4),
      ]) {
        expect(
          mapButtonsThatFit(9, width: width, height: 48),
          columns,
          reason: 'width $width',
        );
      }
    });

    test('S05-31 AC1: columns filled top to bottom: the count is the '
        'columns times the buttons in each, at most the count asked', () {
      for (final (width, height, count, fit) in const [
        (104.0, 104.0, 4, 4),
        (104.0, 104.0, 3, 3),
        (216.0, 48.0, 4, 4),
        (120.0, 160.0, 4, 4),
        (120.0, 103.0, 4, 2),
        (103.0, 160.0, 4, 3),
        (216.0, 103.0, 5, 4),
        (48.0, 216.0, 4, 4),
      ]) {
        expect(
          mapButtonsThatFit(count, width: width, height: height),
          fit,
          reason: '$count in $width x $height',
        );
      }
    });

    test('S05-31 AC1: none under 48 dp either way, whatever the other', () {
      for (final (width, height) in const [
        (47.0, 1000.0),
        (1000.0, 47.0),
        (0.0, 0.0),
        (47.9, 47.9),
        (double.infinity, 47.0),
        (47.0, double.infinity),
      ]) {
        expect(
          mapButtonsThatFit(4, width: width, height: height),
          0,
          reason: '$width x $height',
        );
      }
      expect(mapButtonsThatFit(0, width: 500, height: 500), 0);
    });

    test('S05-31 AC1: all of them with no width limit, or no limit at all', () {
      expect(mapButtonsThatFit(4, width: double.infinity, height: 48), 4);
      expect(mapButtonsThatFit(7, width: double.infinity, height: 160), 7);
      expect(
        mapButtonsThatFit(4, width: double.infinity, height: double.infinity),
        4,
      );
    });
  });

  group('S05-31 AC2: MapButtons builds the first that fit', () {
    const tips = ['Zoom in', 'Zoom out', 'Last', 'More 1', 'More 2'];

    /// [MapButtons] with three buttons of its own after the zoom pair, in a
    /// [width] x [height] dp box at the bottom right.
    Future<void> pumpButtons(
      WidgetTester tester, {
      required double width,
      required double height,
    }) async {
      final controller = MapSurfaceController();
      addTearDown(controller.dispose);
      Widget button(String tip) => IconButton.filled(
        style: mapButtonStyle(),
        tooltip: tip,
        onPressed: () {},
        icon: const Icon(Icons.circle),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomRight,
              child: SizedBox(
                width: width,
                height: height,
                child: Align(
                  alignment: Alignment.bottomRight,
                  child: MapButtons(
                    zoomButtons: true, // S08-12 (2026-12-21): the full stack.
                    controller: controller,
                    last: button(tips[2]),
                    more: [button(tips[3]), button(tips[4])],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final (width, height) in const [
      (48.0, 47.0),
      (48.0, 48.0),
      (104.0, 103.0),
      (103.0, 160.0),
      (160.0, 104.0),
      (216.0, 48.0),
      (300.0, 300.0),
    ]) {
      final count = mapButtonsThatFit(5, width: width, height: height);
      testWidgets('S05-31 AC2: in a ${width.toInt()} x ${height.toInt()} dp '
          'box, the first $count of five show, whole, 48 dp each, in '
          'columns filled top to bottom, and no other is built', (
        tester,
      ) async {
        await pumpButtons(tester, width: width, height: height);
        expect(tester.takeException(), isNull);
        expect(find.byType(IconButton), findsNWidgets(count));
        final box = tester.getRect(find.byType(MapButtons));
        final shown = [
          for (final tip in tips)
            if (find.byTooltip(tip).evaluate().isNotEmpty) tip,
        ];
        expect(shown, tips.take(count));
        final rects = [
          for (final tip in shown) tester.getRect(find.byTooltip(tip)),
        ];
        final screen = tester.getRect(find.byType(Scaffold));
        final room = Rect.fromLTRB(
          screen.right - width,
          screen.bottom - height,
          screen.right,
          screen.bottom,
        );
        expect(box.width, lessThanOrEqualTo(width));
        expect(box.height, lessThanOrEqualTo(height));
        for (final (i, rect) in rects.indexed) {
          expect(rect.size, const Size(48, 48));
          expect(room.contains(rect.topLeft), isTrue, reason: '$rect');
          expect(rect.right, lessThanOrEqualTo(room.right));
          expect(rect.bottom, lessThanOrEqualTo(room.bottom));
          if (i > 0) {
            final before = rects[i - 1];
            // Down the column, or on to the next column to the right.
            expect(
              rect.left == before.left && rect.top == before.bottom + 8 ||
                  rect.left == before.right + 8,
              isTrue,
              reason: '$before then $rect',
            );
          }
        }
      });
    }
  });

  // QA round 18 (2026-12-07; S05-31 AC1, AC2): the count the function gives
  // is what the `Wrap` lays out whole, in boxes off the 56 dp steps too
  // (fractions of a dp either side of a step): every button built is
  // inside the box, and none is laid past it.
  group('QA S05-31 (round 18): the count and the Wrap agree', () {
    testWidgets('QA S05-31 AC1 AC2 (round 18): in 81 boxes from 47.5 to 216.25 '
        'dp each way, MapButtons builds mapButtonsThatFit of five, each whole '
        'in the box', (tester) async {
      const tips = ['Zoom in', 'Zoom out', 'Last', 'More 1', 'More 2'];
      const sides = [
        47.5,
        48.0,
        55.9,
        103.9,
        104.0,
        111.99,
        160.0,
        215.5,
        216.25,
      ];
      final controller = MapSurfaceController();
      addTearDown(controller.dispose);
      Widget button(String tip) => IconButton.filled(
        style: mapButtonStyle(),
        tooltip: tip,
        onPressed: () {},
        icon: const Icon(Icons.circle),
      );
      for (final width in sides) {
        for (final height in sides) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Align(
                  alignment: Alignment.bottomRight,
                  child: SizedBox(
                    key: const ValueKey('box'),
                    width: width,
                    height: height,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: MapButtons(
                        zoomButtons:
                            true, // S08-12 (2026-12-21): the full stack.
                        controller: controller,
                        last: button(tips[2]),
                        more: [button(tips[3]), button(tips[4])],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          final count = mapButtonsThatFit(5, width: width, height: height);
          final box = tester.getRect(find.byKey(const ValueKey('box')));
          expect(
            find.byType(IconButton),
            findsNWidgets(count),
            reason: '$width x $height',
          );
          for (final tip in tips.take(count)) {
            final rect = tester.getRect(find.byTooltip(tip));
            expect(rect.size, const Size(48, 48), reason: tip);
            expect(
              rect.left >= box.left - 0.01 &&
                  rect.top >= box.top - 0.01 &&
                  rect.right <= box.right + 0.01 &&
                  rect.bottom <= box.bottom + 0.01,
              isTrue,
              reason: '$tip $rect outside $box',
            );
          }
        }
      }
    });
  });
}
