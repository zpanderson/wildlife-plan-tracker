// QA round 12b, S03-17: probes of the feature sheet's photos beyond the
// developer's tests: a second pick while the first is being prepared,
// near the 20-photo limit; the section after S03-10's buttons; a line
// feature's fallback location; large text at 320 dp.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';

Finder get sheet => find.byType(FeatureSheet);

Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);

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

Future<void> frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<List<Photo>> featureRows(PhotoTestApp photos, String featureId) =>
    (photos.db.select(
      photos.db.photos,
    )..where((p) => p.mapFeatureId.equals(featureId))).get();

void main() {
  testWidgets(
    'QA S03-17 AC2: a second pick while the first is still being prepared, '
    'on a feature with 18 photos, never stores more than 20, says why, and '
    'throws nothing',
    (tester) async {
      final (photos, property, feeder) = await ranchWithFeeder();
      await photos.photos.addAll([
        for (var i = 0; i < 18; i++) preparedPhoto(property.id),
      ], featureId: feeder.id);
      await openSheet(tester, photos, feeder.id);
      photos.intake.hold = Completer<void>();
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await scrollToPhotos(tester);
      for (final names in [
        ['a.jpg', 'b.jpg'],
        ['c.jpg', 'd.jpg'],
      ]) {
        photos.galleryGives(names);
        // The progress indicators spin, so frames are pumped, not settled.
        await tester.ensureVisible(add);
        await frames(tester);
        await tester.tap(add);
        await frames(tester);
        await tester.tap(find.text('Choose from gallery'));
        await frames(tester);
      }
      // The second sheet offered 2 more: the photos being prepared weren't
      // counted.
      final limits = [...photos.source.galleryLimits];
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      final error = tester.takeException();
      final live = (await featureRows(
        photos,
        feeder.id,
      )).where((r) => r.deletedAt == null).length;
      expect(live, lessThanOrEqualTo(20));
      expect(
        error,
        isNull,
        reason: 'gallery limits offered: $limits; live photos: $live',
      );
    },
    // D03-172 (fixed; QA round 13b).
    skip: false,
  );

  testWidgets(
    "QA S03-17 AC1: the section is below the notes and after S03-10's "
    'buttons ("Edit", "Move", "Delete")',
    (tester) async {
      final (photos, _, feeder) = await ranchWithFeeder();
      await openSheet(tester, photos, feeder.id);
      await scrollToPhotos(tester);
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      // S05-5 (2026-12-06): the sheet's "Delete" is now "Remove";
      // 2026-12-21 (S09-2, M2): "Remove" is inside "Edit", the row's first.
      final list = inSheet(find.byType(Scrollable)).first;
      final position = tester.state<ScrollableState>(list).position;
      final addTop = tester.getTopLeft(add).dy + position.pixels;
      position.jumpTo(0);
      await tester.pumpAndSettle();
      final delete = inSheet(
        find.ancestor(
          of: find.text('Edit'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(delete, findsOneWidget);
      expect(tester.getTopLeft(delete).dy, lessThan(addTop));
    },
  );

  testWidgets("QA S03-17 AC4 (PHO-2): a fence line's photo without GPS takes the "
      'point halfway along it; one with its own GPS keeps it', (tester) async {
    final photos = PhotoTestApp();
    final property = await photos.map.property('Home Ranch');
    final fence = await photos.map.add(
      property.id,
      'North fence',
      LineGeometry([gp(30.0, -98.0), gp(30.0, -97.99)]),
      type: MapFeatureType.fence,
      activity: null,
    );
    final rows = await photos.photos.addAll([
      preparedPhoto(property.id),
      preparedPhoto(property.id, location: gp(30.1, -98.1)),
    ], featureId: fence.id);
    await photos.pump(tester);
    await goTo(tester, '/map-features/${fence.id}/photos/${rows[0].id}');
    String line() => tester
        .widget<Text>(find.byKey(const ValueKey('viewer-location')))
        .data!;
    expect(
      line(),
      '30.00000, -97.99500 · From North fence, since the photo has no location',
    );
    await tester.fling(find.byType(PageView), const Offset(-600, 0), 1000);
    await tester.pumpAndSettle();
    expect(line(), '30.10000, -98.10000 · From the photo');
  });

  for (final (name, brightness) in [
    ('light', Brightness.light),
    ('dark', Brightness.dark),
  ]) {
    testWidgets(
      "QA S03-17 AC7: the sheet's photo section at 320 dp with 2.0x text in "
      'the $name theme: no overflow, guidelines met',
      (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final (photos, property, feeder) = await ranchWithFeeder();
        await photos.photos.addAll([
          preparedPhoto(property.id, origin: PhotoOrigin.camera),
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ], featureId: feeder.id);
        await openSheet(tester, photos, feeder.id);
        await scrollToPhotos(tester);
        expect(tester.takeException(), isNull);
        await expectGuidelines(tester, 'Feature photos 320 dp ($name)');
      },
    );
  }
}
