// S03-15 AC11: Property details' "Photos on this phone".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/features/properties/photo_storage_section.dart';
import 'package:wildlife_plan_tracker/features/properties/property_details_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/property_texts.dart';

import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const aboutText =
    'Not uploaded yet. Until Google Drive sync is set up, photos are kept on '
    "this phone. Photos you take in the app are also saved to the phone's "
    'gallery, in the album "Wildlife Plan Tracker". Uninstalling the app or '
    'clearing its storage deletes everything else, including captions and '
    'which entry each photo belongs to. To keep everything, export a backup '
    'from "Backup and restore".';

var _hash = 0;

PreparedPhoto photo(
  String propertyId, {
  PhotoOrigin origin = PhotoOrigin.camera,
  int sizeBytes = 5000000,
  int? displaySizeBytes = 365000,
  GalleryCopyState galleryCopy = GalleryCopyState.saved,
}) => PreparedPhoto(
  id: newId(),
  propertyId: propertyId,
  origin: origin,
  fileName: 'IMG.jpg',
  type: PhotoType.jpeg,
  sizeBytes: sizeBytes,
  contentHash: (_hash++).toRadixString(16).padLeft(64, '0'),
  displaySizeBytes: displaySizeBytes,
  galleryCopy: origin == PhotoOrigin.camera ? galleryCopy : null,
);

Future<String> entry(TestApp app, String propertyId) async =>
    (await app.entries.add(
      EntryFields(
        propertyId: propertyId,
        activity: Activity.supplementalFood,
        startDate: DateTime.utc(2026, 3, 14),
        description: 'Filled the feeders',
      ),
    )).id;

PhotoRepository photos(TestApp app) => PhotoRepository(
  app.db,
  clock: app.clock,
  currentUserId: () async => 'local:test-user',
);

/// 34 photos with 182.4 MB between their originals and display copies,
/// [failed] of them camera photos with no gallery copy.
Future<void> seed34(TestApp app, Property property, {int failed = 0}) async {
  final repo = photos(app);
  final batches = [
    await entry(app, property.id),
    await entry(app, property.id),
  ];
  var made = 0;
  for (final entryId in batches) {
    await repo.addAll([
      for (var i = 0; i < 17; i++)
        photo(
          property.id,
          // 34 × 5,000,000 + 33 × 365,000 + 355,000 = 182,400,000.
          displaySizeBytes: made + i == 0 ? 355000 : 365000,
          galleryCopy: made + i < failed
              ? GalleryCopyState.failed
              : GalleryCopyState.saved,
        ),
    ], entryId: entryId);
    made += 17;
  }
}

Finder inDetails(Finder finder) =>
    find.descendant(of: find.byType(PropertyDetailsScreen), matching: finder);

Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200);
  await tester.pumpAndSettle();
}

Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  // 2026-12-21 (S09-3): no button cut by the scroll view's top.
  await hideButtonsCutAtTop(tester);
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}

