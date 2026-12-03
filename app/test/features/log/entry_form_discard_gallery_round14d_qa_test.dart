// QA round 14d, S03-33 AC2 and AC4 on the entry form: mixed new items
// (camera and gallery photos, camera and gallery receipt photos, a file),
// the "Edit entry" form whose saved photos never count, and the longest
// dialog at 320 dp with 2.0x text in both themes.
//
// As in the developer's tests, the fake camera gives each photo and the
// scripted intake answers each camera photo's gallery copy; the real
// mapping of `refused` and `failed` is pinned with the real intake in
// test/core/widgets/discard_gallery_chain_round14d_qa_test.dart.
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/document_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/stamped_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';

const _stay = "Photos you took are still in the phone's gallery.";
const _one =
    "1 photo you took isn't saved in the phone's gallery, so Discard "
    'deletes it.';
String _many(int n) =>
    "$n photos you took aren't saved in the phone's gallery, so Discard "
    'deletes them.';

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

/// Camera photos get [copies] in order; gallery picks get none.
void _cameraCopies(PhotoTestApp photos, List<GalleryCopyState> copies) {
  final queue = [...copies];
  photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
    photos: [
      for (final photo in picked)
        preparedPhoto(
          target.propertyId,
          origin: origin,
          name: photo.name,
          galleryCopy: origin == PhotoOrigin.camera ? queue.removeAt(0) : null,
        ),
    ],
  );
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _receipt(
  WidgetTester tester,
  PhotoTestApp photos,
  String row,
) async {
  if (row == 'Take photo') {
    photos.cameraGives('receipt.jpg');
  } else {
    photos.galleryGives(['receipt.jpg']);
  }
  await _tapButton(tester, 'Add receipt photo');
  await tester.tap(find.text(row));
  await tester.pumpAndSettle();
}

/// Lets a snackbar go, so it doesn't cover the next button.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 10));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

/// Adds, on the open form: a gallery photo, a camera photo with
/// [photoCopies]' copies in order, a gallery receipt photo, two camera
/// receipts whose copies are [receiptCopy], and a PDF.
Future<void> _mixed(
  WidgetTester tester,
  PhotoTestApp photos,
  List<GalleryCopyState> photoCopies,
  GalleryCopyState receiptCopy,
) async {
  _cameraCopies(photos, photoCopies);
  photos.galleryGives(['a.jpg']);
  await addPhotosVia(tester, 'Choose from gallery');
  await _settle(tester);
  for (var i = 0; i < photoCopies.length; i++) {
    photos.cameraGives('c$i.jpg');
    await addPhotosVia(tester, 'Take photo');
    await _settle(tester);
  }
  await _receipt(tester, photos, 'Choose from gallery');
  await _settle(tester);
  photos.attachments.cameraGalleryCopy = receiptCopy;
  await _receipt(tester, photos, 'Take photo');
  await _settle(tester);
  await _receipt(tester, photos, 'Take photo');
  await _settle(tester);
  photos.app.picker.nextFiles = [pickedFile('Invoice.pdf')];
  await _tapButton(tester, 'Attach files');
  await _settle(tester);
}

