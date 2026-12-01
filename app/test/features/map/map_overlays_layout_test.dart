// D03-111: the Map tab's overlays (the offline banner, the "Put your
// property on the map" card and the map's buttons) never cover the imagery
// credit or each other, at 1.0x, 1.3x and 2.0x text, on 320 and 360 dp wide
// phones, in light and dark themes. The real surface draws the credit, with a
// fake tile source (no network) and Roboto, so text has real widths.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/map/map_credit.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'map_screen_test.dart' show MapTestApp, openMap;

/// The part of [finder]'s widget that is on screen: its rect, clipped by the
/// scroll view it sits in, if any.
Rect visibleRect(WidgetTester tester, Finder finder) {
  final rect = tester.getRect(finder);
  final scrollable = find.ancestor(
    of: finder,
    matching: find.byType(Scrollable),
  );
  if (scrollable.evaluate().isEmpty) return rect;
  return rect.intersect(tester.getRect(scrollable.first));
}

bool overlaps(Rect a, Rect b) =>
    a.width > 0 && a.height > 0 && b.width > 0 && b.height > 0 && a.overlaps(b);

void main() {
  const phones = [Size(320, 568), Size(360, 740)];

  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final withFeature in [false, true]) {
          final what = withFeature ? 'a feature' : 'no target (the card)';
          testWidgets(
            'S03-8 AC2 AC6 AC8 (D03-111): offline, with $what, at text scale '
            '$scale on a ${phone.width.toInt()} x ${phone.height.toInt()} dp '
            'phone (${brightness.name}), the banner, the card and the buttons '
            "don't cover the credit or each other",
            (tester) async {
              final fonts = materialFonts();
              if (fonts == null) {
                fail('No material_fonts/Roboto-Regular.ttf in the SDK');
              }
              await tester.runAsync(() => loadRoboto(fonts));
              tester.view.physicalSize = phone * 3;
              tester.view.devicePixelRatio = 3;
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              tester.platformDispatcher.platformBrightnessTestValue =
                  brightness;
              addTearDown(tester.view.reset);
              addTearDown(tester.platformDispatcher.clearAllTestValues);

              final map = MapTestApp(realSurface: true);
              map.app.network.online = false;
              final property = await map.property('Rocking R');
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
              expect(tester.takeException(), isNull);

              final mapRect = tester.getRect(find.byType(MapSurface));
              final credit = tester.getRect(find.byType(MapCredit).last);
              final creditText = tester.getRect(
                find.descendant(
                  of: find.byType(MapCredit),
                  matching: find.byType(Text),
                ),
              );
              // The credit is whole, on the map, along its bottom edge.
              expect(mapRect.contains(creditText.topLeft), isTrue);
              expect(
                creditText.bottom,
                lessThanOrEqualTo(mapRect.bottom),
                reason: '$creditText in $mapRect',
              );

              Rect cardOf(String text) => visibleRect(
                tester,
                find.ancestor(of: find.text(text), matching: find.byType(Card)),
              );
              final banner = cardOf(offlineBannerText);
              final card = withFeature ? null : cardOf(emptyMapTitle);
              final buttons = [
                for (final tip in ['Zoom in', 'Zoom out', 'Go to my location'])
                  visibleRect(tester, find.byTooltip(tip)),
              ];

              // Each overlay shows, and the buttons are whole and 48 dp.
              expect(banner.height, greaterThan(48), reason: '$banner');
              if (card != null) {
                expect(card.height, greaterThan(48), reason: '$card');
              }
              for (final b in buttons) {
                expect(b.width, greaterThanOrEqualTo(48));
                expect(b.height, greaterThanOrEqualTo(48));
              }

              final overlays = {
                'banner': banner,
                'card': ?card,
                for (final (i, b) in buttons.indexed) 'button $i': b,
              };
              for (final MapEntry(key: name, value: rect) in overlays.entries) {
                expect(
                  overlaps(rect, creditText),
                  isFalse,
                  reason: '$name $rect covers the credit $creditText',
                );
                expect(mapRect.contains(rect.topLeft), isTrue, reason: name);
                expect(
                  mapRect.contains(rect.bottomRight),
                  isTrue,
                  reason: name,
                );
                for (final MapEntry(key: other, value: otherRect)
                    in overlays.entries) {
                  if (other == name) continue;
                  expect(
                    overlaps(rect, otherRect),
                    isFalse,
                    reason: '$name $rect covers $other $otherRect',
                  );
                }
              }
              expect(credit.bottom, lessThanOrEqualTo(mapRect.bottom));
            },
          );
        }
      }
    }
  }

  testWidgets(
    'S03-8 AC8 (D03-111): with no room for all of it at 2.0x text on a 320 dp '
    'phone, the banner scrolls to its last words',
    (tester) async {
      final fonts = materialFonts();
      if (fonts == null) {
        fail('No material_fonts/Roboto-Regular.ttf in the SDK');
      }
      await tester.runAsync(() => loadRoboto(fonts));
      tester.view.physicalSize = const Size(960, 1704);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      final map = MapTestApp(realSurface: true);
      map.app.network.online = false;
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);

      final bannerText = find.text(offlineBannerText);
      final viewport = tester.getRect(
        find.ancestor(of: bannerText, matching: find.byType(Scrollable)).first,
      );
      expect(tester.getRect(bannerText).bottom, greaterThan(viewport.bottom));
      await tester.dragFrom(viewport.center, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(bannerText).bottom,
        lessThanOrEqualTo(viewport.bottom),
      );
    },
  );
}
