// S03-18 AC1 to AC8 and AC13 on the entry form and the Entry screen, with
// fake pickers, a fake attachment service and a fake opener.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';
import 'package:wildlife_plan_tracker/core/widgets/documents_section.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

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

DocumentRepository documentsOf(PhotoTestApp photos) => DocumentRepository(
  photos.db,
  clock: photos.app.clock,
  currentUserId: () async => 'local:test-user',
);

PreparedDocument receipt(
  String propertyId, {
  String name = 'Feed store.pdf',
  DocumentKind kind = DocumentKind.receipt,
  bool camera = false,
}) => PreparedDocument(
  id: newId(),
  propertyId: propertyId,
  kind: kind,
  fileName: name,
  mimeType: name.endsWith('.jpg') ? 'image/jpeg' : 'application/pdf',
  sizeBytes: 1200000,
  contentHash: null,
  galleryCopy: camera ? GalleryCopyState.saved : null,
);

Finder get receiptsSection =>
    find.byKey(const ValueKey('documents-Receipts and documents'));

Finder dialogText(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester, String documentId) async {
  final menu = find.descendant(
    of: find.byKey(ValueKey('document-$documentId')),
    matching: find.byTooltip('File options'),
  );
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

Future<List<Document>> rowsOf(PhotoTestApp photos) =>
    photos.db.select(photos.db.documents).get();

void main() {
  group('S03-18 AC1 and AC2: the entry form', () {
    testWidgets(
      'S03-18 AC1: below "Photos", "Receipts and documents" has "Add receipt photo" and "Attach files"; rows show the name, "Receipt · 1.2 MB", a thumbnail or icon, and "File options"',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await tester.ensureVisible(receiptsSection);
        expect(
          tester.getTopLeft(receiptsSection).dy,
          greaterThan(tester.getTopLeft(photoSection).dy),
        );
        expect(find.text('Receipts and documents'), findsOneWidget);
        photos.cameraGives('IMG_0001.jpg');
        await tapButton(tester, 'Add receipt photo');
        await tester.tap(find.text('Take photo'));
        await tester.pumpAndSettle();
        photos.app.picker.nextFiles = [
          pickedFile('Invoice.pdf', size: 1200000),
        ];
        await tapButton(tester, 'Attach files');
        expect(photos.app.picker.requests.last.allowMultiple, isTrue);
        expect(
          photos.app.picker.requests.last.extensions,
          containsAll(['pdf', 'docx', 'jpg', 'heic', 'tiff']),
        );
        final receiptName = 'Receipt ${_receiptStamp()}.jpg';
        expect(find.text(receiptName), findsOneWidget);
        expect(find.text('Invoice.pdf'), findsOneWidget);
        expect(find.text('Receipt · 1.2 MB'), findsNWidgets(2));
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsOneWidget);
        expect(find.byTooltip('File options'), findsNWidgets(2));
        // Receipts never appear among the photos (AC6).
        expect(find.byType(PhotoThumbnail), findsNothing);
      },
    );

    testWidgets(
      "S03-18 AC2: Save stores the receipts with the entry, in the entry's transaction",
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.app.picker.nextFiles = [pickedFile('Invoice.pdf')];
        await tapButton(tester, 'Attach files');
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        final entry =
            (await photos.db.select(photos.db.logEntries).get()).single;
        final row = (await rowsOf(photos)).single;
        expect(row.logEntryId, entry.id);
        expect(row.kind, DocumentKind.receipt);
        expect(row.fileName, 'Invoice.pdf');
      },
    );
  });

  group('S03-18 AC3: "File options"', () {
    testWidgets(
      'S03-18 AC3: the kinds with the current one checked, and "Remove"; choosing a kind changes it, on the form until Save',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.app.picker.nextFiles = [pickedFile('Contract.pdf')];
        await tapButton(tester, 'Attach files');
        final id = tester.widget<DocumentRow>(find.byType(DocumentRow)).item.id;
        await openMenu(tester, id);
        for (final label in [
          'Receipt',
          'Letter or correspondence',
          'Other',
          'Remove',
        ]) {
          expect(find.text(label), findsWidgets, reason: label);
        }
        final checked = tester.widget<CheckedPopupMenuItem<Object>>(
          find.widgetWithText(CheckedPopupMenuItem<Object>, 'Receipt'),
        );
        expect(checked.checked, isTrue);
        await tester.tap(find.text('Other').last);
        await tester.pumpAndSettle();
        expect(find.text('Other · 2.4 MB'), findsOneWidget);
        expect(await rowsOf(photos), isEmpty);
      },
    );

    testWidgets(
      'S03-18 AC3: "Remove" asks "Remove Contract.pdf?"; a camera receipt adds the gallery line',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.app.picker.nextFiles = [pickedFile('Contract.pdf')];
        await tapButton(tester, 'Attach files');
        final id = tester.widget<DocumentRow>(find.byType(DocumentRow)).item.id;
        await openMenu(tester, id);
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(dialogText('Remove Contract.pdf?'), findsOneWidget);
        expect(
          dialogText('It will be removed from this entry.'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();
        expect(find.text('Contract.pdf'), findsNothing);
        expect(photos.attachments.discarded, hasLength(1));

        photos.cameraGives('IMG.jpg');
        await tapButton(tester, 'Add receipt photo');
        await tester.tap(find.text('Take photo'));
        await tester.pumpAndSettle();
        final cameraId = tester
            .widget<DocumentRow>(find.byType(DocumentRow))
            .item
            .id;
        await openMenu(tester, cameraId);
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(
          dialogText(
            "It will be removed from this entry. The copy in the phone's gallery stays.",
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('S03-18 AC4: limits', () {
    testWidgets(
      'S03-18 AC4: an 11th file gives "An entry can have up to 10 receipts and documents." and nothing from that pick is attached',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.app.picker.nextFiles = [
          for (var i = 0; i < 9; i++) pickedFile('f$i.pdf'),
        ];
        await tapButton(tester, 'Attach files');
        photos.app.picker.nextFiles = [
          pickedFile('a.pdf'),
          pickedFile('b.pdf'),
        ];
        await tapButton(tester, 'Attach files');
        expect(
          find.text('An entry can have up to 10 receipts and documents.'),
          findsOneWidget,
        );
        expect(find.byType(DocumentRow), findsNWidgets(9));
      },
    );
  });

  group('S03-18 AC5 to AC7: the Entry screen', () {
    Future<(PhotoTestApp, LogEntry, List<Document>)> entryWithFiles({
      bool withPhotos = true,
    }) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      if (withPhotos) {
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(property.id),
          preparedPhoto(property.id),
        ]);
      }
      final rows = await documentsOf(photos).addAttached(
        [
          receipt(
            property.id,
            name: 'Receipt 2026-03-14 1542.jpg',
            camera: true,
          ),
          receipt(property.id),
        ],
        propertyId: property.id,
        entryId: entry.id,
      );
      return (photos, entry, rows);
    }

    testWidgets(
      'S03-18 AC5: the rows are listed; tapping one opens it in another app; "No app" gives S02-10 AC7\'s message',
      (tester) async {
        final (photos, entry, rows) = await entryWithFiles();
        await photos.app.store.save(rows[1].fileKey!, pickedFile('x.pdf'));
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        expect(receiptsSection, findsOneWidget);
        await tester.ensureVisible(find.text('Feed store.pdf'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Feed store.pdf'));
        await tester.pumpAndSettle();
        expect(photos.app.opener.calls.single.mimeType, 'application/pdf');
        photos.app.opener.result = DocumentOpenResult.noAppToOpen;
        await tester.tap(find.text('Feed store.pdf'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'No app on this phone can open PDF files. Install one from the Play Store and try again.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets("S03-18 AC5: with none, the section isn't shown", (
      tester,
    ) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(receiptsSection, findsNothing);
    });

    testWidgets(
      'S03-18 AC6: an entry with 2 photos and a receipt photo says "2 photos"; the receipt is only under "Receipts and documents"',
      (tester) async {
        final (photos, entry, _) = await entryWithFiles();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        expect(find.text('2 photos'), findsOneWidget);
        expect(find.byType(PhotoThumbnail), findsNWidgets(2));
        expect(
          find.descendant(
            of: receiptsSection,
            matching: find.text('Receipt 2026-03-14 1542.jpg'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-18 AC7: "Delete entry" reads "Its 2 photos and 2 files are deleted with it." and the gallery line, counting receipt photos',
      (tester) async {
        final (photos, entry, _) = await entryWithFiles();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();
        expect(
          dialogText(
            'It will no longer count toward 2026 progress. Its 2 photos and 2 '
            "files are deleted with it. Copies in the phone's gallery stay.",
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        final rows = await rowsOf(photos);
        expect(rows.every((r) => r.deletedAt != null), isTrue);
      },
    );

    testWidgets(
      'S03-18 AC7: without photos, "Its 1 file is deleted with it."',
      (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.entry(property.id);
        await documentsOf(photos).addAttached(
          [receipt(property.id)],
          propertyId: property.id,
          entryId: entry.id,
        );
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();
        expect(
          dialogText(
            'It will no longer count toward 2026 progress. Its 1 file is deleted with it.',
          ),
          findsOneWidget,
        );
      },
    );

    // QA Sprint 6 round 9 (2026-12-11): S06-22 moved the documents
    // section's two open texts to `plan_document.dart`; the Entry screen
    // still says them in the same words.
    group('QA S06-22 (round 9): the documents section\'s open texts', () {
      testWidgets('QA S06-22 AC1 (round 9): a file not on this phone, the '
          'opener\'s "file not found" and any other failure say the '
          'documents section\'s words on the Entry screen', (tester) async {
        final (photos, entry, rows) = await entryWithFiles(withPhotos: false);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        const notOnPhone = 'This file is no longer on this phone.';
        const failed = "This file couldn't be opened.";
        Future<void> tapFile(String expected) async {
          await tester.ensureVisible(find.text('Feed store.pdf'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Feed store.pdf'));
          await tester.pumpAndSettle();
          expect(find.text(expected), findsOneWidget);
          for (final other in [notOnPhone, failed]) {
            if (other != expected) expect(find.text(other), findsNothing);
          }
          ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
              .removeCurrentSnackBar();
          await tester.pumpAndSettle();
        }

        // Not stored: the opener isn't asked.
        await tapFile(notOnPhone);
        expect(photos.app.opener.calls, isEmpty);

        await photos.app.store.save(rows[1].fileKey!, pickedFile('x.pdf'));
        photos.app.opener.result = DocumentOpenResult.fileNotFound;
        await tapFile(notOnPhone);
        photos.app.opener.result = DocumentOpenResult.failed;
        await tapFile(failed);
        expect(photos.app.opener.calls, hasLength(2));
      });
    });
  });

  group('S03-18 AC8: leaving with new files', () {
    testWidgets(
      'S03-18 AC8: "Discard 1 new photo and 1 file?"; "Discard 1 new file?"; Discard deletes the copies',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.app.picker.nextFiles = [pickedFile('Invoice.pdf')];
        await tapButton(tester, 'Attach files');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(dialogText('Discard 1 new file?'), findsOneWidget);
        expect(
          dialogText("It hasn't been saved with the entry."),
          findsOneWidget,
        );
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        photos.galleryGives(['a.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        photos.cameraGives('r.jpg');
        await tapButton(tester, 'Add receipt photo');
        await tester.tap(find.text('Take photo'));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(dialogText('Discard 1 new photo and 2 files?'), findsOneWidget);
        expect(
          dialogText(
            "They haven't been saved with the entry. Photos you took are still in the phone's gallery.",
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(photos.attachments.discarded, hasLength(2));
        expect(photos.intake.discarded, hasLength(1));
        expect(await rowsOf(photos), isEmpty);
      },
    );
  });

  group('S03-18 AC13: checks', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-18 AC13: the entry\'s section meets the guidelines in the $name theme',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final (photos, property, key) = await ranch();
          final entry = await photos.entry(property.id);
          await documentsOf(photos).addAttached(
            [
              receipt(property.id),
              receipt(
                property.id,
                name: 'Letter.pdf',
                kind: DocumentKind.letter,
              ),
            ],
            propertyId: property.id,
            entryId: entry.id,
          );
          await photos.pump(tester);
          await pushTo(tester, AppRoutes.entry(entry.id));
          await tester.ensureVisible(receiptsSection);
          await tester.pumpAndSettle();
          await expectGuidelines(tester, 'Entry screen documents ($name)');
          await tester.pageBack();
          await tester.pumpAndSettle();
          await pushTo(tester, AppRoutes.logPractice(key));
          photos.app.picker.nextFiles = [pickedFile('Invoice.pdf')];
          await tapButton(tester, 'Attach files');
          await tester.ensureVisible(receiptsSection);
          await tester.pumpAndSettle();
          await expectGuidelines(tester, 'Form documents ($name)');
        },
      );
    }
  });
}

/// The fake service's camera time, Mar 14, 2026 20:42:07 UTC, as the app
/// names a receipt by it, in local time: "2026-03-14 2042" in UTC.
// QA round 9 (2026-12-18): the date is read in local time too, as the app
// reads it (that moment is Mar 15 in Australia/Sydney); it was "2026-03-14"
// in every zone.
String _receiptStamp() {
  final t = DateTime.utc(2026, 3, 14, 20, 42, 7).toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}${two(t.minute)}';
}