void main() {
  group('S03-15 AC11: "Photos on this phone"', () {
    testWidgets('S03-15 AC11: shows "34 photos · 182.4 MB" and the text', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await seed34(app, property);
      await openDetails(tester, app, property);
      final heading = inDetails(find.text('Photos on this phone'));
      await scrollTo(tester, heading);
      expect(heading, findsOneWidget);
      final semantics = tester.ensureSemantics();
      expect(
        tester.getSemantics(heading),
        isSemantics(label: 'Photos on this phone', isHeader: true),
      );
      semantics.dispose();
      expect(find.text('34 photos · 182.4 MB'), findsOneWidget);
      await scrollTo(tester, find.text(aboutText));
      expect(find.text(aboutText), findsOneWidget);
      expect(find.textContaining("aren't in the gallery"), findsNothing);
      expect(find.textContaining("isn't in the gallery"), findsNothing);
    });

    testWidgets(
      'S03-15 AC11: it comes after the owners and before the Map card '
      '("Saved imagery" was after it until S09-1 moved it to the map)',
      (tester) async {
        useScreenSize(tester);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await photos(
          app,
        ).addAll([photo(property.id)], entryId: await entry(app, property.id));
        await openDetails(tester, app, property);
        final heading = inDetails(find.text('Photos on this phone'));
        // 2026-12-21 (S09-1, R2; S09-3, R1): the Map card is last.
        final saved = inDetails(find.byKey(const ValueKey('details-card-map')));
        await scrollTo(tester, saved);
        expect(
          tester.getRect(heading).top,
          greaterThan(tester.getRect(find.text(ownersHeading)).bottom),
        );
        expect(
          tester.getRect(heading).bottom,
          lessThan(tester.getRect(saved).top),
        );
        // In the same column of cards as the owners' (S09-3).
        expect(
          tester.getRect(heading).left,
          closeTo(tester.getRect(find.text(ownersHeading)).left, 0.5),
        );
        expect(find.text('1 photo · 5.4 MB'), findsOneWidget);
      },
    );

    testWidgets(
      'S03-15 AC11: with camera photos that have no gallery copy, it adds "2 photos you took aren\'t in the gallery …"',
      (tester) async {
        useScreenSize(tester);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await seed34(app, property, failed: 2);
        await openDetails(tester, app, property);
        final line = find.text(
          "2 photos you took aren't in the gallery and are kept only in the app.",
        );
        await scrollTo(tester, line);
        expect(line, findsOneWidget);
      },
    );

    testWidgets('S03-15 AC11: one such photo: "1 photo you took isn\'t …"', (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await photos(app).addAll([
        photo(property.id, galleryCopy: GalleryCopyState.failed),
        photo(property.id, origin: PhotoOrigin.gallery),
      ], entryId: await entry(app, property.id));
      await openDetails(tester, app, property);
      final line = find.text(
        "1 photo you took isn't in the gallery and is kept only in the app.",
      );
      await scrollTo(tester, line);
      expect(line, findsOneWidget);
    });

    testWidgets("S03-15 AC11: with no photos the section isn't shown", (
      tester,
    ) async {
      useScreenSize(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await openDetails(tester, app, property);
      await scrollTo(
        tester,
        inDetails(find.byKey(const ValueKey('details-card-map'))),
      );
      expect(find.text('Photos on this phone'), findsNothing);
      expect(find.byType(PhotoStorageSection), findsOneWidget);
    });

    testWidgets(
      "S03-15 AC11: deleted photos don't count, and with only deleted ones the section isn't shown",
      (tester) async {
        useScreenSize(tester);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        final rows = await photos(
          app,
        ).addAll([photo(property.id)], entryId: await entry(app, property.id));
        await photos(app).softDelete([rows.single.id]);
        await openDetails(tester, app, property);
        await scrollTo(
          tester,
          inDetails(find.byKey(const ValueKey('details-card-map'))),
        );
        expect(find.text('Photos on this phone'), findsNothing);
      },
    );

    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-15 AC11: the section meets the tap-target and contrast guidelines in the $name theme',
        (tester) async {
          useScreenSize(tester);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final app = TestApp();
          final property = await app.addProperty('Home Ranch');
          await seed34(app, property, failed: 2);
          await openDetails(tester, app, property);
          await scrollTo(
            tester,
            find.text(
              "2 photos you took aren't in the gallery and are kept only in the app.",
            ),
          );
          await expectGuidelines(tester, 'Photos on this phone ($name)');
        },
      );
    }

    testWidgets(
      'S03-15 AC11: at 320 dp wide with 2.0x text, the section lays out without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(640, 1136);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await seed34(app, property, failed: 1);
        await openDetails(tester, app, property);
        for (final text in [
          'Photos on this phone',
          '34 photos · 182.4 MB',
          aboutText,
          "1 photo you took isn't in the gallery and is kept only in the app.",
        ]) {
          await scrollTo(tester, find.text(text));
          expect(find.text(text), findsOneWidget);
          expect(tester.takeException(), isNull, reason: text);
        }
      },
    );
  });
}
