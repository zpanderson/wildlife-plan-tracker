// D03-111: the Map tab's overlays (the offline banner, "Finding your
// position…", the "Put your property on the map" card with its "Add a point"
// button, the map's buttons, the "Add" button and, while placing a point, the
// crosshair bar) never cover the imagery credit or each other, at 1.0x, 1.3x
// and 2.0x text, on 320 and 360 dp wide phones, in light and dark themes.
// S03-10 adds "Move"'s bar, which sits where the crosshair bar does.
// The real surface draws the credit, with a fake tile source (no network)
// and Roboto, so text has real widths.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/map_credit.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/fake_map_surface.dart';
import '../plan/plan_edit_qa_test.dart' show loadRoboto, materialFonts;
import 'add_point_test.dart' show PendingLocationService, addFab, openSheet;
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

/// What the map is doing when it is measured.
enum Mode {
  /// A new property: the card, the buttons and "Add".
  card('no target (the card)'),

  /// A property with a feature: the buttons and "Add".
  feature('a feature'),

  /// "Point at my location" waiting for a fix, on a new property: the
  /// card steps aside.
  finding('"Finding your position…"'),

  /// "Point at the centre of the map": the crosshair and its bar.
  placing('the crosshair bar'),

  /// A feeder's "Move" (S03-10 AC5): its bar under the map.
  moving('"Move"\'s bar');

  /// Whether a bar replaces "Add" under the map.
  bool get hasBar => this == placing || this == moving;

  const Mode(this.label);
  final String label;
}

Future<void> useLargeText(
  WidgetTester tester, {
  required Size phone,
  required double scale,
  Brightness brightness = Brightness.light,
}) async {
  final fonts = materialFonts();
  if (fonts == null) fail('No material_fonts/Roboto-Regular.ttf in the SDK');
  await tester.runAsync(() => loadRoboto(fonts));
  tester.view.physicalSize = phone * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// The Map tab, offline, with the real surface and a location service that
/// waits for the test.
Future<void> pumpMap(WidgetTester tester, Mode mode) async {
  final map = MapTestApp(realSurface: true);
  map.app.network.online = false;
  final property = await map.property('Rocking R');
  if (mode == Mode.feature || mode == Mode.placing) {
    await map.addArea(property.id, 'Plot', [
      GeoPoint(30.74, -98.69),
      GeoPoint(30.74, -98.685),
      GeoPoint(30.745, -98.685),
      GeoPoint(30.745, -98.69),
    ]);
  }
  final feeder = mode == Mode.moving
      ? await map.features.add(
          property.id,
          MapFeatureFields(
            type: MapFeatureType.feeder,
            name: 'Feeder 4',
            activity: Activity.supplementalFood,
            geometry: toGeoJson(PointGeometry(GeoPoint(30.742, -98.687))),
          ),
        )
      : null;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(tiles: map.tiles, location: PendingLocationService()),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMap(tester);
  switch (mode) {
    case Mode.card || Mode.feature:
      break;
    case Mode.finding:
      await openSheet(tester);
      await tester.ensureVisible(find.text(AddSheetTexts.pointAtMyLocation));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtMyLocation));
      // The spinner never settles: let the sheet close.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    case Mode.placing:
      await openSheet(tester);
      await tester.ensureVisible(find.text(AddSheetTexts.pointAtCentre));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCentre));
      await tester.pumpAndSettle();
    case Mode.moving:
      await startMoving(tester, feeder!);
  }
}

