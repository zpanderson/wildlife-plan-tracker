// S03-33 AC2 to AC4 on the entry form and the Entry screen: the discard
// dialog says photos are in the phone's gallery only when their copies were
// saved there, and the other dialogs say a copy stays only when one does.
//
// The fake camera gives each photo; the gallery saver's answer for each
// camera photo is scripted at the intake, which maps `refused` and `failed`
// to a `failed` copy as the real intake does (S03-15 AC16, pinned by
// photo_intake_test.dart). Camera receipts take theirs from the fake
// attachment service.
import 'dart:async';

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
import 'package:wildlife_plan_tracker/core/platform/gallery_saver.dart';
import 'package:wildlife_plan_tracker/core/widgets/documents_section.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

const _one =
    "1 photo you took isn't saved in the phone's gallery, so Discard "
    'deletes it.';
const _two =
    "2 photos you took aren't saved in the phone's gallery, so Discard "
    'deletes them.';
const _stay = "Photos you took are still in the phone's gallery.";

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

/// The gallery saver answers [results] for the next camera photos, one per
/// pick, in order; gallery picks get no copy, as S03-15 AC15 has it.
void _gallerySaverAnswers(
  PhotoTestApp photos,
  List<GallerySaveResult> results,
) {
  final queue = [...results];
  photos.intake.next = (picked, target, origin) {
    if (origin != PhotoOrigin.camera) {
      return PhotoIntakeResult(
        photos: [
          for (final photo in picked)
            preparedPhoto(target.propertyId, name: photo.name),
        ],
      );
    }
    final result = queue.removeAt(0);
    return PhotoIntakeResult(
      photos: [
        for (final photo in picked)
          preparedPhoto(
            target.propertyId,
            origin: PhotoOrigin.camera,
            name: photo.name,
            galleryCopy: result == GallerySaveResult.saved
                ? GalleryCopyState.saved
                : GalleryCopyState.failed,
          ),
      ],
      galleryRefused: result == GallerySaveResult.refused,
      galleryFailed: result == GallerySaveResult.failed,
    );
  };
}

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> _tapDialog(WidgetTester tester, String label) async {
  await tester.tap(_inDialog(label));
  await tester.pumpAndSettle();
}

Future<void> _openForm(WidgetTester tester, String practiceKey) =>
    pushTo(tester, AppRoutes.logPractice(practiceKey));

Future<void> _takePhoto(WidgetTester tester, PhotoTestApp photos) async {
  photos.cameraGives('camera.jpg');
  await addPhotosVia(tester, 'Take photo');
}

Future<void> _takeReceipt(WidgetTester tester, PhotoTestApp photos) async {
  photos.cameraGives('receipt.jpg');
  await _tapButton(tester, 'Add receipt photo');
  await tester.tap(find.text('Take photo'));
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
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

Future<void> _back(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

/// The discard dialog's text, read whole.
String _dialogContent(WidgetTester tester) {
  final texts = [
    for (final element
        in find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Text),
            )
            .evaluate())
      (element.widget as Text).data,
  ];
  return texts.firstWhere(
    (text) => text != null && text.contains('saved with the entry'),
    orElse: () => 'no content in $texts',
  )!;
}

