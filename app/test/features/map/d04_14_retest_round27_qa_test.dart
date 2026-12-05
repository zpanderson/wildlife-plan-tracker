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
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart' show appBarText;
import 'boundary_test.dart'
    show boundaryArea, dialogButton, openBoundary, stored, tapSheet;
import 'draw_shapes_test.dart' show editBar;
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

/// Hilltop Ranch (current, a boundary and a feeder) and Creek Place (no
/// boundary) on the Map tab, with [_HeldClear].
Future<(FeatureTestApp, Property, Property, _HeldClear)> _ranches(
  WidgetTester tester,
) async {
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
    }, skip: true); // D04-17
  });
}
