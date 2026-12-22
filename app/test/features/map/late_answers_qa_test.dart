// QA's tests of the Map tab's late answers (S05-18, D44): a sheet or the
// map going on after a wait only while what it waited for is current.
// Merged on 2026-12-05 by S05-18 (merge on touch, T1) from QA's two round
// files, `d04_14_retest_round27_qa_test.dart` and
// `d04_17_retest_round29_qa_test.dart`. Every test is as it was; the two
// files' `_HeldDelete` are one (round 27's: the same `deleteGate`, which
// round 29's tests set directly, and `holdDelete`). The rest of this
// comment is the two files' own.
//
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
//
// QA round 29 (2026-12-05): D04-17's retest, the developer's reading 5.
// The feature sheet's `_close` (and the boundary sheet's close for a
// boundary deleted elsewhere) now pop only while the sheet's route is
// current. The one route that can sit above a map sheet in the Map tab's
// own navigator is the "Add photos" sheet the feature sheet opens (forms
// and dialogs go to the root navigator, where the sheet's route stays
// current in its own). When the feature is deleted elsewhere under it, the
// close does nothing then. These check that the route above isn't popped
// in its place, and that the sheet still closes once it is current again,
// so no sheet stays open for a deleted feature; and that a form or a
// dialog over a sheet is never popped by the sheet's close.
//
// QA Sprint 5 round 1 (2026-12-05), S05-18: the behavior changes the
// handoff lists, all in races, each checked to lose nothing the user saved,
// and one it doesn't list (observation 3). `_HeldClear` can now also hold
// or refuse `setBoundary` ([setGate], [setError]); the earlier tests don't
// set them.
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart' show boundaryId;
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/boundary_box_helpers.dart'
    show GatedBoundaryPlaces, removeFromEveryYear;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/test_app.dart' show appBarText;
import 'boundary_test.dart'
    show boundaryArea, dialogButton, hilltop, openBoundary, stored, tapSheet;
import 'draw_shapes_test.dart' show editBar;
import 'feature_photos_test.dart'
    show openSheet, ranchWithFeeder, scrollToPhotos;
import 'feature_sheet_test.dart'
    show inSheet, openFeature, ranch, sheet, tapSheetButton;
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

  /// The boundary's place writes, which hold and refuse with
  /// `setBoundary`: since S05-8 (2026-12-06) "Edit shape"'s Save writes
  /// through them (`boundaryPlaces.fix`), not `setBoundary`.
  late final _places = GatedBoundaryPlaces(this);

  @override
  GatedBoundaryPlaces get boundaryPlaces => _places;

  /// While set, `setBoundary` and the boundary's place writes wait for it
  /// (QA S05-18, round 1).
  Completer<void>? get setGate => _places.gate;
  set setGate(Completer<void>? gate) => _places.gate = gate;

  /// While set, `setBoundary` and the boundary's place writes throw it
  /// after [setGate] (a refusal).
  Object? get setError => _places.error;
  set setError(Object? error) => _places.error = error;

  @override
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    final gate = setGate;
    if (gate != null) await gate.future;
    final error = setError;
    if (error != null) throw error;
    return super.setBoundary(propertyId, area);
  }
}

/// The shape edit bar's [label] button.
Finder _editBarButton(String label) =>
    find.descendant(of: editBar, matching: find.text(label));

