// S05-26 AC2 to AC5: "Show property" on a property's map (O59). The button
// under "Go to my location" (AC2), shown only with a boundary, a placed
// point or an address's point (AC3), on a past year and on a date (AC4),
// and while a tool runs or a position is being found (AC5). With the fake
// surface; today is Nov 28, 2026. Made-up places.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';
import 'package:wildlife_plan_tracker/features/map/overview_sheet.dart';

import '../../support/discard_helpers.dart' show toolDiscardDialog;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/year_map_helpers.dart';

Finder get showPropertyButton => find.byTooltip(showPropertyLabel);
Finder get goToMyLocation => find.byTooltip('Go to my location');

/// The `IconButton` of the map button with [tooltip].
Finder mapButton(String tooltip) => find.ancestor(
  of: find.byTooltip(tooltip),
  matching: find.byType(IconButton),
);

/// The property's placed point and its address's point, inside
/// [rectangle], and a place far from both.
final placed = gp(30.004, -97.996);
final address = gp(30.006, -97.994);
final elsewhere = gp(30.5, -98.5);

/// Pans and zooms the camera far from the property, as the user's drag
/// and pinch do.
void panAway(FakeMapSurface surface) =>
    surface.camera!.apply(CenterOn(elsewhere, 9));

/// Gives [property] a made-up address and its point.
Future<Property> withAddressPoint(
  FeatureTestApp f,
  Property property, [
  GeoPoint? point,
]) async => f.app.properties.update(
  property.id,
  PropertyFields.of((await f.app.properties.getById(property.id))!).copyWith(
    addressStreet: '100 Sample Lane',
    addressCity: 'Sampleton',
    addressState: 'TX',
    addressZip: '79999',
    addressPoint: point ?? address,
  ),
);

/// The Map tab open on "Home Ranch", after [setUp] has stored what the
/// test needs.
Future<(FeatureTestApp, Property)> openMapWith(
  WidgetTester tester, [
  Future<void> Function(FeatureTestApp f, Property property)? setUp,
]) async {
  final f = FeatureTestApp();
  final property = await f.property('Home Ranch');
  await setUp?.call(f, property);
  await f.pump(tester);
  await openMapTab(tester);
  return (f, property);
}

/// Taps "Show property" and returns the camera's new moves.
Future<List<CameraMove>> tapShowProperty(
  WidgetTester tester,
  FakeMapSurface surface,
) async {
  final before = surface.camera!.moves.length;
  await tester.tap(showPropertyButton);
  await tester.pumpAndSettle();
  return surface.camera!.moves.sublist(before);
}

/// What is stored that the map could write: the properties, the boundary
/// rows, the features and their places, this phone's settings (the map's
/// filter) and the change log.
Future<List<String>> storedRows(AppDatabase db) async => [
  for (final table in [
    'properties',
    'property_boundaries',
    'map_features',
    'map_feature_placements',
    'local_settings',
    'changes',
  ])
    for (final row
        in await db.customSelect('SELECT * FROM $table ORDER BY id').get())
      '$table ${row.data}',
];

/// The map's buttons' tooltips, in the order they are laid out.
List<String> mapButtonTips(WidgetTester tester) => [
  for (final button in tester.widgetList<IconButton>(
    find.descendant(
      of: find.byKey(const ValueKey('map-overlays')),
      matching: find.byType(IconButton),
    ),
  ))
    button.tooltip!,
];

/// A location service whose answer waits for [answer].
class PendingLocation implements LocationService {
  final answer = Completer<LocationResult>();

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<LocationResult> currentPosition({
    Duration timeout = locationTimeout,
  }) => answer.future;
}

/// The five tools of AC5, each with work not yet saved.
enum Tool {
  drawing('a drawing with points', 'drawing-bar'),
  boundary("the boundary's drawing", 'drawing-bar'),
  move('a "Move" whose point has moved', 'crosshair-bar'),
  shape('a changed shape edit', 'shape-edit-bar'),
  center('"Point at the center of the map"', null);

  const Tool(this.label, this.barKey);
  final String label;

