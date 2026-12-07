// S03-17: photos on a map feature's sheet, with the fake map surface, a
// fake camera and gallery, and a scripted intake.
// S05-7 AC4: a feature's photo without a position takes the feature's place
// on the photo's date.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/photos/photo_viewer_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_dates.dart';

Finder get sheet => find.byType(FeatureSheet);

Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);

Finder dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// "Home Ranch", current, with Feeder 4.
Future<(PhotoTestApp, Property, StoredMapFeature)> ranchWithFeeder() async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final feeder = await photos.map.feeder(
    property.id,
    'Feeder 4',
    at: gp(30.751024, -98.675413),
  );
  return (photos, property, feeder);
}

Future<void> openSheet(
  WidgetTester tester,
  PhotoTestApp photos,
  String featureId,
) async {
  await photos.pump(tester);
  await openMapTab(tester);
  photos.map.surface.tapFeature(featureId);
  await tester.pumpAndSettle();
}

Future<void> scrollToPhotos(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
    100,
    scrollable: inSheet(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
}

Future<void> addFromSheet(WidgetTester tester, String row) async {
  await scrollToPhotos(tester);
  await tester.tap(inSheet(find.widgetWithText(OutlinedButton, 'Add photos')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
}

Future<List<Photo>> featureRows(PhotoTestApp photos, String featureId) =>
    (photos.db.select(
      photos.db.photos,
    )..where((p) => p.mapFeatureId.equals(featureId))).get();

String textOf(WidgetTester tester, Finder finder) =>
    tester.widget<Text>(finder).data!;

void main() {
  group('S03-17 AC1: the sheet\'s "Photos"', () {
    testWidgets('S03-17 AC1: with none, "No photos yet." above "Add photos"', (
      tester,
    ) async {
      final (photos, _, feeder) = await ranchWithFeeder();
      await openSheet(tester, photos, feeder.id);
      await scrollToPhotos(tester);
      expect(inSheet(find.text('Photos')), findsOneWidget);
      final empty = inSheet(find.text('No photos yet.'));
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      expect(empty, findsOneWidget);
      expect(tester.getTopLeft(empty).dy, lessThan(tester.getTopLeft(add).dy));
      // Below the notes and the measurement: at the top of the sheet the
      // measurement is above where the section is, scrolled.
      final list = inSheet(find.byType(Scrollable)).first;
      final position = tester.state<ScrollableState>(list).position;
      final addTop = tester.getTopLeft(add).dy + position.pixels;
      position.jumpTo(0);
      await tester.pumpAndSettle();
      final measure = inSheet(
        find.byKey(const ValueKey('feature-sheet-measure')),
      );
      expect(tester.getTopLeft(measure).dy, lessThan(addTop));
    });

    testWidgets(
      'S03-17 AC1: with photos, "2 photos" and the thumbnails with their badges',
      (tester) async {
        final (photos, property, feeder) = await ranchWithFeeder();
        await photos.photos.addAll([
          preparedPhoto(property.id, origin: PhotoOrigin.camera),
          preparedPhoto(property.id),
        ], featureId: feeder.id);
        await openSheet(tester, photos, feeder.id);
        await scrollToPhotos(tester);
        expect(inSheet(find.text('2 photos')), findsOneWidget);
        expect(inSheet(find.byType(PhotoThumbnail)), findsNWidgets(2));
        expect(
          inSheet(find.byKey(const ValueKey('origin-badge-camera'))),
          findsOneWidget,
        );
        expect(
          inSheet(find.byKey(const ValueKey('origin-badge-gallery'))),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-17 AC1: full, the sheet says "A map feature can have up to 20 photos."',
      (tester) async {
        final (photos, property, feeder) = await ranchWithFeeder();
        await photos.photos.addAll([
          for (var i = 0; i < 20; i++) preparedPhoto(property.id),
        ], featureId: feeder.id);
        await openSheet(tester, photos, feeder.id);
        await scrollToPhotos(tester);
        await tester.tap(
          inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('A map feature can have up to 20 photos.'),
          findsOneWidget,
        );
      },
    );
  });

  group('S03-17 AC2: adding', () {
    testWidgets(
      'S03-17 AC2: photos are saved to the feature as soon as they are ready, with "2 photos added"',
      (tester) async {
        final (photos, _, feeder) = await ranchWithFeeder();
        await openSheet(tester, photos, feeder.id);
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await addFromSheet(tester, 'Choose from gallery');
        expect(find.text('2 photos added'), findsOneWidget);
        final rows = await featureRows(photos, feeder.id);
        expect(rows, hasLength(2));
        expect(rows.every((r) => !r.includeInReport), isTrue);
        expect(inSheet(find.text('2 photos')), findsOneWidget);
        expect(photos.intake.calls.single.kind.thisLabel, 'this map feature');
      },
    );

    testWidgets(
      'S03-17 AC2: while being prepared each shows with a progress indicator; closing the sheet still saves them; "1 photo added"',
      (tester) async {
        final (photos, _, feeder) = await ranchWithFeeder();
        await openSheet(tester, photos, feeder.id);
        photos.intake.hold = Completer<void>();
        photos.cameraGives('a.jpg');
        await scrollToPhotos(tester);
        await tester.tap(
          inSheet(find.widgetWithText(OutlinedButton, 'Add photos')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Take photo'));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          inSheet(
            find.descendant(
              of: find.byType(PhotoThumbnail),
              matching: find.byType(CircularProgressIndicator),
            ),
          ),
          findsOneWidget,
        );
        Navigator.of(tester.element(sheet)).pop();
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(sheet, findsNothing);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(await featureRows(photos, feeder.id), hasLength(1));
        expect(find.text('1 photo added'), findsOneWidget);
      },
    );
  });

  group('S03-17 AC3 and AC4: the viewer', () {
    testWidgets(
      'S03-17 AC3: a thumbnail opens the saved viewer; "Include in report" is off; delete says "It will be removed from Feeder 4." with the gallery line',
      (tester) async {
        final (photos, property, feeder) = await ranchWithFeeder();
        final rows = await photos.photos.addAll([
          preparedPhoto(property.id, origin: PhotoOrigin.camera),
        ], featureId: feeder.id);
        await openSheet(tester, photos, feeder.id);
        await scrollToPhotos(tester);
        await tester.tap(thumbnail(rows.single.id));
        await tester.pumpAndSettle();
        expect(find.byType(PhotoViewerScreen), findsOneWidget);
        expect(find.text('1 of 1'), findsOneWidget);
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const ValueKey('viewer-include')),
              )
              .value,
          isFalse,
        );
        expect(find.byTooltip('Edit caption'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(
          dialogText(
            "It will be removed from Feeder 4. The copy in the phone's gallery stays.",
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.byType(PhotoViewerScreen), findsNothing);
        expect(
          (await featureRows(photos, feeder.id)).single.deletedAt,
          isNotNull,
        );
      },
    );

    testWidgets(
      "S03-17 AC4: a photo without GPS shows Feeder 4's position, and the new one after Feeder 4 moves",
      (tester) async {
        final (photos, property, feeder) = await ranchWithFeeder();
        final rows = await photos.photos.addAll([
          preparedPhoto(property.id),
        ], featureId: feeder.id);
        await openSheet(tester, photos, feeder.id);
        await scrollToPhotos(tester);
        await tester.tap(thumbnail(rows.single.id));
        await tester.pumpAndSettle();
        String line() =>
            textOf(tester, find.byKey(const ValueKey('viewer-location')));
        expect(
          line(),
          '30.75102, -98.67541 · From Feeder 4, since the photo has no location',
        );
        await photos.map.features.setGeometry(
          feeder.id,
          toGeoJson(PointGeometry(gp(30.76, -98.68))),
        );
        await tester.pumpAndSettle();
        expect(
          line(),
          '30.76000, -98.68000 · From Feeder 4, since the photo has no location',
        );
      },
    );

    testWidgets(
      "S03-17 AC4: a burn unit's photo without GPS shows the area's centroid",
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Home Ranch');
        final unit = await photos.map.add(
          property.id,
          'East burn unit',
          rectangle,
          type: MapFeatureType.burnUnit,
          activity: Activity.habitatControl,
        );
        final rows = await photos.photos.addAll([
          preparedPhoto(property.id),
        ], featureId: unit.id);
        await photos.pump(tester);
        await goTo(tester, '/map-features/${unit.id}/photos/${rows.single.id}');
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-location'))),
          '30.00500, -97.99500 · From East burn unit, since the photo has no location',
        );
      },
    );
  });

  group('S03-17 AC5: deleting the feature', () {
    testWidgets(
      'S03-17 AC5: the dialog adds "Its 2 photos are deleted with it." and the gallery line; the feature and photos go together',
      (tester) async {
        final (photos, property, feeder) = await ranchWithFeeder();
        await photos.photos.addAll([
          preparedPhoto(property.id, origin: PhotoOrigin.camera),
          preparedPhoto(property.id),
        ], featureId: feeder.id);
        await openSheet(tester, photos, feeder.id);
        // S05-5 AC3 (2026-12-06): "Remove", then "Delete" in its box, opens
        // today's dialog, unchanged.
        final delete = inSheet(find.widgetWithText(OutlinedButton, 'Remove'));
        await tester.ensureVisible(delete);
        await tester.pumpAndSettle();
        await tester.tap(delete);
        await tester.pumpAndSettle();
        await chooseDeleteInRemoveBox(tester);
        expect(
          dialogText(
            'It will be removed from the map. Its 2 photos are deleted with it. '
            "Copies in the phone's gallery stay.",
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        final row = await photos.map.row(feeder.id);
        final rows = await featureRows(photos, feeder.id);
        expect(rows.map((r) => r.deletedAt).toSet(), {row.deletedAt});
      },
    );
  });

  group('S03-17 AC6 and AC7', () {
    testWidgets(
      'S03-17 AC6: a feature with photos looks the same on the map as one without',
      (tester) async {
        final (photos, property, feeder) = await ranchWithFeeder();
        await photos.pump(tester);
        await openMapTab(tester);
        List<Object> drawn(MapScene scene) => [
          for (final p in scene.points)
            (
              p.featureId,
              p.point,
              p.type,
              p.color,
              p.iconColor,
              p.outlineColor,
              p.outlineWidth,
              p.selected,
            ),
        ];
        final before = drawn(photos.map.surface.scene);
        await photos.photos.addAll([
          preparedPhoto(property.id),
        ], featureId: feeder.id);
        await tester.pumpAndSettle();
        expect(drawn(photos.map.surface.scene), before);
      },
    );

    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-17 AC7: the sheet\'s photo section meets the guidelines in the $name theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final (photos, property, feeder) = await ranchWithFeeder();
          await photos.photos.addAll([
            preparedPhoto(property.id, origin: PhotoOrigin.camera),
            preparedPhoto(property.id),
          ], featureId: feeder.id);
          await openSheet(tester, photos, feeder.id);
          await scrollToPhotos(tester);
          await expectGuidelines(tester, 'Feature photos ($name)');
        },
      );
    }
  });

  group("S05-7 AC4: a feature's photo without a position reads the feature "
      "on the photo's date", () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 41): the photo
    // "taken before the move" is taken at 18:00 local time on Dec 31, 2025,
    // the day before the move in every zone; at 18:00 UTC it was Jan 1, the
    // move's own day, east of UTC+6. The assertions are as they were.
    testWidgets('S05-7 AC4: when it was taken, else the day it was added', (
      tester,
    ) async {
      final (photos, property, feeder) = await ranchWithFeeder();
      // Moved on Jan 1, 2026.
      await photos.map.rawPlacement(
        'p-moved',
        property.id,
        feeder.info.id,
        from: '2026-01-01',
        shape: toGeoJson(PointGeometry(gp(30.761024, -98.665413))),
      );
      // Added on Jun 1, 2025, with no time taken.
      final today = photos.app.now;
      photos.app.now = DateTime.utc(2025, 6, 1, 15);
      final early = await photos.photos.addAll([
        preparedPhoto(property.id),
      ], featureId: feeder.info.id);
      photos.app.now = today;
      // Added today: one with no time taken, one taken before the move.
      final late = await photos.photos.addAll([
        preparedPhoto(property.id),
        preparedPhoto(property.id, takenAt: localMoment(2025, 12, 31, 18)),
      ], featureId: feeder.info.id);
      await photos.pump(tester);
      String line() =>
          textOf(tester, find.byKey(const ValueKey('viewer-location')));
      const from = ' · From Feeder 4, since the photo has no location';

      await goTo(
        tester,
        '/map-features/${feeder.info.id}/photos/${early.single.id}',
      );
      expect(line(), '30.75102, -98.67541$from');
      await goTo(tester, AppRoutes.mapOf(property.id));
      await goTo(
        tester,
        '/map-features/${feeder.info.id}/photos/${late.first.id}',
      );
      expect(line(), '30.76102, -98.66541$from');
      await goTo(tester, AppRoutes.mapOf(property.id));
      await goTo(
        tester,
        '/map-features/${feeder.info.id}/photos/${late.last.id}',
      );
      expect(line(), '30.75102, -98.67541$from');
    });
  });
}