/// Hilltop Ranch's boundary in "Edit shape", its third point moved, and
/// Save tapped with the write held by [properties]' `setGate`.
Future<void> _savingBoundary(
  WidgetTester tester,
  FeatureTestApp map,
  _HeldClear properties,
) async {
  await openBoundary(tester, map);
  await tapSheet(tester, 'Edit shape');
  map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.98)]);
  await tester.pump();
  properties.setGate = Completer<void>();
  await tester.tap(_editBarButton('Save'));
  await frames(tester);
  expect(editBar, findsOneWidget, reason: 'the write waits');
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
      // Changed on 2026-12-06 by S05-8 AC2: the box's "Delete" is "Remove
      // it from every year", which removes every row.
      await tester.tap(removeFromEveryYear);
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
      // Changed on 2026-12-06 by S05-8 AC2: the box's "Delete" is "Remove
      // it from every year", which removes every row.
      await tester.tap(removeFromEveryYear);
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
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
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

  group('QA D04-17 retest (round 29): a sheet with a route above it when '
      'its feature or boundary is deleted elsewhere', () {
    testWidgets('QA D04-17 (reading 5): the feature deleted elsewhere while '
        'its sheet\'s "Add photos" sheet is over it: that sheet stays, and '
        'closing it leaves the map with the feature\'s sheet closed on its '
        'own', (tester) async {
      final (photos, _, feeder) = await ranchWithFeeder();
      await openSheet(tester, photos, feeder.id);
      await scrollToPhotos(tester);
      await tester.tap(
        inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AddPhotosSheet), findsOneWidget);
      final above = ModalRoute.of(tester.element(find.byType(AddPhotosSheet)));
      final below = ModalRoute.of(tester.element(sheet));
      expect(below!.isCurrent, isFalse, reason: 'the case this test is for');
      expect(above!.navigator, same(below.navigator));

      await photos.map.features.softDelete(feeder.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AddPhotosSheet), findsOneWidget, reason: 'stays');
      expect(sheet, findsOneWidget, reason: 'not current, so not closed yet');

      // Back on the "Add photos" sheet.
      Navigator.of(tester.element(find.byType(AddPhotosSheet))).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AddPhotosSheet), findsNothing);
      expect(sheet, findsNothing, reason: 'closed on its own');
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
    });

    testWidgets('QA D04-17 (reading 5): the feature deleted elsewhere while '
        '"Log work here"\'s form is over its sheet: the form stays, and Back '
        'shows the map with the sheet closed on its own', (tester) async {
      final (map, property, practices) = await ranch();
      final feeder = await map.feeder(
        property.id,
        'Feeder 4',
        practiceKey: practices.first.practiceKey,
      );
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      await tapSheetButton(tester, 'Log work here');
      expect(appBarText('Log work'), findsOneWidget);

      await map.features.softDelete(feeder.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The sheet's close doesn't pop the form in its place.
      expect(appBarText('Log work'), findsOneWidget);
      // The form is on the root navigator, so the sheet's route is still
      // current in the Map tab's: the sheet closes under the form.
      expect(sheet, findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sheet, findsNothing, reason: 'closed on its own');
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
    });

    testWidgets('QA D04-17 (reading 5): the feature deleted elsewhere while '
        'the sheet\'s "Delete Feeder 4?" dialog is open: the dialog stays, '
        'and after "Cancel" the map shows with the sheet gone', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      expect(dialogButton('Cancel'), findsOneWidget);

      await map.features.softDelete(feeder.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(dialogButton('Cancel'), findsOneWidget, reason: 'not popped');
      // The dialog is on the root navigator: the sheet closes under it.
      expect(sheet, findsNothing);

      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sheet, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
    });

    testWidgets('QA D04-17 (reading 5): the same with "Delete": the delete '
        'of a feature already deleted closes the sheet, with no exception', (
      tester,
    ) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);

      await map.features.softDelete(feeder.id);
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sheet, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
    });

    testWidgets('QA D04-17 (reading 5): the boundary cleared elsewhere while '
        'the boundary sheet\'s delete dialog is open: the dialog stays, and '
        'after "Cancel" the map shows with the sheet gone', (tester) async {
      final (map, property) = await hilltop(
        tester,
        totalAcres: 264.3,
        boundary: boundaryArea,
      );
      await openBoundary(tester, map);
      await tapSheet(tester, 'Delete boundary');
      expect(dialogButton('Cancel'), findsOneWidget);

      await map.app.properties.clearBoundary(property.id);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(dialogButton('Cancel'), findsOneWidget, reason: 'not popped');
      // The dialog is on the root navigator: the sheet closes under it.
      expect(find.byType(BoundarySheet), findsNothing);

      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BoundarySheet), findsNothing);
      expect(appBarText('Hilltop Ranch'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
      expect((await stored(map, property.id)).boundary, isNull);
    });

    // Changed on 2026-12-06 by S05-5 AC8 (v0.4.0 observation 120): "Add
    // photos" does nothing while the sheet is closing, so the sheet closes
    // when the write ends. Was "QA D04-17 (reading 5, as built): … the "Add
    // photos" sheet isn't popped, but once it is closed the feature's sheet
    // stays open, empty, until Back (observation 120)" (T3).
    testWidgets('QA D04-17 (reading 5), S05-5 AC8: the sheet\'s own "Delete" '
        'with "Add photos" tapped during its write: nothing opens, and when '
        'the write ends the sheet closes; no empty sheet is left open '
        '(observation 120)', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Home Ranch');
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final service = _HeldDelete(map);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...map.app.overrides,
            ...mapOverrides(
              tiles: map.tiles,
              surface: map.surface,
              location: map.location,
            ),
            featureServiceProvider.overrideWithValue(service),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      service.deleteGate = Completer<void>();
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(service.deletes, 1, reason: 'the write waits');

      // "Add photos" takes the tap, and nothing opens while the write runs.
      await scrollToPhotos(tester);
      await tester.tap(
        inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AddPhotosSheet), findsNothing);

      service.deleteGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await map.features.getFeature(feeder.id))?.deletedAt, isNotNull);
      expect(sheet, findsNothing, reason: 'closed when the write ended');
      expect(find.byType(AddPhotosSheet), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
    });
  });
  group('QA S05-18 (round 1): the races whose behavior changed lose nothing '
      'the user saved', () {
    testWidgets('QA S05-18: Back during the boundary\'s shape Save ends the '
        'edit (the run ended); when the write lands the boundary is stored, '
        'nothing is offered and the camera isn\'t fitted to it', (
      tester,
    ) async {
      final (map, hilltop, _, properties) = await _ranches(tester);
      await _savingBoundary(tester, map, properties);
      await tester.binding.handlePopRoute();
      await frames(tester);
      expect(editBar, findsNothing, reason: 'Back ended the edit');
      expect(find.byType(AlertDialog), findsNothing, reason: 'no question');
      final moves = map.surface.camera!.moves.length;

      properties.setGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
      expect(map.surface.camera!.moves, hasLength(moves), reason: 'no fit');
      final row = await stored(map, hilltop.id);
      expect(row.boundary, isNot(toGeoJson(boundaryArea)), reason: 'saved');
      expect(row.totalAcres, 264.3);
      expect(appBarText('Hilltop Ranch'), findsOneWidget);
    });

    testWidgets('QA S05-18: Back during the boundary\'s shape Save, then the '
        'write refused: "The boundary couldn\'t be saved." (S05-8) still shows '
        'in the Map tab, and the stored boundary is as it was', (tester) async {
      final (map, hilltop, _, properties) = await _ranches(tester);
      await _savingBoundary(tester, map, properties);
      await tester.binding.handlePopRoute();
      await frames(tester);
      expect(editBar, findsNothing);

      properties.setError = StateError('refused');
      properties.setGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Changed on 2026-12-06 by S05-8: the boundary's Save says the
      // boundary's own words, "The boundary couldn't be saved."
      // (`BoundaryTexts`), as its boxes do ("Texts and labels").
      expect(find.text(BoundaryTexts.saveFailed), findsOneWidget);
      expect((await stored(map, hilltop.id)).boundary, toGeoJson(boundaryArea));
    });

    testWidgets('QA S05-18: the feature sheet\'s "Delete Feeder 4?" '
        'confirmed after Creek Place became current (the sheet closed under '
        'the dialog): nothing is deleted, no exception, Creek Place\'s map '
        'stays', (tester) async {
      final (map, property, _) = await ranch();
      final creek = await map.app.addProperty('Creek Place');
      final feeder = await map.feeder(property.id, 'Feeder 4');
      await map.pump(tester);
      await openMapTab(tester);
      await openFeature(tester, map, feeder.id);
      // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box,
      // opens today's dialog, unchanged.
      await removeFromSheet(tester);
      await chooseDeleteInRemoveBox(tester);
      expect(dialogButton('Delete'), findsOneWidget);

      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(sheet, findsNothing, reason: 'the Map tab closed the sheet');
      expect(dialogButton('Delete'), findsOneWidget, reason: 'root navigator');

      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await map.features.getFeature(feeder.id))?.deletedAt, isNull);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
    });

    testWidgets('QA S05-18: "Delete boundary" confirmed after Creek Place '
        'became current: nothing is deleted, no exception, Creek Place\'s '
        'map stays', (tester) async {
      final (map, hilltop, creek, properties) = await _ranches(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, 'Delete boundary');
      // Changed on 2026-12-06 by S05-8 AC2: the box's "Delete" is "Remove
      // it from every year", which removes every row.
      expect(removeFromEveryYear, findsOneWidget);

      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(find.byType(BoundarySheet), findsNothing);
      expect(removeFromEveryYear, findsOneWidget, reason: 'root navigator');

      await tester.tap(removeFromEveryYear);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(properties.clears, 0);
      expect((await stored(map, hilltop.id)).boundary, toGeoJson(boundaryArea));
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(editBar, findsNothing);
    });

    testWidgets('QA S05-18 (observation 3): the acreage offer after the '
        'boundary\'s shape Save, answered "Use" after Creek Place became '
        'current: nothing is written to either property (before S05-18, '
        'Hilltop Ranch\'s total acres were)', (tester) async {
      final (map, hilltop, creek, properties) = await _ranches(tester);
      await _savingBoundary(tester, map, properties);
      properties.setGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text(BoundaryTexts.offerTitle), findsOneWidget);

      await map.app.setLastProperty(creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(
        find.text(BoundaryTexts.offerTitle),
        findsOneWidget,
        reason: "the offer, on the root navigator, still names Hilltop's",
      );
      final use = find.descendant(
        of: find.byType(TextButton),
        matching: find.textContaining('Use '),
      );
      expect(use, findsOneWidget);
      await tester.tap(use);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect((await stored(map, hilltop.id)).totalAcres, 264.3);
      expect((await stored(map, creek.id)).totalAcres, 100);
    });
  });
}
