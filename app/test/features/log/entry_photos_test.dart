// S03-16: photos on the entry form, the Entry screen and the photo viewer,
// with a fake camera and gallery and a scripted intake.
// S05-7 AC4 and AC6: a photo without a position takes its feature's place
// on the photo's date, in the entry's viewer and the form's.
import 'dart:async';

import 'package:drift/drift.dart' show Value, Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';
import 'package:wildlife_plan_tracker/features/photos/photo_viewer_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

/// "Home Ranch", current, with a plan from 2025 of feeders.
Future<(PhotoTestApp, Property, String)> ranch() async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final (_, practices) = await photos.app.addPlan(
    property.id,
    startYear: 2025,
    // S12-2: counted each time, so no places give its amount and the form
    // keeps "Location on map".
    practices: [
      practiceFields(
        'Fill feeders',
        Activity.supplementalFood,
        unit: PracticeUnit.each,
      ),
    ],
  );
  return (photos, property, practices.first.practiceKey);
}

/// Every entry row: a plain read, since awaiting a query stream outside a
/// pump never completes in a widget test.
Future<List<LogEntry>> storedEntries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

Future<void> openLogForm(WidgetTester tester, String practiceKey) =>
    pushTo(tester, AppRoutes.logPractice(practiceKey));

Future<void> tapSave(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

Future<void> openEntryScreen(WidgetTester tester, String entryId) =>
    pushTo(tester, AppRoutes.entry(entryId));

Finder dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> tapDialog(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Finder viewerText(Key key) => find.byKey(key);

String textOf(WidgetTester tester, Finder finder) =>
    tester.widget<Text>(finder).data!;

Future<void> openThumbnail(WidgetTester tester, String photoId) async {
  await tester.ensureVisible(thumbnail(photoId));
  await tester.pumpAndSettle();
  await tester.tap(thumbnail(photoId));
  await tester.pumpAndSettle();
}

Finder get viewerTitleFinder => find.descendant(
  of: find.byType(AppBar),
  matching: find.byWidgetPredicate(
    (w) => w is Text && RegExp(r'^\d+ of \d+$').hasMatch(w.data ?? ''),
  ),
);

void main() {
  group('S03-16 AC1: the form\'s "Photos" section', () {
    testWidgets(
      'S03-16 AC1: below "Notes" (S08-4), "Photos" has "Add photos"; with photos, "2 photos" and a thumbnail of each, at least 96 dp, with its origin badge',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await openLogForm(tester, key);
        // 2026-12-21 (S08-4, L2): "Photos" moved up, under "Notes" and
        // above "More details", which holds "Location on map".
        final location = find.byKey(const ValueKey('location-on-map'));
        await tester.ensureVisible(photoSection);
        expect(
          tester.getTopLeft(photoSection).dy,
          greaterThan(tester.getTopLeft(field('Notes')).dy),
        );
        expect(
          tester.getTopLeft(photoSection).dy,
          lessThan(tester.getTopLeft(location).dy),
        );
        expect(find.text('Photos'), findsOneWidget);
        expect(
          find.widgetWithText(OutlinedButton, 'Add photos'),
          findsOneWidget,
        );

        photos.cameraGives('IMG_0001.jpg');
        await addPhotosVia(tester, 'Take photo');
        photos.galleryGives(['IMG_0002.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        expect(find.text('2 photos'), findsOneWidget);
        final thumbnails = find.byType(PhotoThumbnail);
        expect(thumbnails, findsNWidgets(2));
        for (final element in thumbnails.evaluate()) {
          final size = tester.getSize(find.byWidget(element.widget));
          expect(size.width, greaterThanOrEqualTo(96));
          expect(size.height, greaterThanOrEqualTo(96));
        }
        final badges = [
          tester.widget<PhotoThumbnail>(thumbnails.first).item.origin,
          tester.widget<PhotoThumbnail>(thumbnails.last).item.origin,
        ];
        expect(badges, [PhotoOrigin.camera, PhotoOrigin.gallery]);
        expect(
          find.byKey(const ValueKey('origin-badge-camera')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('origin-badge-gallery')),
          findsOneWidget,
        );
        final cameraIcon = tester.widget<Icon>(
          find.descendant(
            of: find.byKey(const ValueKey('origin-badge-camera')),
            matching: find.byType(Icon),
          ),
        );
        expect(cameraIcon.icon, Icons.photo_camera);
        expect(cameraIcon.color, Colors.white);
      },
    );

    testWidgets(
      'S03-16 AC1: the sheet gets the photos already on the form, so repeats and the limit count them',
      (tester) async {
        final (photos, property, key) = await ranch();
        await photos.pump(tester);
        await openLogForm(tester, key);
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        photos.galleryGives(['c.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        expect(photos.source.galleryLimits, [20, 18]);
        expect(photos.intake.calls.last.existing, hasLength(2));
        expect(photos.intake.calls.last.propertyId, property.id);
      },
    );
  });

  group('S03-16 AC2: photos being prepared', () {
    testWidgets(
      'S03-16 AC2: each shows at once with a progress indicator; Save then reads "Saving photos…" and saves when preparing ends',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await openLogForm(tester, key);
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose from gallery'));
        // The indicators spin while the photos are held, so the frames are
        // pumped, not settled.
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          find.descendant(
            of: photoSection,
            matching: find.byType(CircularProgressIndicator),
          ),
          findsNWidgets(2),
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          find.widgetWithText(FilledButton, 'Saving photos…'),
          findsOneWidget,
        );
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        final entries = await storedEntries(photos);
        expect(await photos.rowsOfEntry(entries.single.id), hasLength(2));
      },
    );

    testWidgets(
      'S03-16 AC2: a photo that fails to prepare is dropped with its message, and the rest are saved',
      (tester) async {
        final (photos, property, key) = await ranch();
        await photos.pump(tester);
        await openLogForm(tester, key);
        photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
          photos: [preparedPhoto(property.id, name: 'a.jpg')],
          messages: const ["b.jpg couldn't be added."],
        );
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        expect(find.text("b.jpg couldn't be added."), findsOneWidget);
        expect(find.byType(PhotoThumbnail), findsOneWidget);
        await tapSave(tester);
        final entry = (await storedEntries(photos)).single;
        expect(await photos.rowsOfEntry(entry.id), hasLength(1));
      },
    );
  });

  group('S03-16 AC3: Save', () {
    testWidgets(
      "S03-16 AC3: when the write fails, nothing is written, the form stays with \"The entry couldn't be saved.\", and the photos stay",
      (tester) async {
        final (photos, property, key) = await ranch();
        final other = await photos.app.addProperty('Other Ranch');
        await photos.pump(tester);
        await openLogForm(tester, key);
        // A photo prepared for another property makes the photo write fail.
        photos.intake.next = (picked, target, origin) =>
            PhotoIntakeResult(photos: [preparedPhoto(other.id)]);
        photos.galleryGives(['a.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        await tapSave(tester);
        expect(find.text("The entry couldn't be saved."), findsOneWidget);
        expect(await storedEntries(photos), isEmpty);
        expect(await photos.db.select(photos.db.photos).get(), isEmpty);
        expect(find.byType(PhotoThumbnail), findsOneWidget);
      },
    );
  });

  group('S03-16 AC4: editing only photos', () {
    testWidgets(
      'S03-16 AC4: adding a photo to a saved entry keeps its updatedAt and says "Entry updated"',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await tester.tap(find.byTooltip('Edit entry'));
        await tester.pumpAndSettle();
        photos.galleryGives(['a.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        photos.app.now = photos.app.now.add(const Duration(days: 40));
        await tapSave(tester);
        expect(find.text('Entry updated'), findsOneWidget);
        final stored = (await photos.app.entries.getEntry(entry.id))!;
        expect(stored.updatedAt, entry.updatedAt);
        expect(await photos.rowsOfEntry(entry.id), hasLength(1));
        expect(await photos.db.select(photos.db.changes).get(), isEmpty);
      },
    );

    testWidgets(
      'S03-16 AC4: with no change at all, the edit form saves nothing and says nothing (S02-14 AC5)',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await tester.tap(find.byTooltip('Edit entry'));
        await tester.pumpAndSettle();
        await tapSave(tester);
        expect(find.text('Entry updated'), findsNothing);
      },
    );
  });

  group('S03-16 AC5: leaving with new photos', () {
    testWidgets(
      'S03-16 AC5: back asks "Discard 2 new photos?"; Keep editing stays; Discard deletes their files and closes',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await openLogForm(tester, key);
        photos.cameraGives('a.jpg');
        await addPhotosVia(tester, 'Take photo');
        photos.galleryGives(['b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(dialogText('Discard 2 new photos?'), findsOneWidget);
        expect(
          dialogText(
            "They haven't been saved with the entry. Photos you took are still "
            "in the phone's gallery.",
          ),
          findsOneWidget,
        );
        await tapDialog(tester, 'Keep editing');
        expect(find.byType(PhotoThumbnail), findsNWidgets(2));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tapDialog(tester, 'Discard');
        expect(find.byType(PhotoThumbnail), findsNothing);
        expect(photos.intake.discarded, hasLength(2));
      },
    );

    testWidgets(
      'S03-16 AC5: gallery photos only: no gallery sentence; with no new photos the form closes as before',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await openLogForm(tester, key);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Photos'), findsNothing);

        await openLogForm(tester, key);
        photos.galleryGives(['b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(dialogText('Discard 1 new photo?'), findsOneWidget);
        expect(
          dialogText("It hasn't been saved with the entry."),
          findsOneWidget,
        );
      },
    );
  });

  group('S03-16 AC6 to AC10: the viewer', () {
    Future<(PhotoTestApp, Property, LogEntry, List<Photo>)> entryWithPhotos({
      bool galleryCopyFailed = false,
    }) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(
          property.id,
          origin: PhotoOrigin.camera,
          takenAt: DateTime.utc(2026, 3, 14, 20, 42, 7),
          galleryCopy: galleryCopyFailed
              ? GalleryCopyState.failed
              : GalleryCopyState.saved,
        ),
        preparedPhoto(property.id, location: GeoPoint(30.751024, -98.675413)),
      ]);
      for (final row in rows) {
        await photos.app.store.save(row.originalKey!, pickedFile('x.jpg'));
      }
      return (photos, property, entry, rows);
    }

    testWidgets(
      'S03-16 AC6: a thumbnail opens the viewer at that photo, "2 of 2"; swiping moves through the photos; the details show',
      (tester) async {
        final (photos, _, entry, rows) = await entryWithPhotos();
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows[1].id);
        expect(find.byType(PhotoViewerScreen), findsOneWidget);
        expect(find.text('2 of 2'), findsOneWidget);
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-caption'))),
          'No caption',
        );
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-location'))),
          '30.75102, -98.67541 · From the photo',
        );
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-origin'))),
          'Imported from gallery',
        );
        expect(find.text('Not uploaded yet'), findsOneWidget);
        expect(find.text('Include in report'), findsOneWidget);
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const ValueKey('viewer-include')),
              )
              .value,
          isTrue,
        );
        await tester.fling(find.byType(PageView), const Offset(600, 0), 1000);
        await tester.pumpAndSettle();
        expect(find.text('1 of 2'), findsOneWidget);
        final local = DateTime.utc(2026, 3, 14, 20, 42, 7).toLocal();
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-taken'))),
          takenLabel(local),
        );
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-origin'))),
          "Taken in app · Also in the phone's gallery",
        );
        expect(find.byType(InteractiveViewer), findsWidgets);
      },
    );

    testWidgets(
      "S03-16 AC6: a camera photo whose gallery copy failed reads \"Taken in app · Not in the phone's gallery\"",
      (tester) async {
        final (photos, _, entry, rows) = await entryWithPhotos(
          galleryCopyFailed: true,
        );
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-origin'))),
          "Taken in app · Not in the phone's gallery",
        );
      },
    );

    testWidgets(
      'S03-16 AC7, AC9: "Edit caption" checks the rule as the user types and, from the Entry screen, saves at once',
      (tester) async {
        final (photos, _, entry, rows) = await entryWithPhotos();
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        await tester.tap(find.byTooltip('Edit caption'));
        await tester.pumpAndSettle();
        expect(find.text('Caption'), findsWidgets);
        await tester.enterText(
          find.byKey(const ValueKey('caption-field')),
          'a' * 201,
        );
        await tester.pump();
        expect(find.text('Use 200 characters or fewer'), findsOneWidget);
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Save'))
              .onPressed,
          isNull,
        );
        await tester.enterText(
          find.byKey(const ValueKey('caption-field')),
          '  Feeder at dawn ',
        );
        await tester.pump();
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.text('Feeder at dawn'), findsOneWidget);
        final stored = await photos.rowsOfEntry(entry.id);
        expect(
          stored.firstWhere((r) => r.id == rows[0].id).caption,
          'Feeder at dawn',
        );

        await tester.tap(find.byKey(const ValueKey('viewer-include')));
        await tester.pumpAndSettle();
        final after = await photos.rowsOfEntry(entry.id);
        expect(
          after.firstWhere((r) => r.id == rows[0].id).includeInReport,
          isFalse,
        );
      },
    );

    testWidgets(
      'S03-16 AC8: "Delete photo" asks, says the gallery copy stays, deletes, shows the next photo and "Photo deleted"',
      (tester) async {
        final (photos, _, entry, rows) = await entryWithPhotos();
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(dialogText('Delete this photo?'), findsOneWidget);
        expect(
          dialogText(
            "It will be removed from this entry. The copy in the phone's "
            'gallery stays.',
          ),
          findsOneWidget,
        );
        await tapDialog(tester, 'Delete');
        expect(find.text('1 of 1'), findsOneWidget);
        expect(find.text('Photo deleted'), findsOneWidget);
        expect(
          (await photos.rowsOfEntry(entry.id))
              .firstWhere((r) => r.id == rows[0].id)
              .deletedAt,
          isNotNull,
        );
        // A gallery photo: no gallery line; the last one closes the viewer.
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(
          dialogText('It will be removed from this entry.'),
          findsOneWidget,
        );
        await tapDialog(tester, 'Delete');
        expect(find.byType(PhotoViewerScreen), findsNothing);
        expect(find.byType(EntryScreen), findsOneWidget);
        expect(find.text('Photo deleted'), findsOneWidget);
        expect(photoSection, findsNothing);
      },
    );

    testWidgets(
      "S03-16 AC9: opened from the form, the viewer's changes apply only on the form until Save",
      (tester) async {
        final (photos, property, entryWithNone) = await () async {
          final (p, prop, _) = await ranch();
          final e = await p.entry(prop.id);
          return (p, prop, e);
        }();
        final rows = await photos.onEntry(property.id, entryWithNone.id, [
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entryWithNone.id);
        await tester.tap(find.byTooltip('Edit entry'));
        await tester.pumpAndSettle();
        await openThumbnail(tester, rows[0].id);
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        await tapDialog(tester, 'Delete');
        expect(find.text('1 of 1'), findsOneWidget);
        expect(
          (await photos.rowsOfEntry(entryWithNone.id))
              .where((r) => r.deletedAt == null),
          hasLength(2),
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('1 photo'), findsOneWidget);
        await tapSave(tester);
        expect(find.text('Entry updated'), findsOneWidget);
        expect(
          (await photos.rowsOfEntry(entryWithNone.id))
              .where((r) => r.deletedAt == null),
          hasLength(1),
        );
      },
    );

    testWidgets(
      'S03-16 AC10: a photo whose files are missing shows "Preview not available on this phone", and its details and Delete still work',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        expect(
          find.descendant(
            of: thumbnail(rows[0].id),
            matching: find.byIcon(Icons.image_not_supported),
          ),
          findsOneWidget,
        );
        await openThumbnail(tester, rows[0].id);
        expect(
          find.text('Preview not available on this phone'),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.image_not_supported), findsWidgets);
        expect(find.text('No caption'), findsOneWidget);
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        await tapDialog(tester, 'Delete');
        expect(find.byType(PhotoViewerScreen), findsNothing);
      },
    );
  });

  group('S03-16 AC11: where a photo without GPS is', () {
    testWidgets(
      "S03-16 AC11: Feeder 4's position, then Food plot 2's centroid, then with two features or none, \"No location\"; a photo's own GPS stays",
      (tester) async {
        final (photos, property, _) = await ranch();
        final feeder = await photos.map.feeder(
          property.id,
          'Feeder 4',
          at: gp(30.751024, -98.675413),
        );
        final plot = await photos.map.add(
          property.id,
          'Food plot 2',
          rectangle,
        );
        final entry = await photos.entry(property.id);
        await photos.map.links.setFeatures(entry.id, {feeder.id});
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
          preparedPhoto(property.id, location: gp(30.1, -98.1)),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        String line() =>
            textOf(tester, find.byKey(const ValueKey('viewer-location')));
        expect(
          line(),
          '30.75102, -98.67541 · From Feeder 4, since the photo has no location',
        );

        await photos.map.links.setFeatures(entry.id, {plot.id});
        await tester.pumpAndSettle();
        expect(
          line(),
          '30.00500, -97.99500 · From Food plot 2, since the photo has no location',
        );

        await photos.map.links.setFeatures(entry.id, {plot.id, feeder.id});
        await tester.pumpAndSettle();
        expect(line(), 'No location');

        await photos.map.links.setFeatures(entry.id, {});
        await tester.pumpAndSettle();
        expect(line(), 'No location');

        await tester.fling(find.byType(PageView), const Offset(-600, 0), 1000);
        await tester.pumpAndSettle();
        expect(line(), '30.10000, -98.10000 · From the photo');
      },
    );

    testWidgets(
      'S03-16 AC11: with no feature, an entry logged on site gives its logged position',
      (tester) async {
        final (photos, property, _) = await ranch();
        await photos.app.properties.setBoundary(property.id, rectangle);
        final entry = await photos.entry(property.id);
        await (photos.db.update(
          photos.db.logEntries,
        )..where((e) => e.id.equals(entry.id))).write(
          const LogEntriesCompanion(
            loggedLatitude: Value(30.005),
            loggedLongitude: Value(-97.995),
            loggedAccuracyM: Value(8),
          ),
        );
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        expect(
          textOf(tester, find.byKey(const ValueKey('viewer-location'))),
          '30.00500, -97.99500 · From where the entry was logged on site, since the photo has no location',
        );
      },
    );
  });

  group('S03-16 AC12 and AC13: the Entry screen', () {
    testWidgets(
      'S03-16 AC12: "Photos" shows "2 photos" and the thumbnails; with none it isn\'t shown',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final bare = await photos.entry(property.id, text: 'Nothing');
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        expect(find.text('2 photos'), findsOneWidget);
        expect(find.byType(PhotoThumbnail), findsNWidgets(2));
        expect(find.widgetWithText(OutlinedButton, 'Add photos'), findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await openEntryScreen(tester, bare.id);
        expect(photoSection, findsNothing);
      },
    );

    testWidgets(
      'S03-16 AC13: "Delete entry" adds "Its 2 photos are deleted with it." and the gallery line; the entry and photos go together',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id, origin: PhotoOrigin.camera),
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await openEntryScreen(tester, entry.id);
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();
        expect(
          dialogText(
            'It will no longer count toward 2026 progress. Its 2 photos are '
            "deleted with it. Copies in the phone's gallery stay.",
          ),
          findsOneWidget,
        );
        await tapDialog(tester, 'Delete');
        final stored = await (photos.db.select(
          photos.db.logEntries,
        )..where((e) => e.id.equals(entry.id))).getSingle();
        final rows = await photos.rowsOfEntry(entry.id);
        expect(rows.map((r) => r.deletedAt).toSet(), {stored.deletedAt});
      },
    );

    testWidgets('S03-16 AC13: without photos the dialog is as before', (
      tester,
    ) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      expect(
        dialogText('It will no longer count toward 2026 progress.'),
        findsOneWidget,
      );
    });
  });

  group('S03-16 AC14: checks', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 41): the photo is
    // taken at 18:00 local time on Mar 14, 2026, so the label reads Mar 14
    // in every zone; at 18:00 UTC it was Mar 15 east of UTC+6. The
    // assertions are as they were.
    testWidgets('S03-16 AC14: each thumbnail\'s semantics label', (
      tester,
    ) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      await photos.onEntry(property.id, entry.id, [
        preparedPhoto(
          property.id,
          origin: PhotoOrigin.camera,
          takenAt: localMoment(2026, 3, 14, 18),
        ),
        preparedPhoto(property.id),
      ]);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      final handle = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel('Photo 1 of 2, taken in app, Mar 14, 2026'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Photo 2 of 2, imported from gallery'),
        findsOneWidget,
      );
      handle.dispose();
    });

    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-16 AC14: the form\'s photo section, the viewer and the Entry screen meet the guidelines in the $name theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final (photos, property, key) = await ranch();
          final entry = await photos.entry(property.id);
          final rows = await photos.onEntry(property.id, entry.id, [
            preparedPhoto(property.id, origin: PhotoOrigin.camera),
            preparedPhoto(property.id),
          ]);
          await photos.pump(tester);
          await openEntryScreen(tester, entry.id);
          await tester.ensureVisible(photoSection);
          await tester.pumpAndSettle();
          await expectGuidelines(tester, 'Entry screen ($name)');
          await openThumbnail(tester, rows[0].id);
          await expectGuidelines(tester, 'Viewer ($name)');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
          await openLogForm(tester, key);
          photos.galleryGives(['a.jpg']);
          await addPhotosVia(tester, 'Choose from gallery');
          await tester.ensureVisible(photoSection);
          await tester.pumpAndSettle();
          await expectGuidelines(tester, 'Form photos ($name)');
        },
      );
    }

    testWidgets(
      'S03-16 AC14: the origin badge reads over a white and a black photo (white on a dark scrim)',
      (tester) async {
        for (final background in [Colors.white, Colors.black]) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Center(
                  child: ColoredBox(
                    color: background,
                    child: const SizedBox(
                      width: 96,
                      height: 96,
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: OriginBadge(origin: PhotoOrigin.camera),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await expectGuidelines(tester, 'Badge over $background');
          final box = tester.widget<DecoratedBox>(
            find.byKey(const ValueKey('origin-badge-camera')),
          );
          final color = (box.decoration as BoxDecoration).color!;
          // White over the scrim, composited on either photo: at least 4.5:1.
          final scrim = Color.alphaBlend(color, background);
          expect(_contrast(Colors.white, scrim), greaterThanOrEqualTo(4.5));
        }
      },
    );
  });

  group('S05-7 AC4: a photo without a position reads its feature on the '
      "photo's date", () {
    /// Feeder 4 at its old place from the beginning, moved on [movedOn]
    /// (rows written as another phone could leave them); an entry on Mar
    /// 14, 2026 naming it. Today is Nov 28, 2026.
    final oldPlace = gp(30.751024, -98.675413);
    final newPlace = gp(30.761024, -98.665413);
    const fromFeeder = ' · From Feeder 4, since the photo has no location';

    Future<(PhotoTestApp, Property, LogEntry, String)> movedFeeder({
      String movedOn = '2026-01-01',
    }) async {
      final (photos, property, _) = await ranch();
      final feeder = await photos.map.feeder(
        property.id,
        'Feeder 4',
        at: oldPlace,
      );
      await photos.map.rawPlacement(
        'p-moved',
        property.id,
        feeder.info.id,
        from: movedOn,
        shape: toGeoJson(PointGeometry(newPlace)),
      );
      final entry = await photos.entry(property.id);
      await photos.map.links.setFeatures(entry.id, {feeder.info.id});
      return (photos, property, entry, feeder.info.id);
    }

    String line(WidgetTester tester) =>
        textOf(tester, find.byKey(const ValueKey('viewer-location')));

    testWidgets("S05-7 AC4: in the entry's viewer: with no time taken, the "
        "entry's start date (before a move on Jun 1, 2026: the old place, "
        "not today's); taken after the move, the new place", (tester) async {
      final (photos, property, entry, _) = await movedFeeder(
        movedOn: '2026-06-01',
      );
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
        preparedPhoto(property.id, takenAt: DateTime.utc(2026, 7, 1, 18)),
      ]);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows[0].id);
      expect(line(tester), '30.75102, -98.67541$fromFeeder');

      await tester.fling(find.byType(PageView), const Offset(-600, 0), 1000);
      await tester.pumpAndSettle();
      expect(line(tester), '30.76102, -98.66541$fromFeeder');
    });

    testWidgets("S05-7 AC4: in the entry's viewer, taken before a move on "
        "Jan 1, 2026, the old place, though the entry's date has the new "
        'one', (tester) async {
      final (photos, property, entry, _) = await movedFeeder();
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
        preparedPhoto(property.id, takenAt: DateTime.utc(2025, 12, 1, 18)),
      ]);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows[0].id);
      expect(line(tester), '30.76102, -98.66541$fromFeeder');

      await tester.fling(find.byType(PageView), const Offset(-600, 0), 1000);
      await tester.pumpAndSettle();
      expect(line(tester), '30.75102, -98.67541$fromFeeder');
    });

    testWidgets("S05-7 AC4: in the form's viewer, the entry's start date as "
        'the form has it', (tester) async {
      final (photos, property, entry, _) = await movedFeeder();
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
      ]);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await openThumbnail(tester, rows[0].id);
      expect(line(tester), '30.76102, -98.66541$fromFeeder');
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Dec 15, 2025: before the move.
      Finder inPicker(Finder finder) =>
          find.descendant(of: find.byType(DatePickerDialog), matching: finder);
      await tapVisible(tester, find.byKey(const ValueKey('date-Date')));
      for (var i = 0; i < 3; i++) {
        await tester.tap(inPicker(find.byTooltip('Previous month')));
        await tester.pumpAndSettle();
      }
      await tester.tap(inPicker(find.text('15')));
      await tester.pumpAndSettle();
      await tester.tap(inPicker(find.text('OK')));
      await tester.pumpAndSettle();
      await openThumbnail(tester, rows[0].id);
      expect(line(tester), '30.75102, -98.67541$fromFeeder');
    });

    testWidgets("S05-7 AC4: on a date the feature wasn't there, no place "
        'from it: "No location"', (tester) async {
      final (photos, property, entry, feeder) = await movedFeeder();
      // Taken down on Mar 1, 2026, before the entry.
      await photos.map.rawPlacement(
        'p-gone',
        property.id,
        feeder,
        from: '2026-03-01',
      );
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
        preparedPhoto(property.id, takenAt: DateTime.utc(2026, 2, 1, 18)),
      ]);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows[0].id);
      expect(line(tester), 'No location');
      await tester.fling(find.byType(PageView), const Offset(-600, 0), 1000);
      await tester.pumpAndSettle();
      expect(line(tester), '30.76102, -98.66541$fromFeeder');
    });

    testWidgets('S05-7 AC6: a deleted feature is one place from the beginning '
        'holding its stored shape, whatever rows it has', (tester) async {
      final (photos, property, entry, feeder) = await movedFeeder();
      // Put in on Jun 1, 2026, after the entry: live, not there that day.
      await photos.db.customStatement(
        "UPDATE map_feature_placements SET effective_from = '2026-06-01' "
        "WHERE map_feature_id = ? AND id <> 'p-moved'",
        [feeder],
      );
      await photos.db.customStatement(
        "UPDATE map_feature_placements SET effective_from = '2026-07-01' "
        "WHERE id = 'p-moved'",
      );
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id),
      ]);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows[0].id);
      expect(line(tester), 'No location');

      // Deleted, with its rows left live: its stored shape
      // (map_features.geometry, the old place, which the raw rows didn't
      // touch), as if from the beginning.
      await photos.map.features.softDelete(feeder);
      await photos.db.customUpdate(
        'UPDATE map_feature_placements SET deleted_at = NULL '
        'WHERE map_feature_id = ?',
        variables: [Variable(feeder)],
        updates: {photos.db.mapFeaturePlacements},
      );
      await tester.pumpAndSettle();
      expect(line(tester), '30.75102, -98.67541$fromFeeder');
    });

    testWidgets('S05-7 AC6: a live feature with no placement rows is one '
        'place from the beginning holding its stored shape', (tester) async {
      final (photos, property, entry, feeder) = await movedFeeder();
      await photos.db.customStatement(
        'DELETE FROM map_feature_placements WHERE map_feature_id = ?',
        [feeder],
      );
      final rows = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id, takenAt: DateTime.utc(2019, 1, 1, 18)),
      ]);
      await photos.pump(tester);
      await openEntryScreen(tester, entry.id);
      await openThumbnail(tester, rows[0].id);
      // The stored shape: the old place (map_features.geometry, which the
      // raw rows didn't touch).
      expect(line(tester), '30.75102, -98.67541$fromFeeder');
    });
  });
}

double _luminance(Color c) => c.computeLuminance();

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}