  /// The key of the tool's bar; null for the crosshair's own bar, found
  /// by its type.
  final String? barKey;
}

void main() {
  group('S05-26 AC2: the button, and one move to the target', () {
    for (final brightness in Brightness.values) {
      testWidgets('S05-26 AC2: right under "Go to my location", styled like '
          'it (48 dp each way, the same colors), tooltip "Show property" '
          '(${brightness.name})', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await openMapWith(
          tester,
          (f, p) => f.app.properties.setMapPoint(p.id, placed),
        );

        expect(showPropertyButton, findsOneWidget);
        expect(mapButtonTips(tester), [
          'Zoom in',
          'Zoom out',
          'Go to my location',
          showPropertyLabel,
        ]);
        final go = tester.getRect(mapButton('Go to my location'));
        final show = tester.getRect(mapButton(showPropertyLabel));
        expect(show.size, const Size(48, 48));
        expect(go.size, const Size(48, 48));
        // The filled shape itself, not only its tap target, is 48 dp each
        // way (mapButtonStyle).
        Size shape(String tip) => tester.getSize(
          find
              .descendant(of: mapButton(tip), matching: find.byType(Material))
              .first,
        );
        expect(shape(showPropertyLabel), const Size(48, 48));
        expect(shape('Go to my location'), const Size(48, 48));
        // Under it in the column, 8 dp apart, as the other buttons are.
        expect(show.left, go.left);
        expect(show.top, go.bottom + 8);
        // Filled, as "Go to my location" is.
        Color? fill(String tip) => tester
            .widget<Material>(
              find
                  .descendant(
                    of: mapButton(tip),
                    matching: find.byType(Material),
                  )
                  .first,
            )
            .color;
        expect(fill(showPropertyLabel), isNotNull);
        expect(fill(showPropertyLabel), fill('Go to my location'));
        expect(
          tester
              .widget<Icon>(
                find.descendant(
                  of: mapButton(showPropertyLabel),
                  matching: find.byType(Icon),
                ),
              )
              .icon,
          isNot(Icons.my_location),
        );
      });
    }

    testWidgets('S05-26 AC2: a screen reader reads "Show property", and the '
        'tap-target and labeled-tap-target guidelines pass', (tester) async {
      final semantics = tester.ensureSemantics();
      await openMapWith(
        tester,
        (f, p) => f.app.properties.setMapPoint(p.id, placed),
      );
      final data = tester.getSemantics(showPropertyButton).getSemanticsData();
      expect(
        [data.label, data.tooltip],
        contains(showPropertyLabel),
        reason: '$data',
      );
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantics.dispose();
    });

    testWidgets('S05-26 AC2: with a boundary, after a pan and zoom, one move: '
        "the boundary's fit", (tester) async {
      final (f, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setMapPoint(p.id, placed);
        await f.app.properties.setBoundary(p.id, rectangle);
      });
      panAway(f.surface);
      expect(f.surface.camera!.center, elsewhere);

      expect(await tapShowProperty(tester, f.surface), [
        FitToBounds(boundsOf(rectangle)),
      ]);
      // As the map's start fits it.
      expect(f.surface.camera!.moves.first, FitToBounds(boundsOf(rectangle)));
      expect(f.surface.scene.properties, isEmpty);
    });

    testWidgets('S05-26 AC2: with a placed point, after a pan and zoom, one '
        'move: the point at zoom 15, with the marker there', (tester) async {
      final (f, property) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.app.properties.setMapPoint(p.id, placed);
        // A feature, whose fit the button doesn't use (AC1).
        await f.feeder(p.id, 'Feeder 4', at: gp(30.2, -98.2));
      });
      panAway(f.surface);

      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(placed, propertyZoom),
      ]);
      expect(propertyZoom, 15);
      expect(f.surface.camera!.center, placed);
      final marker = f.surface.scene.properties.single;
      expect(marker.propertyId, property.id);
      expect(marker.point, placed);
      expect(marker.approximate, isFalse);
    });

    testWidgets("S05-26 AC2: with only an address's point, after a pan and "
        'zoom, one move: the point at zoom 15, with the marker there', (
      tester,
    ) async {
      final (f, _) = await openMapWith(
        tester,
        (f, p) => withAddressPoint(f, p),
      );
      panAway(f.surface);

      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(address, propertyZoom),
      ]);
      final marker = f.surface.scene.properties.single;
      expect(marker.point, address);
      expect(marker.approximate, isTrue);
    });

    testWidgets('S05-26 AC2: each tap is one move, and the map takes no '
        'move of its own after it', (tester) async {
      final (f, _) = await openMapWith(
        tester,
        (f, p) => f.app.properties.setBoundary(p.id, rectangle),
      );
      for (var i = 0; i < 2; i++) {
        panAway(f.surface);
        expect(await tapShowProperty(tester, f.surface), hasLength(1));
      }
      final moves = f.surface.camera!.moves.length;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(f.surface.camera!.moves, hasLength(moves));
    });

    testWidgets('S05-26 AC2 (D46): the camera moves on the tap itself, not '
        'from a later frame', (tester) async {
      final (f, _) = await openMapWith(
        tester,
        (f, p) => f.app.properties.setBoundary(p.id, rectangle),
      );
      panAway(f.surface);
      final moves = f.surface.camera!.moves.length;
      await tester.tap(showPropertyButton);
      // No frame yet.
      expect(f.surface.camera!.moves, hasLength(moves + 1));
      expect(f.surface.camera!.moves.last, FitToBounds(boundsOf(rectangle)));
      await tester.pumpAndSettle();
      expect(f.surface.camera!.moves, hasLength(moves + 1));
    });
  });

  group('S05-26 AC3: shown only with something to show', () {
    testWidgets('S05-26 AC3: with none of the three, no button; the other '
        'buttons are as today', (tester) async {
      await openMapWith(tester);
      expect(find.text(emptyMapTitle), findsOneWidget);
      expect(showPropertyButton, findsNothing);
      expect(mapButtonTips(tester), [
        'Zoom in',
        'Zoom out',
        'Go to my location',
      ]);
      final go = tester.widget<IconButton>(mapButton('Go to my location'));
      expect(go.onPressed, isNotNull);
    });

    testWidgets('S05-26 AC3: with features but none of the three, no '
        'button', (tester) async {
      final (f, _) = await openMapWith(tester, (f, p) async {
        await f.feeder(p.id, 'Feeder 4', at: gp(30.005, -97.995));
        await f.add(p.id, 'Food plot 2', rectangle);
      });
      expect(f.surface.scene.featureIds, hasLength(2));
      expect(showPropertyButton, findsNothing);
      expect(mapButtonTips(tester), [
        'Zoom in',
        'Zoom out',
        'Go to my location',
      ]);
    });

    testWidgets('S05-26 AC3: the button shows when a point is placed and '
        'goes when it is removed', (tester) async {
      final (f, p) = await openMapWith(tester);
      expect(showPropertyButton, findsNothing);
      await f.app.properties.setMapPoint(p.id, placed);
      await tester.pumpAndSettle();
      expect(showPropertyButton, findsOneWidget);
      await f.app.properties.clearMapPoint(p.id);
      await tester.pumpAndSettle();
      expect(showPropertyButton, findsNothing);
    });

    testWidgets('S05-26 AC3: the button shows when a boundary is drawn, and '
        'stays while a point is left; it goes with the last of them', (
      tester,
    ) async {
      final (f, p) = await openMapWith(tester);
      await f.app.properties.setBoundary(p.id, rectangle);
      await tester.pumpAndSettle();
      expect(showPropertyButton, findsOneWidget);
      await f.app.properties.setMapPoint(p.id, placed);
      await withAddressPoint(f, p);
      await tester.pumpAndSettle();

      await f.app.properties.clearBoundary(p.id);
      await tester.pumpAndSettle();
      expect(showPropertyButton, findsOneWidget);
      panAway(f.surface);
      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(placed, propertyZoom),
      ]);

      await f.app.properties.clearMapPoint(p.id);
      await tester.pumpAndSettle();
      expect(showPropertyButton, findsOneWidget);
      panAway(f.surface);
      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(address, propertyZoom),
      ]);

      await f.app.properties.clearAddressPoint(p.id);
      await tester.pumpAndSettle();
      expect(showPropertyButton, findsNothing);
      expect(mapButtonTips(tester), [
        'Zoom in',
        'Zoom out',
        'Go to my location',
      ]);
    });

    testWidgets('S05-26 AC3: a boundary drawn on the map shows the button', (
      tester,
    ) async {
      final (f, _) = await openMapWith(tester);
      await tester.tap(find.text(drawBoundaryLabel));
      await tester.pumpAndSettle();
      for (final point in rectangle.parts.single.outer) {
        f.surface.tap(point);
        await tester.pump();
      }
      await tester.tap(find.text(DrawingTexts.finish));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(BoundaryFinishSheet),
          matching: find.text(BoundaryTexts.save),
        ),
      );
      await tester.pumpAndSettle();
      // The acreage offer, if any, is declined.
      if (find.text(BoundaryTexts.notNow).evaluate().isNotEmpty) {
        await tester.tap(find.text(BoundaryTexts.notNow));
        await tester.pumpAndSettle();
      }
      expect(find.byType(AlertDialog), findsNothing);
      expect(f.surface.scene.boundary, isNotEmpty);
      expect(showPropertyButton, findsOneWidget);
    });
  });

  group('S05-26 AC4: a past year and a date', () {
    testWidgets("S05-26 AC4: on 2023, the boundary that year's map draws; "
        'the view, its card and the saved filter stay, and nothing is '
        'saved', (tester) async {
      final ranch = await YearRanch.make(boundary: true);
      final filter = MapFilter(year: 2023);
      await ranch.saveFilter(filter);
      await ranch.open(tester);
      expect(yearCard, findsOneWidget);
      expect(ranch.boundaryDrawn, boundaryBefore.parts.single.outer);
      final drawn = ranch.drawn;
      final stored = await storedRows(ranch.map.db);
      panAway(ranch.map.surface);

      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryBefore)),
      ]);
      expect(yearCard, findsOneWidget);
      expect(ranch.drawn, drawn);
      expect(ranch.boundaryDrawn, boundaryBefore.parts.single.outer);
      expect(await ranch.storedFilter(), filter);
      expect(await storedRows(ranch.map.db), stored);
    });

    testWidgets("S05-26 AC4: on a year before the boundary was drawn, today's "
        'boundary', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.rawBoundaryRow(
        'b-now',
        ranch.property.id,
        from: '2024-01-01',
        outline: toGeoJson(boundaryNow),
      );
      await ranch.map.db.customStatement(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        [toGeoJson(boundaryNow), ranch.property.id],
      );
      await ranch.map.app.properties.setMapPoint(ranch.property.id, placed);
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      expect(yearCard, findsOneWidget);
      expect(ranch.boundaryDrawn, isNull);
      final stored = await storedRows(ranch.map.db);
      panAway(ranch.map.surface);

      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryNow)),
      ]);
      expect(yearCard, findsOneWidget);
      expect(ranch.boundaryDrawn, isNull);
      expect(await storedRows(ranch.map.db), stored);
    });

    testWidgets('S05-26 AC4: on a past year with no boundary in any year, '
        'the placed point', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.app.properties.setMapPoint(ranch.property.id, placed);
      await ranch.saveFilter(MapFilter(year: 2023));
      await ranch.open(tester);
      expect(yearCard, findsOneWidget);
      panAway(ranch.map.surface);

      expect(await tapShowProperty(tester, ranch.map.surface), [
        CenterOn(placed, propertyZoom),
      ]);
      expect(yearCard, findsOneWidget);
    });

    testWidgets("S05-26 AC4: on a date, the boundary that day's map draws; "
        'the visit, its card and the saved filter stay, and nothing is '
        'saved', (tester) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.open(tester);
      await goTo(
        tester,
        AppRoutes.mapFeature(
          ranch.property.id,
          ranch.f1,
          on: DateTime.utc(2023, 2, 3),
        ),
      );
      final visitCard = find.byKey(const ValueKey('map-visit-card'));
      expect(visitCard, findsOneWidget);
      await closeFeatureSheet(tester);
      expect(ranch.boundaryDrawn, boundaryBefore.parts.single.outer);
      expect(ranch.pointOf(ranch.f1), feeder1Before);
      final filter = await ranch.storedFilter();
      final stored = await storedRows(ranch.map.db);
      panAway(ranch.map.surface);

      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryBefore)),
      ]);
      expect(visitCard, findsOneWidget);
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Feb 3, 2023'),
        ),
        findsOneWidget,
      );
      expect(ranch.pointOf(ranch.f1), feeder1Before);
      expect(ranch.boundaryDrawn, boundaryBefore.parts.single.outer);
      expect(await ranch.storedFilter(), filter);
      expect(await storedRows(ranch.map.db), stored);
    });
  });

  group('S05-26 AC5: while a tool runs, only the camera moves', () {
    /// Home Ranch with a placed point, Feeder 4 and Food plot 2, and no
    /// boundary, so every tool of AC5 can run.
    Future<(FeatureTestApp, String, String)> ranch(WidgetTester tester) async {
      late String feeder;
      late String plot;
      final (f, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setMapPoint(p.id, placed);
        feeder = (await f.feeder(
          p.id,
          'Feeder 4',
          at: gp(30.005, -97.995),
        )).info.id;
        plot = (await f.add(
          p.id,
          'Food plot 2',
          rectangle,
          activity: Activity.supplementalFood,
        )).info.id;
      });
      return (f, feeder, plot);
    }

    Future<void> chooseInAddSheet(WidgetTester tester, String label) async {
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      final row = find.descendant(
        of: find.byType(AddToMapSheet),
        matching: find.text(label),
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    Future<void> sheetButton(
      WidgetTester tester,
      FeatureTestApp f,
      String id,
      String label,
    ) async {
      f.surface.tapFeature(id);
      await tester.pumpAndSettle();
      final button = find.descendant(
        of: find.byType(FeatureSheet),
        matching: find.text(label),
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    final drawnAt = gp(30.002, -97.998);
    final movedTo = gp(30.007, -97.993);
    final vertexTo = gp(30.02, -97.97);

    for (final tool in Tool.values) {
      testWidgets('S05-26 AC5: with ${tool.label}, the camera moves to the '
          'point; the tool goes on with its work and its bar, nothing is '
          'asked and nothing is written', (tester) async {
        final (f, feeder, plot) = await ranch(tester);
        switch (tool) {
          case Tool.drawing:
            await chooseInAddSheet(tester, AddSheetTexts.line);
            f.surface.tap(drawnAt);
          case Tool.boundary:
            await chooseInAddSheet(tester, AddSheetTexts.boundary);
            f.surface.tap(drawnAt);
          case Tool.move:
            await sheetButton(tester, f, feeder, FeatureSheetTexts.move);
            f.surface.dragMarker(feeder, movedTo);
          case Tool.shape:
            await sheetButton(tester, f, plot, FeatureSheetTexts.editShape);
            f.surface.dragVertex(plot, 2, [vertexTo]);
          case Tool.center:
            await chooseInAddSheet(tester, AddSheetTexts.pointAtCenter);
        }
        await tester.pumpAndSettle();
        final bar = switch (tool.barKey) {
          final key? => find.byKey(ValueKey(key)),
          null => find.byType(CrosshairBar),
        };
        expect(bar, findsOneWidget);
        expect(addFab, findsNothing);
        void expectWorkKept() {
          final scene = f.surface.scene;
          switch (tool) {
            case Tool.drawing || Tool.boundary:
              expect(scene.sketch!.points, [drawnAt]);
            case Tool.move:
              expect(
                scene.points.singleWhere((p) => p.featureId == feeder).point,
                movedTo,
              );
            case Tool.shape:
              expect(scene.handles.map((h) => h.point), contains(vertexTo));
            case Tool.center:
              expect(
                find.byKey(const ValueKey('map-crosshair')),
                findsOneWidget,
              );
          }
        }

        expectWorkKept();
        final stored = await storedRows(f.db);
        panAway(f.surface);

        expect(await tapShowProperty(tester, f.surface), [
          CenterOn(placed, propertyZoom),
        ]);
        expect(toolDiscardDialog, findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(bar, findsOneWidget);
        expectWorkKept();
        expect(await storedRows(f.db), stored);
        if (tool == Tool.center) {
          // The tool goes on: its point goes where the map's center now is.
          await tester.tap(find.text(CrosshairTexts.placePoint));
          await tester.pumpAndSettle();
          expect(find.byType(CrosshairBar), findsNothing);
        }
      });
    }

    testWidgets('S05-26 AC5: while "Go to my location" finds a position, the '
        'button is off and a tap moves nothing; it is on again after', (
      tester,
    ) async {
      final f = FeatureTestApp();
      final property = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(property.id, placed);
      final location = PendingLocation();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            ...mapOverrides(tiles: f.tiles, surface: f.surface),
            locationServiceProvider.overrideWithValue(location),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      bool on() =>
          tester.widget<IconButton>(mapButton(showPropertyLabel)).onPressed !=
          null;
      expect(on(), isTrue);

      await tester.tap(goToMyLocation);
      // The spinner never settles while the answer waits.
      await tester.pump();
      expect(on(), isFalse);
      expect(
        tester.widget<IconButton>(mapButton('Go to my location')).onPressed,
        isNull,
      );
      final moves = f.surface.camera!.moves.length;
      await tester.tap(showPropertyButton, warnIfMissed: false);
      await tester.pump();
      expect(f.surface.camera!.moves, hasLength(moves));

      location.answer.complete(const LocationTimedOut());
      await tester.pumpAndSettle();
      expect(on(), isTrue);
      panAway(f.surface);
      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(placed, propertyZoom),
      ]);
    });

    testWidgets('S05-26 AC5: while "Point at my location" finds a position, '
        'the button is off', (tester) async {
      final f = FeatureTestApp();
      final property = await f.property('Home Ranch');
      await f.app.properties.setMapPoint(property.id, placed);
      final location = PendingLocation();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...f.app.overrides,
            ...mapOverrides(tiles: f.tiles, surface: f.surface),
            locationServiceProvider.overrideWithValue(location),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      final row = find.text(AddSheetTexts.pointAtMyLocation);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(findingPositionText), findsOneWidget);
      expect(
        tester.widget<IconButton>(mapButton(showPropertyLabel)).onPressed,
        isNull,
      );

      location.answer.complete(const LocationTimedOut());
      await tester.pumpAndSettle();
      expect(
        tester.widget<IconButton>(mapButton(showPropertyLabel)).onPressed,
        isNotNull,
      );
    });
  });

  group('QA S05-26 (round 16)', () {
    /// A shape the app's readers can't read, as JSON (the columns' check
    /// keeps them JSON).
    const unreadable = '{"type":"GeometryCollection","geometries":[]}';

    testWidgets('QA S05-26 AC1, AC3, AC4 (round 16): a boundary that ended '
        '("No boundary from" Jan 1, 2024) with no point: no button on '
        "today's map or on 2024's; on 2023's, that year's outline; once a "
        "point is placed, today's map centers on it and 2023 keeps its "
        'outline', (tester) async {
      final ranch = await YearRanch.make();
      final id = ranch.property.id;
      await ranch.map.rawBoundaryRow(
        'b-before',
        id,
        outline: toGeoJson(boundaryBefore),
      );
      await ranch.map.rawBoundaryRow('b-gone', id, from: '2024-01-01');
      await ranch.open(tester);
      expect(ranch.boundaryDrawn, isNull);
      expect(find.text(emptyMapTitle), findsNothing);
      expect(showPropertyButton, findsNothing);
      expect(mapButtonTips(tester), [
        'Zoom in',
        'Zoom out',
        'Go to my location',
      ]);

      await ranch.saveFilter(MapFilter(year: 2024));
      await tester.pumpAndSettle();
      expect(yearCard, findsOneWidget);
      expect(ranch.boundaryDrawn, isNull);
      expect(showPropertyButton, findsNothing);

      await ranch.saveFilter(MapFilter(year: 2023));
      await tester.pumpAndSettle();
      expect(ranch.boundaryDrawn, boundaryBefore.parts.single.outer);
      panAway(ranch.map.surface);
      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryBefore)),
      ]);

      await ranch.map.app.properties.setMapPoint(id, placed);
      await tester.pumpAndSettle();
      panAway(ranch.map.surface);
      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryBefore)),
      ]);

      await ranch.saveFilter(MapFilter());
      await tester.pumpAndSettle();
      expect(yearCard, findsNothing);
      panAway(ranch.map.surface);
      expect(await tapShowProperty(tester, ranch.map.surface), [
        CenterOn(placed, propertyZoom),
      ]);
    });

    testWidgets('QA S05-26 AC4 (round 16): on 2024, the year the boundary '
        "changed on Jan 1, that year's outline (today's), and on 2023 the "
        'one before', (tester) async {
      final ranch = await YearRanch.make(boundary: true);
      await ranch.saveFilter(MapFilter(year: 2024));
      await ranch.open(tester);
      expect(ranch.boundaryDrawn, boundaryNow.parts.single.outer);
      panAway(ranch.map.surface);
      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryNow)),
      ]);

      await ranch.saveFilter(MapFilter(year: 2023));
      await tester.pumpAndSettle();
      panAway(ranch.map.surface);
      expect(await tapShowProperty(tester, ranch.map.surface), [
        FitToBounds(boundsOf(boundaryBefore)),
      ]);
    });

    testWidgets('QA S05-26 AC1 (round 16, D16): a placed point this version '
        "can't read, with an address's point, shows no button and no "
        'marker', (tester) async {
      final (f, _) = await openMapWith(tester, (f, p) async {
        await withAddressPoint(f, p);
        await f.db.customStatement(
          'UPDATE properties SET map_point = ? WHERE id = ?',
          [unreadable, p.id],
        );
      });
      expect(f.surface.scene.properties, isEmpty);
      expect(showPropertyButton, findsNothing);
    });

    testWidgets('QA S05-26 AC1 (round 16, D16): a boundary this version '
        "can't read, with a placed point, centers on the point", (
      tester,
    ) async {
      final (f, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setMapPoint(p.id, placed);
        await f.db.customStatement(
          'UPDATE properties SET boundary = ? WHERE id = ?',
          [unreadable, p.id],
        );
      });
      expect(f.surface.scene.boundary, isEmpty);
      panAway(f.surface);
      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(placed, propertyZoom),
      ]);
    });

    testWidgets('QA S05-26 AC7 (round 16): after a change of property the '
        'button shows the new one; the overview has no "Show property"', (
      tester,
    ) async {
      final placedB = gp(30.3, -98.3);
      final (f, _) = await openMapWith(tester, (f, p) async {
        await f.app.properties.setBoundary(p.id, rectangle);
        final b = await f.app.addProperty('Bar B');
        await f.app.properties.setMapPoint(b.id, placedB);
      });
      panAway(f.surface);
      expect(await tapShowProperty(tester, f.surface), [
        FitToBounds(boundsOf(rectangle)),
      ]);

      final title = find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(PropertyTitle),
      );
      await tester.tap(title);
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(of: find.text('Bar B'), matching: find.byType(ListTile)),
      );
      await tester.pumpAndSettle();
      panAway(f.surface);
      expect(await tapShowProperty(tester, f.surface), [
        CenterOn(placedB, propertyZoom),
      ]);

      await tester.tap(title);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('switcher-all-properties')));
      await tester.pumpAndSettle();
      expect(find.byType(OverviewMap), findsOneWidget);
      expect(showPropertyButton, findsNothing);
      expect(find.byTooltip(OverviewTexts.showAll), findsOneWidget);
    });
  });
}

/// The map's "Add" button.
Finder get addFab => find.widgetWithText(FloatingActionButton, addLabel);
