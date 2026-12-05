// QA round 27, D04-14's retest around `_openBoundary`: Hilltop Ranch's
// boundary sheet open on the Map tab when Creek Place becomes current
// (S04-5's route, as `setLastProperty` does it):
// - before "Edit shape" is tapped: the sheet closes with no result and no
//   edit opens (the id kept before the sheet);
// - during "Delete boundary"'s write (the `deleted` branch the developer
//   left without a property check): the write goes on for Hilltop Ranch,
//   the sheet closes with no result, and Creek Place's map neither edits
//   nor moves its camera when the write ends after the sheet has gone;
//   when it ends while the sheet is still closing, the sheet's
//   `Navigator.of(context).pop` pops the Map tab's last page (D04-17,
//   skipped).
// Fixed on 2026-12-05 (D04-17, in S04-48 and S04-49's batch): the D04-17
// test is unskipped, and twins for the feature sheet's "Delete" and its
// close for a feature deleted elsewhere were added. `_ranches` takes
// [extra] overrides for them.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart' show appBarText;
import 'boundary_test.dart'
    show boundaryArea, dialogButton, openBoundary, stored, tapSheet;
import 'draw_shapes_test.dart' show editBar;
import 'feature_sheet_test.dart' show openFeature, tapSheetButton;
import 'shape_edit_round24_qa_test.dart' show frames;

/// A property repository whose next `clearBoundary` waits for [clearGate]
/// once [holdClear] is called.
class _HeldClear extends PropertyRepository {
  _HeldClear(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  Completer<void>? clearGate;
  var clears = 0;

  void holdClear() => clearGate = Completer<void>();

  @override
  Future<Property> clearBoundary(String propertyId) async {
    clears++;
    final gate = clearGate;
    if (gate != null) await gate.future;
    return super.clearBoundary(propertyId);
  }
}

/// A feature service whose next `softDelete` waits for [deleteGate] once
/// [holdDelete] is called (D04-17's twin for the feature sheet).
class _HeldDelete extends FeatureService {
  _HeldDelete(FeatureTestApp map)
    : super(
        db: map.db,
        features: map.features,
        photos: PhotoRepository(
          map.db,
          clock: map.app.clock,
          currentUserId: () async => 'local:test-user',
        ),
      );

  Completer<void>? deleteGate;
  var deletes = 0;

  void holdDelete() => deleteGate = Completer<void>();

