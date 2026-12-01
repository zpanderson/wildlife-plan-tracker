// QA round 9a probes for S03-8's Map tab: large text on a phone-sized
// screen, in both themes, with the real surface, a fake tile source (no
// network) and Roboto, so text has real widths.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/base_layer.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'map_screen_test.dart' show MapTestApp, openMap;

/// The bundled layer's credit, read from the asset on disk.
String bundledCredit() =>
    parseBaseLayers(File('assets/map/base_layer.json').readAsStringSync())
        .defaultLayer
        .attribution;

Future<({Rect credit, Rect? card, Rect banner, List<Rect> buttons, Rect nav})>
pumpMap(
  WidgetTester tester, {
  required double scale,
  required Brightness brightness,
  required bool withFeature,
}) async {
  final fonts = materialFonts();
  if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf in the SDK');
  await tester.runAsync(() => loadRoboto(fonts));
  tester.view.physicalSize = const Size(1080, 2220);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  final map = MapTestApp(realSurface: true);
  map.app.network.online = false;
  final property = await map.property(
    'A ranch with a rather long name for the AppBar',
  );
  if (withFeature) {
    await map.addArea(property.id, 'Plot', [
      GeoPoint(30.74, -98.69),
      GeoPoint(30.74, -98.685),
      GeoPoint(30.745, -98.685),
      GeoPoint(30.745, -98.69),
    ]);
  }
  await map.pump(tester);
  await openMap(tester);
  final credit = tester.getRect(find.text(bundledCredit()));
  final cardFinder = find.ancestor(
    of: find.text(emptyMapTitle),
    matching: find.byType(Card),
  );
  Rect? card;
  if (cardFinder.evaluate().isNotEmpty) {
    // The card's own edge, inside its 4 dp margin.
    card = tester.getRect(cardFinder).deflate(4);
  }
  final banner = tester
      .getRect(
        find.ancestor(
          of: find.text(offlineBannerText),
          matching: find.byType(Card),
        ),
      )
      .deflate(4);
  return (
    credit: credit,
    card: card,
    banner: banner,
    buttons: [
      for (final tip in ['Zoom in', 'Zoom out', 'Go to my location'])
        tester.getRect(find.byTooltip(tip)),
    ],
    nav: tester.getRect(find.byType(NavigationBar)),
  );
}

void main() {
  for (final brightness in Brightness.values) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
        'QA S03-8 AC2 AC10 AC14: at text scale $scale on a 360 x '
        '740 dp phone (${brightness.name}), with a feature, the buttons are '
        '48 dp, the credit is above the navigation bar, nothing overflows, and the tap-target guideline passes',
        (tester) async {
          final semantics = tester.ensureSemantics();
          final r = await pumpMap(
            tester,
            scale: scale,
            brightness: brightness,
            withFeature: true,
          );
          expect(r.card, isNull);
          for (final b in r.buttons) {
            expect(b.width, greaterThanOrEqualTo(48));
            expect(b.height, greaterThanOrEqualTo(48));
          }
          expect(r.credit.bottom, lessThanOrEqualTo(r.nav.top));
          // textContrastGuideline isn't used here: with the real surface the
          // credit's text is merged into the map's semantics node, so the
          // guideline samples the whole map (observation 147).
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          expect(tester.takeException(), isNull);
          semantics.dispose();
        },
      );

      testWidgets(
        'QA S03-8 AC8 (D03-111): at text scale $scale on a 360 x 740 '
        'dp phone (${brightness.name}), the offline banner and the credit are '
        'clear of the map buttons',
        skip: scale >= 2.0 /* D03-111 */,
        (tester) async {
          final r = await pumpMap(
            tester,
            scale: scale,
            brightness: brightness,
            withFeature: true,
          );
          for (final b in r.buttons) {
            expect(b.overlaps(r.banner), isFalse, reason: '$b ${r.banner}');
            expect(b.overlaps(r.credit), isFalse, reason: '$b ${r.credit}');
          }
        },
      );

      testWidgets(
        'QA S03-8 AC2 AC6 (D03-111): at text scale $scale on a 360 '
        'x 740 dp phone (${brightness.name}), with no target, the card '
        "doesn't cover the credit",
        skip: scale > 1.0 /* D03-111 */,
        (tester) async {
          final r = await pumpMap(
            tester,
            scale: scale,
            brightness: brightness,
            withFeature: false,
          );
          expect(r.card, isNotNull);
          expect(
            r.card!.overlaps(r.credit),
            isFalse,
            reason: 'card ${r.card}, credit ${r.credit}',
          );
          for (final b in r.buttons) {
            expect(b.overlaps(r.card!), isFalse);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
