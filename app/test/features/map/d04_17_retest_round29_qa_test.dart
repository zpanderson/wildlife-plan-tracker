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
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';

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

void main() {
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
      await tapSheetButton(tester, 'Delete');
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
      await tapSheetButton(tester, 'Delete');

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

    testWidgets('QA D04-17 (reading 5, as built): the sheet\'s own "Delete" '
        'with "Add photos" opened during its write: the "Add photos" sheet '
        'isn\'t popped, but once it is closed the feature\'s sheet stays '
        'open, empty, until Back (observation 120)', (tester) async {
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
      await tapSheetButton(tester, 'Delete');
      service.deleteGate = Completer<void>();
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(service.deletes, 1, reason: 'the write waits');

      // "Add photos" can still be tapped while the write runs.
      await scrollToPhotos(tester);
      await tester.tap(
        inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AddPhotosSheet), findsOneWidget);

      service.deleteGate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await map.features.getFeature(feeder.id))?.deletedAt, isNotNull);
      expect(find.byType(AddPhotosSheet), findsOneWidget, reason: 'stays');

      Navigator.of(tester.element(find.byType(AddPhotosSheet))).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // As built: `_closing` is set, so the build schedules no close.
      expect(sheet, findsOneWidget, reason: 'stays open');
      expect(find.text('Feeder 4'), findsNothing, reason: 'empty');

      // Back closes it, onto the map.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sheet, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
    });
  });
}

/// A feature service whose `softDelete` waits for [deleteGate] when set.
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

  @override
  Future<DateTime?> softDelete(String featureId) async {
    deletes++;
    final gate = deleteGate;
    if (gate != null) await gate.future;
    return super.softDelete(featureId);
  }
}
