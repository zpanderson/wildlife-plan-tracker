// The developer's tests for QA round 12b's defects on the entry form and a
// feature's sheet: D03-170 (leaving while Save waits), D03-171 (an edit
// that changes nothing), D03-172 (photos being prepared count toward the
// 20), D03-173 (they count in the discard dialog) and D03-174 (the remove
// dialog scrolls).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

Future<(PhotoTestApp, Property, String)> _ranch() async {
  final photos = PhotoTestApp();
  final property = await photos.map.property('Home Ranch');
  final (_, practices) = await photos.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
  );
  return (photos, property, practices.first.practiceKey);
}

DocumentRepository _documents(PhotoTestApp photos) => DocumentRepository(
  photos.db,
  clock: photos.app.clock,
  currentUserId: () async => 'local:test-user',
);

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// "Add photos", then [row], with the progress indicators spinning.
Future<void> _pickWhileSpinning(WidgetTester tester, String row) async {
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
  await tester.tap(find.text(row));
  await _frames(tester);
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> _editEntry(WidgetTester tester, String entryId) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.tap(find.byTooltip('Edit entry'));
  await tester.pumpAndSettle();
}

Future<void> _openMenu(WidgetTester tester, String documentId) async {
  final menu = find.descendant(
    of: find.byKey(ValueKey('document-$documentId')),
    matching: find.byTooltip('File options'),
  );
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

void main() {
  group('D03-170: leaving while Save waits for photos', () {
    testWidgets(
      'S03-16 AC2, AC5 (D03-170; S04-25 AC2): back while "Saving photos…" '
      'asks nothing, shows "Saving… The form closes when the entry is '
      'saved." and leaves the form open; the save then stores the entry '
      'with its photos, discards no file and closes the form once',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await _frames(tester);
        expect(
          find.widgetWithText(FilledButton, 'Saving photos…'),
          findsOneWidget,
        );

        await tester.pageBack();
        await _frames(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.widgetWithText(FilledButton, 'Saving photos…'),
          findsOneWidget,
          reason: 'still open',
        );
        // Changed on 2026-12-05 for S04-25 AC2: Back was refused silently;
        // it now says why.
        expect(
          find.text('Saving… The form closes when the entry is saved.'),
          findsOneWidget,
        );

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        final entries = await photos.db.select(photos.db.logEntries).get();
        expect(entries, hasLength(1));
        expect(await photos.rowsOfEntry(entries.single.id), hasLength(2));
        expect(photos.intake.discarded, isEmpty);
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'S03-16 AC5 (D03-170): once Discard is chosen while photos are being '
      'prepared, the form closes at once (S04-47 AC4), so no Save can '
      'follow; the photo is deleted once it is ready and nothing is saved',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.pageBack();
        await _frames(tester);
        await tester.tap(_inDialog('Discard'));
        await _frames(tester);

        // Changed on 2026-12-05 for S04-47 AC4 (observation 86): the form
        // waited for the photo with Save disabled; it now closes at once,
        // before the photo is ready, so there is no Save left to tap.
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(find.widgetWithText(FilledButton, 'Save'), findsNothing);
        expect(photos.intake.discarded, isEmpty, reason: 'not ready yet');
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
        expect(await photos.db.select(photos.db.photos).get(), isEmpty);
        expect(photos.intake.discarded, hasLength(1));
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('D03-171: an edit that changes nothing', () {
    testWidgets(
      'S03-16 AC4 (D03-171): a caption set and then cleared again, then '
      'Save: nothing written and no "Entry updated"',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await _editEntry(tester, entry.id);
        await tester.ensureVisible(thumbnail(rows[0].id));
        await tester.pumpAndSettle();
        await tester.tap(thumbnail(rows[0].id));
        await tester.pumpAndSettle();
        for (final caption in ['North gate', '']) {
          await tester.tap(find.byTooltip('Edit caption'));
          await tester.pumpAndSettle();
          await tester.enterText(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            ),
            caption,
          );
          await tester.tap(find.widgetWithText(TextButton, 'Save').last);
          await tester.pumpAndSettle();
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        final after = (await photos.rowsOfEntry(entry.id)).single;
        expect(after.caption, isNull);
        expect(after.updatedAt, rows[0].updatedAt);
        expect(find.text('Entry updated'), findsNothing);
      },
    );

    testWidgets('S03-18 AC3 (D03-171): a receipt\'s kind set to "Letter or '
        'correspondence" and back to "Receipt" on the edit form, then Save: '
        'nothing written and no "Entry updated"', (tester) async {
      final (photos, property, _) = await _ranch();
      final entry = await photos.entry(property.id);
      final row = (await _documents(photos).addAttached(
        [
          PreparedDocument(
            id: newId(),
            propertyId: property.id,
            kind: DocumentKind.receipt,
            fileName: 'Feed store.pdf',
            mimeType: 'application/pdf',
            sizeBytes: 1200,
            contentHash: null,
          ),
        ],
        propertyId: property.id,
        entryId: entry.id,
      )).single;
      await photos.pump(tester);
      await _editEntry(tester, entry.id);
      for (final kind in ['Letter or correspondence', 'Receipt']) {
        await _openMenu(tester, row.id);
        await tester.tap(find.text(kind).last);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();

      final after = await (photos.db.select(
        photos.db.documents,
      )..where((d) => d.id.equals(row.id))).getSingle();
      expect(after.kind, DocumentKind.receipt);
      expect(after.updatedAt, row.updatedAt);
      expect(find.text('Entry updated'), findsNothing);
    });
  });

  group('D03-172: photos being prepared count toward the 20', () {
    testWidgets('S03-16 AC1, AC2 (D03-172): with 17 saved photos and 2 being '
        'prepared, the gallery is offered 1 more; with 18 and 2, the sheet '
        'says "An entry can have up to 20 photos." and offers nothing', (
      tester,
    ) async {
      final (photos, property, _) = await _ranch();
      final entry = await photos.entry(property.id);
      final saved = await photos.onEntry(property.id, entry.id, [
        for (var i = 0; i < 17; i++) preparedPhoto(property.id),
      ]);
      await photos.pump(tester);
      await _editEntry(tester, entry.id);
      photos.intake.hold = Completer<void>();
      photos.galleryGives(['a.jpg', 'b.jpg']);
      await _pickWhileSpinning(tester, 'Choose from gallery');
      photos.galleryGives(['c.jpg']);
      await _pickWhileSpinning(tester, 'Choose from gallery');
      expect(photos.source.galleryLimits, [3, 1]);

      // Now 17 saved and 3 being prepared: full.
      final button = find.widgetWithText(OutlinedButton, 'Add photos');
      await tester.ensureVisible(button);
      await _frames(tester);
      await tester.tap(button);
      await _frames(tester);
      expect(find.text('An entry can have up to 20 photos.'), findsOneWidget);
      expect(
        tester
            .widget<ListTile>(
              find.widgetWithText(ListTile, 'Choose from gallery'),
            )
            .enabled,
        isFalse,
      );
      await tester.tapAt(const Offset(10, 10));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PhotoThumbnail), findsNWidgets(20));
      expect(saved, hasLength(17));
    });

    testWidgets(
      'S03-17 AC2 (D03-172): when the feature fills while its photos are '
      'being prepared, they are refused with S03-14 AC9\'s message, their '
      'files deleted, and nothing is thrown',
      (tester) async {
        final photos = PhotoTestApp();
        final property = await photos.map.property('Home Ranch');
        final feeder = await photos.map.feeder(
          property.id,
          'Feeder 4',
          at: gp(30.751024, -98.675413),
        );
        await photos.photos.addAll([
          for (var i = 0; i < 18; i++) preparedPhoto(property.id),
        ], featureId: feeder.id);
        await photos.pump(tester);
        await openMapTab(tester);
        photos.map.surface.tapFeature(feeder.id);
        await tester.pumpAndSettle();
        final sheet = find.byType(FeatureSheet);
        final add = find.descendant(
          of: sheet,
          matching: find.widgetWithText(OutlinedButton, 'Add photos'),
        );
        await tester.scrollUntilVisible(
          add,
          100,
          scrollable: find
              .descendant(of: sheet, matching: find.byType(Scrollable))
              .first,
        );
        await tester.pumpAndSettle();
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await tester.tap(add);
        await _frames(tester);
        await tester.tap(find.text('Choose from gallery'));
        await _frames(tester);
        // Another write fills the feature meanwhile.
        await photos.photos.addAll([
          for (var i = 0; i < 2; i++) preparedPhoto(property.id),
        ], featureId: feeder.id);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.text(
            'A map feature can have up to 20 photos, so 2 weren\'t '
            'added.',
          ),
          findsOneWidget,
        );
        expect(photos.intake.discarded, hasLength(2));
        final live =
            (await (photos.db.select(
              photos.db.photos,
            )..where((p) => p.mapFeatureId.equals(feeder.id))).get()).where(
              (row) => row.deletedAt == null,
            );
        expect(live, hasLength(20));
      },
    );
  });

  group('D03-173: the discard dialog counts photos being prepared', () {
    testWidgets(
      'S03-16 AC5 (D03-173): back while a camera photo is being prepared '
      'asks "Discard 1 new photo?" with the gallery sentence',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.cameraGives('camera.jpg');
        await _pickWhileSpinning(tester, 'Take photo');
        await tester.pageBack();
        await _frames(tester);

        expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
        // S03-33: the photo's gallery copy isn't known yet while it is
        // being prepared, so it counts as not saved (AC1's sentence for 1).
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining(
              "1 photo you took isn't saved in the phone's gallery, so "
              'Discard deletes it.',
            ),
          ),
          findsOneWidget,
        );
        await tester.tap(_inDialog('Keep editing'));
        await _frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.byType(PhotoSection), findsOneWidget, reason: 'open');
      },
    );
  });

  group('D03-174: the remove dialog with large text', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-18 AC3, AC13 (D03-174): on the entry form at 320 dp with 2.0x '
        'text in the $name theme, "Remove <long name>?" scrolls, nothing '
        'overflows, and "Remove" can be tapped',
        (tester) async {
          tester.view.physicalSize = const Size(320 * 3, 640 * 3);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final (photos, property, _) = await _ranch();
          final entry = await photos.entry(property.id);
          final row = (await _documents(photos).addAttached(
            [
              PreparedDocument(
                id: newId(),
                propertyId: property.id,
                kind: DocumentKind.receipt,
                fileName:
                    'Receipt from the Llano County feed and supply store '
                    'for the spring feeder refill.pdf',
                mimeType: 'application/pdf',
                sizeBytes: 1200,
                contentHash: null,
                galleryCopy: GalleryCopyState.saved,
              ),
            ],
            propertyId: property.id,
            entryId: entry.id,
          )).single;
          await photos.pump(tester);
          await _editEntry(tester, entry.id);
          await _openMenu(tester, row.id);
          await tester.tap(find.text('Remove').last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final remove = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Remove'),
          );
          expect(tester.getRect(remove).bottom, lessThanOrEqualTo(640));
          await tester.tap(remove);
          await tester.pumpAndSettle();
          expect(find.byKey(ValueKey('document-${row.id}')), findsNothing);
        },
      );
    }
  });
}