void main() {
  group('QA S03-33 AC2: mixed new items on the entry form', () {
    testWidgets(
      'QA S03-33 AC2: a gallery photo, camera photos saved and failed, a '
      'gallery receipt photo, two failed camera receipts and a PDF: '
      '"Discard 3 new photos and 4 files?" with the sentence for 3, exactly',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _mixed(tester, photos, [
          GalleryCopyState.saved,
          GalleryCopyState.failed,
        ], GalleryCopyState.failed);
        await _back(tester);
        expect(_inDialog('Discard 3 new photos and 4 files?'), findsOneWidget);
        expect(
          _inDialog("They haven't been saved with the entry. ${_many(3)}"),
          findsOneWidget,
        );
        await tester.tap(_inDialog('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(photos.intake.discarded, hasLength(3));
        expect(photos.attachments.discarded, hasLength(4));
      },
    );

    testWidgets('QA S03-33 AC2: the same with every camera copy saved: the old '
        'sentence; the gallery-picked items add nothing', (tester) async {
      final (photos, _, key) = await _ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _mixed(tester, photos, [
        GalleryCopyState.saved,
      ], GalleryCopyState.saved);
      await _back(tester);
      expect(_inDialog('Discard 2 new photos and 4 files?'), findsOneWidget);
      expect(
        _inDialog("They haven't been saved with the entry. $_stay"),
        findsOneWidget,
      );
    });

    testWidgets(
      'QA S03-33 AC2: a gallery receipt photo alone: "Discard 1 new file?" '
      'with no gallery sentence',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _receipt(tester, photos, 'Choose from gallery');
        await _back(tester);
        expect(_inDialog('Discard 1 new file?'), findsOneWidget);
        expect(
          _inDialog("It hasn't been saved with the entry."),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA S03-33 AC2: a failed camera photo deleted in the viewer before '
      'Back no longer counts',
      (tester) async {
        final (photos, _, key) = await _ranch();
        _cameraCopies(photos, [
          GalleryCopyState.saved,
          GalleryCopyState.failed,
        ]);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        for (final name in ['a.jpg', 'b.jpg']) {
          photos.cameraGives(name);
          await addPhotosVia(tester, 'Take photo');
          await _settle(tester);
        }
        await _back(tester);
        expect(
          _inDialog("They haven't been saved with the entry. $_one"),
          findsOneWidget,
        );
        await tester.tap(_inDialog('Keep editing'));
        await tester.pumpAndSettle();
        final second = find.byType(PhotoThumbnail).at(1);
        await tester.ensureVisible(second);
        await tester.pumpAndSettle();
        await tester.tap(second);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(
          _inDialog('It will be removed from this entry.'),
          findsOneWidget,
          reason: 'the failed copy: no "copy stays"',
        );
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        // The viewer stays on the photo left; back to the form.
        await _back(tester);
        expect(find.byType(PhotoThumbnail), findsOneWidget);
        await _back(tester);
        expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
        expect(
          _inDialog("It hasn't been saved with the entry. $_stay"),
          findsOneWidget,
        );
      },
    );
  });

  group('QA S03-33 AC2: "Edit entry": the saved items never count', () {
    Future<(PhotoTestApp, String)> entryWithFailedCopies() async {
      final (photos, property, _) = await _ranch();
      final entry = await photos.entry(property.id);
      await photos.onEntry(property.id, entry.id, [
        preparedPhoto(
          property.id,
          origin: PhotoOrigin.camera,
          galleryCopy: GalleryCopyState.failed,
        ),
      ]);
      await DocumentRepository(
        photos.db,
        clock: photos.app.clock,
        currentUserId: () async => 'local:test-user',
      ).addAttached(
        [
          PreparedDocument(
            id: newId(),
            propertyId: property.id,
            kind: DocumentKind.receipt,
            fileName: 'Receipt 2026-03-14 1542.jpg',
            mimeType: 'image/jpeg',
            sizeBytes: 1200000,
            contentHash: null,
            galleryCopy: GalleryCopyState.failed,
          ),
        ],
        propertyId: property.id,
        entryId: entry.id,
      );
      return (photos, entry.id);
    }

    Future<void> openEdit(WidgetTester tester, String entryId) async {
      await pushTo(tester, AppRoutes.entry(entryId));
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'QA S03-33 AC2: a saved camera photo and receipt whose copies failed, '
      'and a new camera photo saved: the old sentence',
      (tester) async {
        final (photos, entryId) = await entryWithFailedCopies();
        _cameraCopies(photos, [GalleryCopyState.saved]);
        await photos.pump(tester);
        await openEdit(tester, entryId);
        photos.cameraGives('new.jpg');
        await addPhotosVia(tester, 'Take photo');
        await _back(tester);
        expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
        expect(
          _inDialog("It hasn't been saved with the entry. $_stay"),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA S03-33 AC2: the same entry with only a new gallery photo: no '
      'gallery sentence',
      (tester) async {
        final (photos, entryId) = await entryWithFailedCopies();
        await photos.pump(tester);
        await openEdit(tester, entryId);
        photos.galleryGives(['g.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        await _back(tester);
        expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
        expect(
          _inDialog("It hasn't been saved with the entry."),
          findsOneWidget,
        );
      },
    );
  });

  group("QA S03-33 AC3: Property details' documents", () {
    for (final (copy, text) in [
      (GalleryCopyState.failed, 'It will be removed from Home Ranch.'),
      (
        GalleryCopyState.saved,
        "It will be removed from Home Ranch. The copy in the phone's gallery "
            'stays.',
      ),
    ]) {
      testWidgets(
        'QA S03-33 AC3: "Remove" on a document photo taken with the camera, '
        'its copy ${copy.name}: '
        '${copy == GalleryCopyState.saved ? 'the copy stays' : 'no gallery sentence'}',
        (tester) async {
          final photos = PhotoTestApp();
          final property = await photos.map.property('Home Ranch');
          final row =
              (await DocumentRepository(
                    photos.db,
                    clock: photos.app.clock,
                    currentUserId: () async => 'local:test-user',
                  ).addAttached([
                    PreparedDocument(
                      id: newId(),
                      propertyId: property.id,
                      kind: DocumentKind.letter,
                      fileName: 'Letter 2026-03-14 1542.jpg',
                      mimeType: 'image/jpeg',
                      sizeBytes: 1200000,
                      contentHash: null,
                      galleryCopy: copy,
                    ),
                  ], propertyId: property.id))
                  .single;
          useScreenSize(tester);
          await photos.pump(tester);
          await tapHomeMenu(tester, 'Property details');
          final menu = find.descendant(
            of: find.byKey(ValueKey('document-${row.id}')),
            matching: find.byTooltip('File options'),
          );
          await tester.scrollUntilVisible(menu, 200);
          await tester.pumpAndSettle();
          await tester.tap(menu);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Remove').last);
          await tester.pumpAndSettle();
          expect(_inDialog(text), findsOneWidget);
        },
      );
    }
  });

  group('QA S03-33 AC4: the longest dialog with large text', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets('QA S03-33 AC4: "Discard 3 new photos and 4 files?" with the '
          'sentence for 3 at 320 dp with 2.0x text in the $name theme: no '
          'overflow, the whole text laid out, "Keep editing" and "Discard" '
          'reachable, the guidelines met', (tester) async {
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _mixed(tester, photos, [
          GalleryCopyState.saved,
          GalleryCopyState.failed,
        ], GalleryCopyState.failed);
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        await tester.pumpAndSettle();
        await _back(tester);
        expect(tester.takeException(), isNull);
        final content = _inDialog(
          "They haven't been saved with the entry. ${_many(3)}",
        );
        expect(content, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(content);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          tester.getRect(find.byType(AlertDialog)).left,
          greaterThanOrEqualTo(0),
        );
        expect(
          tester.getRect(find.byType(AlertDialog)).right,
          lessThanOrEqualTo(320),
        );
        await expectGuidelines(tester, 'discard dialog QA ($name)');
        for (final label in ['Keep editing', 'Discard']) {
          final button = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, label),
          );
          await tester.ensureVisible(button);
          await tester.pumpAndSettle();
          final rect = tester.getRect(button);
          expect(rect.top, greaterThanOrEqualTo(0), reason: label);
          expect(rect.bottom, lessThanOrEqualTo(640), reason: label);
          expect(rect.height, greaterThanOrEqualTo(48), reason: label);
        }
        await tester.tap(_inDialog('Keep editing'));
        await tester.pumpAndSettle();
        expect(find.byType(PhotoSection), findsOneWidget, reason: 'open');
        await _back(tester);
        final discard = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Discard'),
        );
        await tester.ensureVisible(discard);
        await tester.pumpAndSettle();
        await tester.tap(discard);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(photos.intake.discarded, hasLength(3));
        expect(photos.attachments.discarded, hasLength(4));
      });
    }
  });
}
