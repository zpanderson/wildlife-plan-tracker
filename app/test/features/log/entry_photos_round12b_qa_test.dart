// QA round 12b, S03-16 (and S03-18 on the same screens): probes beyond the
// developer's tests: Save waiting for photos while the user leaves, edits
// that change nothing, a refused photo write when editing, the viewer's
// routes, the 20-photo limit on the form, Undo from the Entries list, and
// large text at 320 dp in both themes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/photo_repository.dart'
    show PhotoFiles;
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_type.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/photos/photo_viewer_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

Future<(PhotoTestApp, Property, String)> ranch() async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final (_, practices) = await photos.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
  );
  return (photos, property, practices.first.practiceKey);
}

DocumentRepository documentsOf(PhotoTestApp photos) => DocumentRepository(
  photos.db,
  clock: photos.app.clock,
  currentUserId: () async => 'local:test-user',
);

PreparedDocument receipt(String propertyId, {String name = 'Feed.pdf'}) =>
    PreparedDocument(
      id: newId(),
      propertyId: propertyId,
      kind: DocumentKind.receipt,
      fileName: name,
      mimeType: 'application/pdf',
      sizeBytes: 1200000,
      contentHash: null,
    );

Finder dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> tapDialog(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> openThumbnail(WidgetTester tester, String photoId) async {
  await tester.ensureVisible(thumbnail(photoId));
  await tester.pumpAndSettle();
  await tester.tap(thumbnail(photoId));
  await tester.pumpAndSettle();
}

Future<void> editEntry(WidgetTester tester, String entryId) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.tap(find.byTooltip('Edit entry'));
  await tester.pumpAndSettle();
}

