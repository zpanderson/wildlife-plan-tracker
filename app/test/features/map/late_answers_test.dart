// S05-18 AC1, AC5 (D44) on the Map tab: a tool's run goes on through a
// point added or a drag while an answer is awaited, ends when the tool
// ends, and a write that lands after the property changed leaves a tool
// begun since untouched.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/location_service_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/crosshair.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart' show appBarText;

/// A location service whose answers wait for [answer].
class _HeldLocation implements LocationService {
  final _waiting = <Completer<LocationResult>>[];

  int get waiting => _waiting.length;

  void answer(LocationResult result) => _waiting.removeAt(0).complete(result);

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<LocationResult> currentPosition({Duration timeout = locationTimeout}) {
    final waiting = Completer<LocationResult>();
    _waiting.add(waiting);
    return waiting.future;
  }
}

/// A feature repository whose `setGeometry` waits for [gate] once [hold]
/// is called.
class _HeldGeometry extends MapFeatureRepository {
  _HeldGeometry(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  Completer<void>? gate;
  var writes = 0;

  void hold() => gate = Completer<void>();

  @override
  Future<StoredMapFeature> setGeometry(String id, String geometry) async {
    writes++;
    final waiting = gate;
    if (waiting != null) await waiting.future;
    return super.setGeometry(id, geometry);
  }
}

typedef _Ranches = ({
  FeatureTestApp map,
  Property hilltop,
  Property creek,
  String feeder,
  String creekFeeder,
  _HeldLocation location,
  _HeldGeometry features,
});

/// Hilltop Ranch (current, with Feeder 1) and Creek Place (with Creek
/// feeder) on the Map tab, with a held location service and held moves.
Future<_Ranches> _ranches(WidgetTester tester) async {
  final map = FeatureTestApp();
  final hilltop = await map.app.addProperty('Hilltop Ranch');
  final creek = await map.app.addProperty('Creek Place');
  await map.app.setLastProperty(hilltop.id);
  final feeder = await map.feeder(hilltop.id, 'Feeder 1', at: gp(30.0, -98.0));
  final creekFeeder = await map.feeder(
    creek.id,
    'Creek feeder',
    at: gp(30.2, -97.7),
  );
  final location = _HeldLocation();
  final features = _HeldGeometry(map.db, clock: map.app.clock);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(tiles: map.tiles, surface: map.surface),
        locationServiceProvider.overrideWithValue(location),
        mapFeatureRepositoryProvider.overrideWithValue(features),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  return (
    map: map,
    hilltop: hilltop,
    creek: creek,
    feeder: feeder.id,
    creekFeeder: creekFeeder.id,
    location: location,
    features: features,
  );
}

/// Opens feature [id]'s sheet and taps "Move".
Future<void> _startMove(
  WidgetTester tester,
  FeatureTestApp map,
  String id,
) async {
  map.surface.tapFeature(id);
  await _frames(tester);
  final move = find.descendant(
    of: find.byType(FeatureSheet),
    matching: find.text(FeatureSheetTexts.move),
  );
  await tester.ensureVisible(move);
  await _frames(tester);
  await tester.tap(move);
  await _frames(tester);
}

/// Frames for a second: a sheet opens or closes, while a progress
/// indicator (a position being found) keeps `pumpAndSettle` from settling.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder get _crosshairBar => find.byKey(const ValueKey('crosshair-bar'));

Finder _inCrosshairBar(String text) =>
    find.descendant(of: _crosshairBar, matching: find.text(text));

Finder _drawingBarButton(String label) => find.descendant(
  of: find.byKey(const ValueKey('drawing-bar')),
  matching: find.text(label),
);

/// The point being moved, as the map draws it, or null.
GeoPoint? _moving(FeatureTestApp map, String id) {
  for (final point in map.surface.scene.points) {
    if (point.featureId == id && point.draggable) return point.point;
  }
  return null;
}

void main() {
  group('S05-18 AC1: a tool\'s run on the Map tab', () {
    testWidgets('S05-18 AC1: a point added to a drawing while "Add my '
        'position" waits: the run goes on, and the fix is added after the '
        'tapped point', (tester) async {
      final r = await _ranches(tester);
      await tester.tap(find.widgetWithText(FloatingActionButton, addLabel));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AddToMapSheet),
          matching: find.text(AddSheetTexts.line),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(_drawingBarButton(DrawingTexts.addMyPosition));
      await tester.pump();
      expect(r.location.waiting, 1);
      r.map.surface.tap(gp(30.01, -98.01));
      await tester.pump();
      expect(r.map.surface.scene.sketch!.points, [gp(30.01, -98.01)]);

      r.location.answer(
        const LocationFound(
          latitude: 30.02,
          longitude: -98.02,
          accuracyMeters: 5,
        ),
      );
      await tester.pumpAndSettle();
      expect(r.map.surface.scene.sketch!.points, [
        gp(30.01, -98.01),
        gp(30.02, -98.02),
      ]);
    });

    testWidgets('S05-18 AC1: a drag of the point while "Use my location" '
        'waits: the move goes on, and the fix asks "Move Feeder 1 here?"', (
      tester,
    ) async {
      final r = await _ranches(tester);
      await _startMove(tester, r.map, r.feeder);
      await tester.tap(_inCrosshairBar(MoveTexts.useMyLocation));
      await tester.pump();
      expect(r.location.waiting, 1);
      r.map.surface.dragMarker(r.feeder, gp(30.001, -98.001));
      await tester.pump();
      expect(_moving(r.map, r.feeder), gp(30.001, -98.001));

      r.location.answer(
        const LocationFound(
          latitude: 30.003,
          longitude: -98.003,
          accuracyMeters: 5,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Move Feeder 1 here?'), findsOneWidget);
      expect(find.text('30.00300, -98.00300'), findsOneWidget);
    });

    testWidgets('S05-18 AC1: a fix for a move that was canceled is dropped, '
        'even when a move of the same point has begun since: the run ended '
        'with the first move', (tester) async {
      final r = await _ranches(tester);
      await _startMove(tester, r.map, r.feeder);
      await tester.tap(_inCrosshairBar(MoveTexts.useMyLocation));
      await tester.pump();
      expect(r.location.waiting, 1);
      await tester.tap(_inCrosshairBar(CrosshairTexts.cancel));
      await _frames(tester);
      expect(_crosshairBar, findsNothing);

      await _startMove(tester, r.map, r.feeder);
      expect(_inCrosshairBar(MoveTexts.prompt('Feeder 1')), findsOneWidget);
      r.location.answer(
        const LocationFound(
          latitude: 30.003,
          longitude: -98.003,
          accuracyMeters: 5,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MovePointDialog), findsNothing);
      expect(_inCrosshairBar(MoveTexts.prompt('Feeder 1')), findsOneWidget);
      expect(_moving(r.map, r.feeder), gp(30.0, -98.0), reason: 'not moved');
    });

    testWidgets('S05-18 AC1 (review R4): "Go to my location" answered after '
        'another property became current neither shows the position nor '
        "moves Creek Place's camera", (tester) async {
      final r = await _ranches(tester);
      await tester.tap(find.byTooltip('Go to my location'));
      await tester.pump();
      expect(r.location.waiting, 1);

      await r.map.app.setLastProperty(r.creek.id);
      await _frames(tester);
      expect(appBarText('Creek Place'), findsOneWidget);
      final moves = r.map.surface.camera!.moves.length;

      r.location.answer(
        const LocationFound(
          latitude: 30.5,
          longitude: -98.5,
          accuracyMeters: 5,
        ),
      );
      await tester.pumpAndSettle();
      expect(r.map.surface.scene.myLocation, isNull);
      expect(r.map.surface.camera!.moves, hasLength(moves));
    });
  });

  group('S05-18 AC5: "Move"\'s write after the property changed', () {
    testWidgets('S05-18 AC5: "Move" confirmed with its write in flight; '
        'Creek Place becomes current and a move of Creek feeder begins; when '
        'the write lands, the new move goes on untouched', (tester) async {
      final r = await _ranches(tester);
      await _startMove(tester, r.map, r.feeder);
      r.map.surface.dragMarker(r.feeder, gp(30.001, -98.001));
      r.map.surface.endMarkerDrag(r.feeder);
      await tester.pumpAndSettle();
      expect(find.text('Move Feeder 1 here?'), findsOneWidget);
      r.features.hold();
      await tester.tap(
        find.descendant(
          of: find.byType(MovePointDialog),
          matching: find.text(MoveTexts.move),
        ),
      );
      await tester.pumpAndSettle();
      expect(r.features.writes, 1, reason: 'the write waits');

      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(_crosshairBar, findsNothing, reason: 'the move ended with it');

      await _startMove(tester, r.map, r.creekFeeder);
      r.map.surface.dragMarker(r.creekFeeder, gp(30.201, -97.701));
      await tester.pump();
      expect(_inCrosshairBar(MoveTexts.prompt('Creek feeder')), findsOneWidget);

      r.features.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        _inCrosshairBar(MoveTexts.prompt('Creek feeder')),
        findsOneWidget,
        reason: 'the new move goes on',
      );
      expect(_moving(r.map, r.creekFeeder), gp(30.201, -97.701));
      // Feeder 1's move was saved, on Hilltop Ranch.
      expect(
        (await r.map.row(r.feeder)).geometry,
        '{"type":"Point","coordinates":[-98.001,30.001]}',
      );
      expect(
        (await r.map.row(r.creekFeeder)).geometry,
        '{"type":"Point","coordinates":[-97.7,30.2]}',
      );
    });
  });
}