  @override
  Future<DateTime?> softDelete(String featureId) async {
    deletes++;
    final gate = deleteGate;
    if (gate != null) await gate.future;
    return super.softDelete(featureId);
  }
}

/// Hilltop Ranch (current, a boundary and a feeder) and Creek Place (no
/// boundary) on the Map tab, with [_HeldClear] and any [extra] overrides.
Future<(FeatureTestApp, Property, Property, _HeldClear)> _ranches(
  WidgetTester tester, {
  List<Override> Function(FeatureTestApp map)? extra,
}) async {
  final map = FeatureTestApp();
  final hilltop = await map.app.addProperty('Hilltop Ranch', totalAcres: 264.3);
  final creek = await map.app.addProperty('Creek Place', totalAcres: 100);
  await map.app.setLastProperty(hilltop.id);
  await map.feeder(hilltop.id, 'Feeder 1', at: gp(30.005, -97.995));
  await map.feeder(creek.id, 'Creek feeder', at: gp(30.2, -97.7));
  await map.db.customStatement(
    'UPDATE properties SET boundary = ? WHERE id = ?',
    [toGeoJson(boundaryArea), hilltop.id],
  );
  final properties = _HeldClear(map.db, clock: map.app.clock);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(
          tiles: map.tiles,
          surface: map.surface,
          location: map.location,
        ),
        propertyRepositoryProvider.overrideWithValue(properties),
        ...?extra?.call(map),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  return (map, hilltop, creek, properties);
}

void main() {
  group('QA D04-14 retest (round 27): the boundary sheet when another '
      'property becomes current', () {
    testWidgets('QA D04-14: Creek Place becomes current while Hilltop '
        'Ranch\'s boundary sheet is open: the sheet closes with no result '
        'and no edit opens on Creek Place\'s map', (tester) async {
      final (map, _, creek, _) = await _ranches(tester);
      await openBoundary(tester, map);
      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.byType(BoundarySheet), findsNothing);
      expect(editBar, findsNothing);
      expect((await stored(map, creek.id)).boundary, isNull);
    });

    testWidgets('QA D04-14 (the deleted branch): Creek Place becomes current '
        'during "Delete boundary"\'s write, which ends after the sheet has '
        'gone: Hilltop\'s boundary is deleted, and Creek Place\'s map shows '
        'no edit and keeps its camera', (tester) async {
      final (map, hilltop, creek, properties) = await _ranches(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, 'Delete boundary');
      properties.holdClear();
      await tester.tap(dialogButton('Delete'));
      await frames(tester);
      expect(properties.clears, 1, reason: 'the write waits');

      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.byType(BoundarySheet), findsNothing);
      final moves = map.surface.camera!.moves.length;

      properties.clearGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
      expect(map.surface.camera!.moves, hasLength(moves), reason: 'no refit');
      expect((await stored(map, hilltop.id)).boundary, isNull);
      expect((await stored(map, creek.id)).boundary, isNull);
    });

    testWidgets('QA D04-14 (the deleted branch): the same, with the write '
        'ending while the sheet is still closing: no exception, the Map tab '
        'stays on Creek Place\'s map, and no edit opens', (tester) async {
      final (map, hilltop, creek, properties) = await _ranches(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, 'Delete boundary');
      properties.holdClear();
      await tester.tap(dialogButton('Delete'));
      await frames(tester);
      expect(properties.clears, 1);

      await map.app.setLastProperty(creek.id);
      // The switch's frame, then the post-frame pop of the sheet; the
      // sheet's closing animation has only begun.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        if (appBarText('Creek Place').evaluate().isNotEmpty) break;
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(appBarText('Creek Place'), findsOneWidget);
      final closing = find.byType(BoundarySheet).evaluate().isNotEmpty;

      properties.clearGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BoundarySheet), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
      expect((await stored(map, hilltop.id)).boundary, isNull);
      expect((await stored(map, creek.id)).boundary, isNull);
      // Recorded for the report: whether the write ended while the sheet
      // was still on screen (its closing animation).
      expect(closing, isTrue, reason: 'the case this test is for');
    }); // D04-17: unskipped on 2026-12-05 with its fix.
  });

  group('D04-17 (2026-12-05): the feature sheet when another property '
      'becomes current while it closes', () {
    /// Hilltop Ranch's Feeder 1.
    Future<String> feederId(FeatureTestApp map, Property hilltop) async {
      final rows = await map.db.select(map.db.mapFeatures).get();
      return rows
          .singleWhere(
            (f) => f.propertyId == hilltop.id && f.name == 'Feeder 1',
          )
          .id;
    }

    /// Makes Creek Place current and pumps until the Map tab shows it and
    /// the sheet's closing animation has only begun. Returns whether the
    /// sheet is still on screen.
    Future<bool> switchWhileOpen(
      WidgetTester tester,
      FeatureTestApp map,
      Property creek,
    ) async {
      await map.app.setLastProperty(creek.id);
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        if (appBarText('Creek Place').evaluate().isNotEmpty) break;
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(appBarText('Creek Place'), findsOneWidget);
      return find.byType(FeatureSheet).evaluate().isNotEmpty;
    }

    testWidgets('D04-17: the feature sheet\'s "Delete" write ending while '
        'the sheet is still closing: no exception, the Map tab stays on '
        'Creek Place\'s map, no edit opens, and the delete is stored', (
      tester,
    ) async {
      late _HeldDelete service;
      final (map, hilltop, creek, _) = await _ranches(
        tester,
        extra: (map) => [
          featureServiceProvider.overrideWithValue(service = _HeldDelete(map)),
        ],
      );
      final id = await feederId(map, hilltop);
      await openFeature(tester, map, id);
      expect(find.byType(FeatureSheet), findsOneWidget);
      await tapSheetButton(tester, 'Delete');
      service.holdDelete();
      await tester.tap(dialogButton('Delete'));
      await frames(tester);
      expect(service.deletes, 1, reason: 'the write waits');

      final closing = await switchWhileOpen(tester, map, creek);

      service.deleteGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(FeatureSheet), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
      expect((await map.features.getFeature(id))?.deletedAt, isNotNull);
      expect(closing, isTrue, reason: 'the case this test is for');
    });

    testWidgets('D04-17: the feature deleted elsewhere while its sheet is '
        'still closing: the sheet\'s own close doesn\'t pop the Map tab\'s '
        'page', (tester) async {
      final (map, hilltop, creek, _) = await _ranches(tester);
      final id = await feederId(map, hilltop);
      await openFeature(tester, map, id);
      expect(find.byType(FeatureSheet), findsOneWidget);

      final closing = await switchWhileOpen(tester, map, creek);
      await map.features.softDelete(id);
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(FeatureSheet), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
      expect(closing, isTrue, reason: 'the case this test is for');
    });
  });
}