Future<void> frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('QA S03-16 AC2, AC5: leaving while Save waits for photos', () {
    testWidgets(
      'QA S03-16 AC2, AC5: back while "Saving photos…", then Discard, '
      'never leaves a saved photo whose files were discarded, and closes '
      'the form once',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose from gallery'));
        await frames(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await frames(tester);
        expect(
          find.widgetWithText(TextButton, 'Saving photos…'),
          findsOneWidget,
        );

        // The user gives up waiting and goes back.
        await tester.pageBack();
        await frames(tester);
        final asked = find.byType(AlertDialog).evaluate().isNotEmpty;
        if (asked) {
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Discard'),
            ),
          );
          await frames(tester);
        }
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        final entries = await photos.db.select(photos.db.logEntries).get();
        final saved = await photos.db.select(photos.db.photos).get();
        final discarded = {for (final d in photos.intake.discarded) d.id};
        expect(
          [
            for (final row in saved)
              if (discarded.contains(row.id)) row.fileName,
          ],
          isEmpty,
          reason:
              'dialog shown: $asked; entries saved: ${entries.length}; '
              'photo rows: ${saved.length}; files discarded: '
              '${discarded.length}',
        );
        if (asked) {
          expect(entries, isEmpty, reason: 'Discard was chosen');
        }
        expect(tester.takeException(), isNull);
      },
      // D03-170: Discard while Save waits for photos still saves the entry,
      // with the photos whose files Discard deleted.
      skip: false,
    );

    testWidgets(
      'QA S03-16 AC2: while "Saving photos…", a second tap on the button '
      'saves nothing more: one entry, its two photos',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose from gallery'));
        await frames(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await frames(tester);
        final saving = find.widgetWithText(TextButton, 'Saving photos…');
        expect(tester.widget<TextButton>(saving).onPressed, isNull);
        await tester.tap(saving, warnIfMissed: false);
        await frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        final entries = await photos.db.select(photos.db.logEntries).get();
        expect(entries, hasLength(1));
        expect(await photos.rowsOfEntry(entries.single.id), hasLength(2));
      },
    );

    testWidgets(
      'QA S03-16 AC5: back while 2 photos are still being prepared asks '
      'about them: "Discard 2 new photos?"; Discard deletes their files '
      'once they are ready and saves nothing',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Choose from gallery'));
        await frames(tester);
        await tester.pageBack();
        await frames(tester);
        final titles = [
          for (final element
              in find
                  .descendant(
                    of: find.byType(AlertDialog),
                    matching: find.byType(Text),
                  )
                  .evaluate())
            (element.widget as Text).data,
        ];
        expect(titles, contains('Discard 2 new photos?'));
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Discard'),
          ),
        );
        await frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(photos.intake.discarded, hasLength(2));
        expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      },
      // D03-173: the dialog reads "Discard 0 new photos?" while they are
      // being prepared.
      skip: false,
    );
  });

  group('QA S03-16 AC4: edits that change nothing (S02-14 AC5)', () {
    testWidgets(
      'QA S03-16 AC4: turning "Include in report" off and on again on the '
      'form, then Save, changes nothing and says nothing',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await editEntry(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        await tester.tap(find.byKey(const ValueKey('viewer-include')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('viewer-include')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await tester.pumpAndSettle();
        final after = (await photos.rowsOfEntry(entry.id)).single;
        expect(after.updatedAt, rows[0].updatedAt, reason: 'nothing written');
        expect(find.text('Entry updated'), findsNothing);
      },
      // D03-171: an edit of the photos that changes nothing still says
      // "Entry updated".
      skip: false,
    );

    testWidgets(
      'QA S03-16 AC4: saving the caption it already has, then Save, '
      'changes nothing and says nothing',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await editEntry(tester, entry.id);
        await openThumbnail(tester, rows[0].id);
        await tester.tap(find.byTooltip('Edit caption'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Save').last);
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.text('Entry updated'), findsNothing);
      },
      // D03-171.
      skip: false,
    );
  });

  group('QA S03-16 AC3: a refused photo write when editing', () {
    testWidgets(
      'QA S03-16 AC3: when the photos no longer fit at Save (20 reached '
      "meanwhile), \"The entry couldn't be saved.\" shows, the entry's own "
      'change is rolled back with the photos, and the new photo stays on '
      'the form',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          for (var i = 0; i < 19; i++) preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await editEntry(tester, entry.id);
        photos.galleryGives(['a.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        final description = find.widgetWithText(
          TextFormField,
          'Filled feeders',
        );
        await tester.ensureVisible(description);
        await tester.pumpAndSettle();
        await tester.enterText(
          description,
          'Filled feeders and checked the timers',
        );
        await tester.pumpAndSettle();
        // Another write fills the entry before Save (a second phone, later).
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.text("The entry couldn't be saved."), findsOneWidget);
        final stored = (await photos.app.entries.getEntry(entry.id))!;
        expect(stored.description, 'Filled feeders');
        expect(stored.updatedAt, entry.updatedAt);
        expect(
          (await photos.rowsOfEntry(entry.id))
              .where((r) => r.deletedAt == null),
          hasLength(20),
        );
        expect(find.byType(PhotoThumbnail), findsNWidgets(20));
        expect(photos.intake.discarded, isEmpty);
      },
    );
  });

  group('QA S03-16 AC1 (S03-15 AC3): the limit on the form', () {
    testWidgets(
      'QA S03-16 AC1: with 19 saved photos and 1 new one on the form, the '
      'sheet says "An entry can have up to 20 photos." and both rows are '
      'disabled; deleting one on the form frees a place',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          for (var i = 0; i < 19; i++) preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await editEntry(tester, entry.id);
        photos.galleryGives(['a.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        expect(photos.source.galleryLimits.last, 1);
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('An entry can have up to 20 photos.'), findsOneWidget);
        for (final label in ['Take photo', 'Choose from gallery']) {
          expect(
            tester
                .widget<ListTile>(find.widgetWithText(ListTile, label))
                .enabled,
            isFalse,
          );
        }
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await openThumbnail(tester, rows[0].id);
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        await tapDialog(tester, 'Delete');
        await tester.pageBack();
        await tester.pumpAndSettle();
        photos.galleryGives(['b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        expect(photos.source.galleryLimits.last, 1);
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.text('Entry updated'), findsOneWidget);
        expect(
          (await photos.rowsOfEntry(entry.id))
              .where((r) => r.deletedAt == null),
          hasLength(20),
        );
      },
    );
  });

  group('QA S03-16 AC1, AC2 (S03-14 AC9): a second pick while photos are '
      'being prepared', () {
    testWidgets(
      'QA S03-16 AC2: with 18 saved photos, two picks of 2 while the first '
      'is still being prepared leave at most 20 on the form',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          for (var i = 0; i < 18; i++) preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await editEntry(tester, entry.id);
        photos.intake.hold = Completer<void>();
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        for (final names in [
          ['a.jpg', 'b.jpg'],
          ['c.jpg', 'd.jpg'],
        ]) {
          photos.galleryGives(names);
          await tester.ensureVisible(button);
          await frames(tester);
          await tester.tap(button);
          await frames(tester);
          await tester.tap(find.text('Choose from gallery'));
          await frames(tester);
        }
        final limits = [...photos.source.galleryLimits];
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.byType(PhotoThumbnail), findsAtLeastNWidgets(18));
        expect(
          find.byType(PhotoThumbnail).evaluate().length,
          lessThanOrEqualTo(20),
          reason: 'gallery limits offered: $limits',
        );
      },
      // D03-172: photos being prepared aren't counted toward the limit.
      skip: false,
    );
  });

  group('QA S03-16 AC10, notes: which file a thumbnail and the viewer '
      'decode', () {
    /// The file and decode width of the [index]th image under [scope].
    (String, int?) imageOf(WidgetTester tester, Finder scope, [int index = 0]) {
      final image = tester.widget<Image>(
        find.descendant(of: scope, matching: find.byType(Image)).at(index),
      );
      final provider = image.image;
      if (provider is ResizeImage) {
        return (
          (provider.imageProvider as FileImage).file.path,
          provider.width,
        );
      }
      return ((provider as FileImage).file.path, null);
    }

    testWidgets(
      'QA S03-16 AC10: a photo with a display copy shows it; one without '
      'shows its original, decoded at the thumbnail\'s size (96 dp) and at '
      "the viewer's width",
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final withCopy = preparedPhoto(property.id);
        final withoutCopy = PreparedPhoto(
          id: newId(),
          propertyId: property.id,
          origin: PhotoOrigin.gallery,
          fileName: 'IMG_0002.heic',
          type: PhotoType.heif,
          sizeBytes: 2000000,
          contentHash: 'e' * 64,
        );
        final rows = await photos.onEntry(property.id, entry.id, [
          withCopy,
          withoutCopy,
        ]);
        for (final row in rows) {
          await photos.app.store.save(row.originalKey!, pickedFile('x'));
        }
        await photos.app.store.save(rows[0].displayKey!, pickedFile('x'));
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await tester.ensureVisible(photoSection);
        await tester.pumpAndSettle();
        final ratio = tester.view.devicePixelRatio;
        final (firstPath, firstWidth) = imageOf(tester, thumbnail(rows[0].id));
        expect(firstPath, endsWith(rows[0].displayKey!.relativePath));
        expect(firstWidth, (96 * ratio).round());
        final (secondPath, secondWidth) = imageOf(
          tester,
          thumbnail(rows[1].id),
        );
        expect(secondPath, endsWith(rows[1].originalKey!.relativePath));
        expect(secondWidth, (96 * ratio).round());

        await openThumbnail(tester, rows[1].id);
        final page = find.byKey(ValueKey('viewer-${rows[1].id}'));
        final (viewerPath, viewerWidth) = imageOf(tester, page);
        expect(viewerPath, endsWith(rows[1].originalKey!.relativePath));
        expect(
          viewerWidth,
          (tester.view.physicalSize.width / ratio * ratio).round(),
        );
      },
    );
  });

  group("QA S03-16 AC6: the viewer's routes", () {
    testWidgets(
      'QA S03-16 AC6: the form route with no photo list shows the not-found '
      'screen; an unknown photo id opens at the first photo',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.formPhoto('nothing'));
        expect(find.byType(PhotoViewerScreen), findsNothing);
        expect(tester.takeException(), isNull);
        await goTo(tester, AppRoutes.home);
        await pushTo(tester, AppRoutes.entryPhoto(entry.id, newId()));
        expect(find.byType(PhotoViewerScreen), findsOneWidget);
        expect(find.text('1 of 2'), findsOneWidget);
      },
    );

    testWidgets(
      "QA S03-16 AC6: a deleted entry's photos aren't shown by its viewer "
      'route ("No photos yet."), and nothing can be changed',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await EntryService(
          db: photos.db,
          entries: photos.app.entries,
          entryFeatures: photos.map.links,
        ).softDelete(entry.id);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entryPhoto(entry.id, rows[0].id));
        expect(find.text('No photos yet.'), findsOneWidget);
        expect(find.byTooltip('Delete photo'), findsNothing);
        expect(find.byTooltip('Edit caption'), findsNothing);
      },
    );
  });

  group('QA S03-16 AC13 (LOG-9): Undo from the Entries list', () {
    testWidgets(
      'QA S03-16 AC13, S03-18 AC7: "Undo" after "Delete entry" brings back '
      'the entry with its photos and receipts, not the ones removed '
      'before',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ]);
        final documents = documentsOf(photos);
        final files = await documents.addAttached(
          [receipt(property.id), receipt(property.id, name: 'Old.pdf')],
          propertyId: property.id,
          entryId: entry.id,
        );
        // Removed before the entry's delete: they stay removed.
        await photos.photos.softDelete([rows[2].id]);
        await documents.softDelete(files[1].id);
        // A minute later, so the earlier removals have their own deleted_at.
        photos.app.now = photos.app.now.add(const Duration(minutes: 1));
        await photos.pump(tester);
        await goTo(tester, AppRoutes.entries);
        await tester.tap(find.byKey(ValueKey('entry-${entry.id}')));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();
        expect(
          dialogText(
            'It will no longer count toward 2026 progress. Its 2 photos and '
            '1 file are deleted with it.',
          ),
          findsOneWidget,
        );
        await tapDialog(tester, 'Delete');
        expect(find.text('Entry deleted'), findsOneWidget);
        final deleted = await photos.rowsOfEntry(entry.id);
        expect(deleted.where((r) => r.deletedAt == null), isEmpty);
        await tester.tap(find.text('Undo'));
        await tester.pumpAndSettle();
        final back = await photos.rowsOfEntry(entry.id);
        expect(
          {
            for (final r in back)
              if (r.deletedAt == null) r.id,
          },
          {rows[0].id, rows[1].id},
        );
        final docs = await photos.db.select(photos.db.documents).get();
        expect(
          {
            for (final d in docs)
              if (d.deletedAt == null) d.id,
          },
          {files[0].id},
        );
        expect(
          (await photos.app.entries.getEntry(entry.id))?.deletedAt,
          isNull,
        );
        expect(find.byKey(ValueKey('entry-${entry.id}')), findsOneWidget);
      },
    );
  });

  group('QA S03-16 AC14, S03-18 AC13: large text at 320 dp', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'QA S03-16 AC14: the Entry screen with photos and receipts, the '
        'viewer and the form at 320 dp with 2.0x text in the $name theme: '
        'no overflow, 48 dp targets',
        (tester) async {
          tester.view.physicalSize = const Size(320 * 3, 640 * 3);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final (photos, property, _) = await ranch();
          final entry = await photos.entry(property.id);
          final rows = await photos.onEntry(property.id, entry.id, [
            preparedPhoto(
              property.id,
              origin: PhotoOrigin.camera,
              takenAt: DateTime.utc(2026, 3, 14, 20),
            ),
            preparedPhoto(property.id),
          ]);
          await documentsOf(photos).addAttached(
            [
              receipt(
                property.id,
                name:
                    'A very long receipt name from the feed store in town '
                    'for March.pdf',
              ),
            ],
            propertyId: property.id,
            entryId: entry.id,
          );
          await photos.pump(tester);
          await pushTo(tester, AppRoutes.entry(entry.id));
          expect(tester.takeException(), isNull);
          await tester.dragUntilVisible(
            photoSection,
            find.byType(Scrollable).first,
            const Offset(0, -200),
          );
          await tester.pumpAndSettle();
          await expectGuidelines(tester, 'Entry screen 320 dp ($name)');
          await openThumbnail(tester, rows[0].id);
          expect(tester.takeException(), isNull);
          await tester.drag(find.byType(PageView), const Offset(0, -600));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectGuidelines(tester, 'Viewer 320 dp ($name)');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Edit entry'));
          await tester.pumpAndSettle();
          await tester.dragUntilVisible(
            photoSection,
            find.byType(Scrollable).first,
            const Offset(0, -200),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await expectGuidelines(tester, 'Form 320 dp ($name)');
        },
      );
    }
  });
}