/// Opens [feeder]'s sheet, as a tap on it does, and taps "Move" (S03-10
/// AC5).
Future<void> startMoving(WidgetTester tester, StoredMapFeature feeder) async {
  tester.widget<MapSurface>(find.byType(MapSurface)).onFeatureTap!(feeder.id);
  await tester.pumpAndSettle();
  final move = find.descendant(
    of: find.byType(FeatureSheet),
    matching: find.text(FeatureSheetTexts.move),
  );
  await tester.scrollUntilVisible(
    move,
    100,
    scrollable: find
        .descendant(
          of: find.byType(FeatureSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(move);
  await tester.pumpAndSettle();
}

void main() {
  const phones = [Size(320, 568), Size(360, 740)];

  for (final phone in phones) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final mode in Mode.values) {
          testWidgets(
            'S03-8 AC2 AC6 AC8 S03-9 AC1 AC2 AC4 (D03-111): offline, with '
            '${mode.label}, at text scale $scale on a ${phone.width.toInt()} '
            'x ${phone.height.toInt()} dp phone (${brightness.name}), nothing '
            'covers the credit or another overlay',
            (tester) async {
              await useLargeText(
                tester,
                phone: phone,
                scale: scale,
                brightness: brightness,
              );
              await pumpMap(tester, mode);
              expect(tester.takeException(), isNull);

              final mapRect = tester.getRect(find.byType(MapSurface));
              final credit = tester.getRect(find.byType(MapCredit));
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
              expect(credit.bottom, lessThanOrEqualTo(mapRect.bottom));

              Rect cardOf(Finder content) => visibleRect(
                tester,
                find.ancestor(of: content, matching: find.byType(Card)).first,
              );
              final overlays = <String, Rect>{
                'banner': cardOf(find.text(offlineBannerText)),
                for (final (i, tip) in [
                  'Zoom in',
                  'Zoom out',
                  'Go to my location',
                ].indexed)
                  'button $i': visibleRect(tester, find.byTooltip(tip)),
              };
              for (final MapEntry(key: name, value: rect) in overlays.entries) {
                expect(rect.height, greaterThan(40), reason: '$name $rect');
              }

              final hasCard = mode == Mode.card;
              if (hasCard) {
                final card = cardOf(find.text(emptyMapMessage));
                expect(card.height, greaterThan(48), reason: '$card');
                overlays['card'] = card;
                // Its "Add a point" button is whole on screen.
                final addPoint = find.widgetWithText(
                  FilledButton,
                  addPointLabel,
                );
                expect(visibleRect(tester, addPoint), tester.getRect(addPoint));
              } else {
                expect(find.text(emptyMapTitle), findsNothing);
              }
              if (mode == Mode.finding) {
                final finding = visibleRect(
                  tester,
                  find.byKey(const ValueKey('finding-position')),
                );
                expect(finding.height, greaterThan(40), reason: '$finding');
                overlays['finding'] = finding;
              }

              if (mode.hasBar) {
                expect(addFab, findsNothing);
                // The bar sits under the map, so the credit ends above it,
                // and the crosshair is at the map's centre.
                final bar = tester.getRect(find.byType(CrosshairBar));
                expect(bar.top, greaterThanOrEqualTo(mapRect.bottom));
                expect(creditText.bottom, lessThanOrEqualTo(bar.top));
                if (mode == Mode.placing) {
                  expect(
                    tester.getCenter(
                      find.byKey(const ValueKey('map-crosshair')),
                    ),
                    mapRect.center,
                  );
                } else {
                  expect(
                    find.text(MoveTexts.prompt('Feeder 4')),
                    findsOneWidget,
                  );
                  // Its buttons are whole, above the navigation bar.
                  for (final label in [
                    CrosshairTexts.cancel,
                    MoveTexts.useMyLocation,
                  ]) {
                    final button = tester.getRect(find.text(label));
                    expect(bar.contains(button.topLeft), isTrue);
                    expect(bar.contains(button.bottomRight), isTrue);
                  }
                }
                final nav = tester.getRect(find.byType(NavigationBar));
                expect(bar.bottom, lessThanOrEqualTo(nav.top));
                overlays['crosshair bar'] = bar;
              } else {
                final fab = tester.getRect(addFab);
                expect(fab.height, greaterThanOrEqualTo(48));
                expect(mapRect.contains(fab.topLeft), isTrue);
                expect(mapRect.contains(fab.bottomRight), isTrue);
                overlays['Add'] = fab;
              }

              for (final MapEntry(key: name, value: rect) in overlays.entries) {
                expect(
                  overlaps(rect, creditText),
                  isFalse,
                  reason: '$name $rect covers the credit $creditText',
                );
                if (name != 'crosshair bar') {
                  expect(mapRect.contains(rect.topLeft), isTrue, reason: name);
                  expect(
                    mapRect.contains(rect.bottomRight),
                    isTrue,
                    reason: name,
                  );
                }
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
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.card);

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

  testWidgets(
    'S03-8 AC6 (D03-111): with no room for all of it at 2.0x text on a 320 dp '
    'phone, the card shows its button and scrolls back to its title',
    (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      await pumpMap(tester, Mode.card);

      final title = find.text(emptyMapTitle);
      final viewport = tester.getRect(
        find.ancestor(of: title, matching: find.byType(Scrollable)).first,
      );
      expect(tester.getRect(title).top, lessThan(viewport.top));
      await tester.dragFrom(viewport.center, const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(tester.getRect(title).top, greaterThanOrEqualTo(viewport.top));
    },
  );

  testWidgets(
    "S03-10 AC5: \"Move\"'s bar coming and going keeps the map's surface "
    '(and so its camera): it is never built afresh',
    (tester) async {
      await useLargeText(tester, phone: const Size(360, 740), scale: 1);
      await pumpMap(tester, Mode.moving);
      expect(find.byType(CrosshairBar), findsOneWidget);
      State surfaceState() => tester.state(
        find
            .descendant(
              of: find.byType(MapSurface),
              matching: find.byWidgetPredicate((w) => w is StatefulWidget),
            )
            .first,
      );
      final during = surfaceState();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(CrosshairBar), findsNothing);
      expect(surfaceState(), same(during));
      expect(addFab, findsOneWidget);
    },
  );

  testWidgets(
    'S03-9 AC4 (D03-111): the crosshair bar coming and going keeps the '
    "map's surface (and so its camera): it is never built afresh",
    (tester) async {
      await useLargeText(tester, phone: const Size(360, 740), scale: 1);
      await pumpMap(tester, Mode.feature);
      State surfaceState() => tester.state(
        find
            .descendant(
              of: find.byType(MapSurface),
              matching: find.byWidgetPredicate((w) => w is StatefulWidget),
            )
            .first,
      );
      final before = surfaceState();

      await openSheet(tester);
      await tester.tap(find.text(AddSheetTexts.pointAtCentre));
      await tester.pumpAndSettle();
      expect(find.byType(CrosshairBar), findsOneWidget);
      expect(surfaceState(), same(before));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(surfaceState(), same(before));
    },
  );

  for (final phone in phones) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('S03-9 AC1 (D03-111): at text scale $scale on a '
          '${phone.width.toInt()} x ${phone.height.toInt()} dp phone, "Add to '
          'the map" fits or scrolls: nothing overflows, and the tip scrolls into '
          'view', (tester) async {
        await useLargeText(tester, phone: phone, scale: scale);
        await pumpMap(tester, Mode.feature);
        await openSheet(tester);
        expect(tester.takeException(), isNull);

        final tip = find.text(AddSheetTexts.longPressTip);
        await tester.ensureVisible(tip);
        await tester.pumpAndSettle();
        final sheet = tester.getRect(find.byType(AddToMapSheet));
        expect(sheet.contains(tester.getRect(tip).center), isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