void main() {
  group('S03-33 AC2: the discard dialog on the entry form', () {
    testWidgets(
      'S03-33 AC2: one camera photo whose copy failed: "Discard 1 new '
      'photo?" with the sentence for 1; Keep editing stays; Discard deletes '
      'it and closes',
      (tester) async {
        final (photos, _, key) = await _ranch();
        _gallerySaverAnswers(photos, [GallerySaveResult.failed]);
        await photos.pump(tester);
        await _openForm(tester, key);
        await _takePhoto(tester, photos);
        await _back(tester);
        expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
        expect(
          _inDialog("It hasn't been saved with the entry. $_one"),
          findsOneWidget,
        );
        await _tapDialog(tester, 'Keep editing');
        expect(find.byType(PhotoThumbnail), findsOneWidget);
        await _back(tester);
        await _tapDialog(tester, 'Discard');
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(photos.intake.discarded, hasLength(1));
        expect(await photos.db.select(photos.db.photos).get(), isEmpty);
      },
    );

    testWidgets(
      'S03-33 AC2: three camera photos, the first copy saved and the next '
      'two refused: the sentence for 2, alone',
      (tester) async {
        final (photos, _, key) = await _ranch();
        _gallerySaverAnswers(photos, [
          GallerySaveResult.saved,
          GallerySaveResult.refused,
          GallerySaveResult.refused,
        ]);
        await photos.pump(tester);
        await _openForm(tester, key);
        for (var i = 0; i < 3; i++) {
          await _takePhoto(tester, photos);
        }
        expect(find.byType(PhotoThumbnail), findsNWidgets(3));
        await _back(tester);
        expect(_inDialog('Discard 3 new photos?'), findsOneWidget);
        expect(
          _inDialog("They haven't been saved with the entry. $_two"),
          findsOneWidget,
        );
        expect(_dialogContent(tester), isNot(contains(_stay)));
        await _tapDialog(tester, 'Discard');
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(photos.intake.discarded, hasLength(3));
      },
    );

    testWidgets(
      'S03-33 AC2: a saved camera photo and a camera receipt whose copy '
      'failed: the sentence for 1',
      (tester) async {
        final (photos, _, key) = await _ranch();
        _gallerySaverAnswers(photos, [GallerySaveResult.saved]);
        photos.attachments.cameraGalleryCopy = GalleryCopyState.failed;
        await photos.pump(tester);
        await _openForm(tester, key);
        await _takePhoto(tester, photos);
        await _takeReceipt(tester, photos);
        await _back(tester);
        expect(_inDialog('Discard 1 new photo and 1 file?'), findsOneWidget);
        expect(
          _inDialog("They haven't been saved with the entry. $_one"),
          findsOneWidget,
        );
        await _tapDialog(tester, 'Discard');
        expect(photos.intake.discarded, hasLength(1));
        expect(photos.attachments.discarded, hasLength(1));
      },
    );

    testWidgets('S03-33 AC2: a camera photo still being prepared, its copy not '
        'reported yet, counts as not saved; once its copy is saved, the old '
        'sentence', (tester) async {
      final (photos, _, key) = await _ranch();
      _gallerySaverAnswers(photos, [GallerySaveResult.saved]);
      await photos.pump(tester);
      await _openForm(tester, key);
      photos.intake.hold = Completer<void>();
      photos.cameraGives('camera.jpg');
      final add = find.widgetWithText(OutlinedButton, 'Add photos');
      await tester.ensureVisible(add);
      await _frames(tester);
      await tester.tap(add);
      await _frames(tester);
      await tester.tap(find.text('Take photo'));
      await _frames(tester);
      await tester.pageBack();
      await _frames(tester);
      expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
      expect(
        _inDialog("It hasn't been saved with the entry. $_one"),
        findsOneWidget,
      );
      await tester.tap(_inDialog('Keep editing'));
      await _frames(tester);
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      await _back(tester);
      expect(
        _inDialog("It hasn't been saved with the entry. $_stay"),
        findsOneWidget,
      );
      await _tapDialog(tester, 'Keep editing');
      expect(find.byType(PhotoSection), findsOneWidget, reason: 'open');
    });

    testWidgets(
      'S03-33 AC2: every copy saved, a camera photo and a camera receipt: '
      '"Photos you took are still in the phone\'s gallery."',
      (tester) async {
        final (photos, _, key) = await _ranch();
        _gallerySaverAnswers(photos, [GallerySaveResult.saved]);
        await photos.pump(tester);
        await _openForm(tester, key);
        await _takePhoto(tester, photos);
        await _takeReceipt(tester, photos);
        await _back(tester);
        expect(
          _inDialog("They haven't been saved with the entry. $_stay"),
          findsOneWidget,
        );
      },
    );

    testWidgets('S03-33 AC2: only gallery-picked photos and a file: no gallery '
        'sentence', (tester) async {
      final (photos, _, key) = await _ranch();
      _gallerySaverAnswers(photos, const []);
      await photos.pump(tester);
      await _openForm(tester, key);
      photos.galleryGives(['a.jpg', 'b.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      photos.app.picker.nextFiles = [pickedFile('Invoice.pdf')];
      await _tapButton(tester, 'Attach files');
      await _back(tester);
      expect(_inDialog('Discard 2 new photos and 1 file?'), findsOneWidget);
      expect(
        _inDialog("They haven't been saved with the entry."),
        findsOneWidget,
      );
      expect(_dialogContent(tester), isNot(contains('gallery')));
    });
  });

  group('S03-33 AC3: the other dialogs with only failed copies', () {
    testWidgets(
      'S03-33 AC3: the viewer\'s "Delete this photo?" on the Entry screen, '
      'a camera photo whose copy failed: no gallery sentence',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.onEntry(property.id, entry.id, [
          preparedPhoto(
            property.id,
            origin: PhotoOrigin.camera,
            galleryCopy: GalleryCopyState.failed,
          ),
        ]);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await tester.ensureVisible(thumbnail(rows.single.id));
        await tester.pumpAndSettle();
        await tester.tap(thumbnail(rows.single.id));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(_inDialog('Delete this photo?'), findsOneWidget);
        expect(
          _inDialog('It will be removed from this entry.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-33 AC3: the viewer\'s "Delete this photo?" on the entry form, a '
      'new camera photo whose copy failed: no gallery sentence',
      (tester) async {
        final (photos, _, key) = await _ranch();
        _gallerySaverAnswers(photos, [GallerySaveResult.failed]);
        await photos.pump(tester);
        await _openForm(tester, key);
        await _takePhoto(tester, photos);
        await tester.tap(find.byType(PhotoThumbnail));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Delete photo'));
        await tester.pumpAndSettle();
        expect(_inDialog('Delete this photo?'), findsOneWidget);
        expect(
          _inDialog('It will be removed from this entry.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-33 AC3: a new camera receipt\'s "Remove" on the entry form, its '
      'copy failed: no gallery sentence',
      (tester) async {
        final (photos, _, key) = await _ranch();
        photos.attachments.cameraGalleryCopy = GalleryCopyState.failed;
        await photos.pump(tester);
        await _openForm(tester, key);
        await _takeReceipt(tester, photos);
        final id = tester.widget<DocumentRow>(find.byType(DocumentRow)).item.id;
        await _openMenu(tester, id);
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(
          _inDialog('It will be removed from this entry.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-33 AC3: a saved camera receipt\'s "Remove" on the Entry screen, '
      'its copy failed: no gallery sentence',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        final row = (await _documents(photos).addAttached(
          [_cameraReceipt(property.id, GalleryCopyState.failed)],
          propertyId: property.id,
          entryId: entry.id,
        )).single;
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await _openMenu(tester, row.id);
        await tester.tap(find.text('Remove').last);
        await tester.pumpAndSettle();
        expect(
          _inDialog('It will be removed from this entry.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S03-33 AC3: "Delete entry" with a camera photo and a camera receipt '
      'whose copies failed: no gallery sentence',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          preparedPhoto(
            property.id,
            origin: PhotoOrigin.camera,
            galleryCopy: GalleryCopyState.failed,
          ),
        ]);
        await _documents(photos).addAttached(
          [_cameraReceipt(property.id, GalleryCopyState.failed)],
          propertyId: property.id,
          entryId: entry.id,
        );
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await tester.tap(find.byTooltip('Delete entry'));
        await tester.pumpAndSettle();
        expect(
          _inDialog(
            'It will no longer count toward 2026 progress. Its 1 photo and 1 '
            'file are deleted with it.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('S03-33 AC4: the longer sentence with large text', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'S03-33 AC4: at 320 dp with 2.0x text in the $name theme, the '
        'dialog with the sentence for 2 doesn\'t overflow, "Discard" can be '
        'reached, and it meets the guidelines',
        (tester) async {
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          final (photos, _, key) = await _ranch();
          _gallerySaverAnswers(photos, [
            GallerySaveResult.failed,
            GallerySaveResult.refused,
          ]);
          await photos.pump(tester);
          await _openForm(tester, key);
          await _takePhoto(tester, photos);
          // Let the gallery message go, so it doesn't cover "Add photos".
          await tester.pump(const Duration(seconds: 10));
          await tester.pumpAndSettle();
          await _takePhoto(tester, photos);
          await tester.pump(const Duration(seconds: 10));
          await tester.pumpAndSettle();
          // The photos are taken at the default size; the dialog is shown
          // at 320 dp with 2.0x text.
          tester.view.physicalSize = const Size(320 * 3, 640 * 3);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          await tester.pumpAndSettle();
          await _back(tester);
          expect(tester.takeException(), isNull);
          expect(
            _inDialog("They haven't been saved with the entry. $_two"),
            findsOneWidget,
          );
          await expectGuidelines(tester, 'discard dialog ($name)');
          final discard = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Discard'),
          );
          await tester.ensureVisible(discard);
          await tester.pumpAndSettle();
          expect(tester.getRect(discard).bottom, lessThanOrEqualTo(640));
          await tester.tap(discard);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
          expect(photos.intake.discarded, hasLength(2));
        },
      );
    }
  });
}

/// A receipt photo taken with the camera, its gallery copy [copy].
PreparedDocument _cameraReceipt(String propertyId, GalleryCopyState copy) =>
    PreparedDocument(
      id: newId(),
      propertyId: propertyId,
      kind: DocumentKind.receipt,
      fileName: 'Receipt 2026-03-14 1542.jpg',
      mimeType: 'image/jpeg',
      sizeBytes: 1200000,
      contentHash: null,
      galleryCopy: copy,
    );
