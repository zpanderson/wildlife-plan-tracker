// QA round 13b: re-checks of round 12b's defects beyond the developer's
// tests. D03-170 in every order of Save, Back, Discard, "Keep editing" and
// the photos finishing, with a receipt and on the edit form; D03-171 with a
// caption that only differs by spaces and a kind chosen again on the Entry
// screen; D03-172 when a photo being prepared fails, and on a feature
// whose sheet was closed and opened again; D03-173 with camera and gallery
// photos and a file; D03-174 on the Entry screen and the discard dialog.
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
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';

Future<(PhotoTestApp, Property, String)> _ranch() async {
  final photos = PhotoTestApp(now: DateTime.utc(2026, 3, 14, 15));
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

PreparedDocument _receipt(String propertyId, String name) => PreparedDocument(
  id: newId(),
  propertyId: propertyId,
  kind: DocumentKind.receipt,
  fileName: name,
  mimeType: 'application/pdf',
  sizeBytes: 1200,
  contentHash: null,
);

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pickWhileSpinning(WidgetTester tester, String row) async {
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
  await tester.tap(find.text(row));
  await _frames(tester);
}

Future<void> _attach(
  WidgetTester tester,
  PhotoTestApp photos,
  String name,
) async {
  photos.app.picker.nextFiles = [pickedFile(name)];
  final button = find.widgetWithText(OutlinedButton, 'Attach files');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

List<String?> _dialogTexts() => [
  for (final element
      in find
          .descendant(of: find.byType(AlertDialog), matching: find.byType(Text))
          .evaluate())
    (element.widget as Text).data,
];

Finder get _save => find.widgetWithText(FilledButton, 'Save');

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
  // The Entry screen's list builds lazily.
  if (menu.evaluate().isEmpty) {
    await tester.dragUntilVisible(
      menu,
      find.byType(ListView).first,
      const Offset(0, -200),
    );
  }
  await tester.ensureVisible(menu);
  await tester.pumpAndSettle();
  await tester.tap(menu);
  await tester.pumpAndSettle();
}

void main() {
  group('QA D03-170: every order of Save, Back and Discard', () {
    testWidgets(
      'QA S03-16 AC5, S03-18 AC8 (D03-170): Back and Discard while 2 photos '
      'are prepared, with a new receipt; the form closes at once (S04-47 '
      'AC4); the photos finish: nothing saved, every new copy discarded, '
      'the form closed once',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _attach(tester, photos, 'Feed store.pdf');
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');

        await tester.pageBack();
        await _frames(tester);
        expect(_dialogTexts(), contains('Discard 2 new photos and 1 file?'));
        await tester.tap(_inDialog('Discard'));
        await _frames(tester);
        // Changed on 2026-12-05 for S04-47 AC4 (observation 86): the form
        // no longer waits for the photos after "Discard", so it is gone
        // before they are ready, and there is no Save to tap and no second
        // Back on it. The receipt's copy is discarded at once; the photos'
        // when they are ready.
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        expect(find.byType(AlertDialog), findsNothing);
        expect(photos.attachments.discarded, hasLength(1));
        expect(photos.intake.discarded, isEmpty, reason: 'not ready yet');

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
        expect(await photos.db.select(photos.db.photos).get(), isEmpty);
        expect(await photos.db.select(photos.db.documents).get(), isEmpty);
        expect(photos.intake.discarded, hasLength(2));
        expect(photos.attachments.discarded, hasLength(1));
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
        // Closed once: Home is still under it (not popped twice).
        expect(
          find.widgetWithText(FloatingActionButton, 'Log work'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'QA S03-16 AC5 (D03-170): Back, "Keep editing", then Save: the entry '
      'is saved with its photos and nothing is discarded',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.pageBack();
        await _frames(tester);
        await tester.tap(_inDialog('Keep editing'));
        await _frames(tester);
        expect(tester.widget<FilledButton>(_save).onPressed, isNotNull);
        await tester.tap(_save);
        await _frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        final entries = await photos.db.select(photos.db.logEntries).get();
        expect(entries, hasLength(1));
        expect(await photos.rowsOfEntry(entries.single.id), hasLength(2));
        expect(photos.intake.discarded, isEmpty);
      },
    );

    testWidgets(
      'QA S03-16 AC5 (D03-170): the photos finish while the dialog is open; '
      'Discard then deletes the prepared photos and saves nothing',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.pageBack();
        await _frames(tester);
        photos.intake.hold!.complete();
        await _frames(tester);
        await tester.tap(_inDialog('Discard'));
        await tester.pumpAndSettle();
        expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
        expect(photos.intake.discarded, hasLength(2));
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
      },
    );

    testWidgets(
      'QA S03-16 AC3, AC5 (D03-170): a refused write after Save waited for '
      'the photos leaves the form open with "The entry couldn\'t be '
      'saved."; Back then asks "Discard 2 new photos?" again and Discard '
      'deletes them',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await photos.db.customStatement(
          'CREATE TRIGGER qa_refuse BEFORE INSERT ON log_entries '
          "BEGIN SELECT RAISE(ABORT, 'refused'); END",
        );
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg', 'b.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.tap(_save);
        await _frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(find.text("The entry couldn't be saved."), findsOneWidget);
        expect(find.byType(PhotoThumbnail), findsNWidgets(2));

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(_dialogTexts(), contains('Discard 2 new photos?'));
        await tester.tap(_inDialog('Discard'));
        await tester.pumpAndSettle();
        expect(photos.intake.discarded, hasLength(2));
        expect(find.byType(PhotoSection), findsNothing, reason: 'closed');
      },
    );

    testWidgets(
      'QA S03-16 AC2, AC4 (D03-170; S04-25 AC2) on the edit form: Back '
      'while "Saving photos…" asks nothing and shows "Saving… The form '
      'closes when the entry is saved."; the edit is saved with the new '
      'photo, which keeps its file',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        await photos.pump(tester);
        await _editEntry(tester, entry.id);
        photos.intake.hold = Completer<void>();
        photos.galleryGives(['a.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.tap(_save);
        await _frames(tester);
        await tester.pageBack();
        await _frames(tester);
        expect(find.byType(AlertDialog), findsNothing);
        // Changed on 2026-12-05 for S04-25 AC2: Back was refused silently
        // (D03-170); it now says why.
        expect(
          find.text('Saving… The form closes when the entry is saved.'),
          findsOneWidget,
        );
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(await photos.rowsOfEntry(entry.id), hasLength(1));
        expect(photos.intake.discarded, isEmpty);
        expect(find.text('Entry updated'), findsOneWidget);
      },
    );
  });

  group('QA D03-171: edits that change nothing', () {
    testWidgets(
      'QA S03-16 AC4 (D03-171): the saved caption typed with spaces around '
      'it and "Include in report" off and on: no "Entry updated", nothing '
      'written; then "Include in report" off alone: "Entry updated"',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        final rows = await photos.photos.addAll(
          [preparedPhoto(property.id)],
          entryId: entry.id,
          captions: {},
        );
        await photos.photos.setCaption(rows.single.id, 'North gate');
        final before = (await photos.rowsOfEntry(entry.id)).single;
        photos.app.now = DateTime.utc(2026, 3, 14, 16);
        await photos.pump(tester);

        Future<void> openViewer() async {
          await tester.ensureVisible(thumbnail(rows.single.id));
          await tester.pumpAndSettle();
          await tester.tap(thumbnail(rows.single.id));
          await tester.pumpAndSettle();
        }

        Future<void> toggleInclude() async {
          final toggle = find.widgetWithText(
            SwitchListTile,
            'Include in report',
          );
          await tester.ensureVisible(toggle);
          await tester.pumpAndSettle();
          await tester.tap(toggle);
          await tester.pumpAndSettle();
        }

        await _editEntry(tester, entry.id);
        await openViewer();
        await tester.tap(find.byTooltip('Edit caption'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          ),
          '  North gate  ',
        );
        await tester.tap(find.widgetWithText(TextButton, 'Save').last);
        await tester.pumpAndSettle();
        await toggleInclude();
        await toggleInclude();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(find.text('Entry updated'), findsNothing);
        final after = (await photos.rowsOfEntry(entry.id)).single;
        expect(after.updatedAt, before.updatedAt);
        expect(after.caption, 'North gate');

        await _editEntry(tester, entry.id);
        await openViewer();
        await toggleInclude();
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(find.text('Entry updated'), findsOneWidget);
        final changed = (await photos.rowsOfEntry(entry.id)).single;
        expect(changed.includeInReport, isFalse);
        expect(changed.updatedAt, DateTime.utc(2026, 3, 14, 16));
      },
    );

    testWidgets(
      'QA S03-18 AC3 (D03-171): on the Entry screen, choosing the kind that '
      'is already checked writes nothing',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        final row = (await _documents(photos).addAttached(
          [_receipt(property.id, 'Feed store.pdf')],
          propertyId: property.id,
          entryId: entry.id,
        )).single;
        photos.app.now = DateTime.utc(2026, 3, 14, 16);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.entry(entry.id));
        await _openMenu(tester, row.id);
        await tester.tap(find.text('Receipt').last);
        await tester.pumpAndSettle();
        final after = await (photos.db.select(
          photos.db.documents,
        )..where((d) => d.id.equals(row.id))).getSingle();
        expect(after.updatedAt, row.updatedAt);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('QA D03-172: photos being prepared count toward the 20', () {
    testWidgets(
      'QA S03-16 AC2 (D03-172): with 19 saved photos and a camera photo '
      'being prepared, "Add photos" says the entry is full; when that '
      'photo fails to prepare, the gallery is offered 1 again',
      (tester) async {
        final (photos, property, _) = await _ranch();
        final entry = await photos.entry(property.id);
        await photos.onEntry(property.id, entry.id, [
          for (var i = 0; i < 19; i++) preparedPhoto(property.id),
        ]);
        await photos.pump(tester);
        await _editEntry(tester, entry.id);
        photos.intake.hold = Completer<void>();
        photos.intake.next = (picked, target, origin) =>
            const PhotoIntakeResult(
              messages: ["camera.jpg couldn't be added."],
            );
        photos.cameraGives('camera.jpg');
        await _pickWhileSpinning(tester, 'Take photo');

        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await _frames(tester);
        await tester.tap(button);
        await _frames(tester);
        expect(find.text('An entry can have up to 20 photos.'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await _frames(tester);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        photos.intake.hold = null;
        photos.intake.next = null;
        photos.galleryGives(['a.jpg']);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('An entry can have up to 20 photos.'), findsNothing);
        await tester.tap(find.text('Choose from gallery'));
        await tester.pumpAndSettle();
        expect(photos.source.galleryLimits.last, 1);
        await tester.tap(_save);
        await tester.pumpAndSettle();
        expect(
          (await photos.rowsOfEntry(entry.id))
              .where((r) => r.deletedAt == null),
          hasLength(20),
        );
      },
    );

    // S04-26 AC4 (2026-12-04, developer): unskipped. Observation 271 is
    // fixed by counting the photos being prepared by feature id
    // (FeatureService), so the reopened sheet offers only what is left:
    // with 18 saved and 2 being prepared, nothing. The 2 more this test
    // used to pick there can no longer be picked, so the steps after the
    // reopened sheet now check that it is full and that the closed sheet's
    // 2 are saved; the refusal message for photos prepared for a closed
    // sheet is checked by S04-26's own test, where another writer fills
    // the feature meanwhile (feature_photos_preparing_test.dart).
    testWidgets('QA S03-17 AC2 (D03-172), S04-26 AC4: with 18 photos, 2 being '
        'prepared and the sheet closed and opened again: the reopened sheet '
        'shows the 2 and offers no more, never more than 20, nothing refused '
        'or thrown', (tester) async {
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
      photos.intake.hold = Completer<void>();
      final sheet = find.byType(FeatureSheet);

      Future<void> pickTwo(List<String> names) async {
        photos.map.surface.tapFeature(feeder.id);
        await _frames(tester);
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
        await _frames(tester);
        photos.galleryGives(names);
        await tester.tap(add);
        await _frames(tester);
        await tester.tap(find.text('Choose from gallery'));
        await _frames(tester);
      }

      await pickTwo(['a.jpg', 'b.jpg']);
      Navigator.of(tester.element(sheet)).pop();
      await _frames(tester);
      await pickTwo(['c.jpg', 'd.jpg']);
      // The reopened sheet: full, with its rows disabled, so the gallery
      // was opened once, for the first sheet's 2.
      expect(
        find.text('A map feature can have up to 20 photos.'),
        findsOneWidget,
      );
      expect(photos.source.galleryLimits, [2]);
      expect(photos.intake.calls, hasLength(1));
      for (final id in ['preparing-0', 'preparing-1']) {
        expect(
          find.descendant(
            of: sheet,
            matching: find.byKey(ValueKey('photo-$id')),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(
          of: sheet,
          matching: find.byKey(const ValueKey('photo-preparing-2')),
        ),
        findsNothing,
      );
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final live =
          (await (photos.db.select(
            photos.db.photos,
          )..where((p) => p.mapFeatureId.equals(feeder.id))).get()).where(
            (row) => row.deletedAt == null,
          );
      expect(live, hasLength(20));
      expect(photos.intake.discarded, isEmpty);
      final shown = [
        for (final element
            in find
                .descendant(
                  of: find.byType(SnackBar),
                  matching: find.byType(Text),
                )
                .evaluate())
          (element.widget as Text).data,
      ];
      expect(find.text('2 photos added'), findsOneWidget, reason: '$shown');
      expect(
        find.textContaining("weren't added"),
        findsNothing,
        reason: 'snackbars: $shown',
      );
    });
  });

  group('QA D03-173: the dialog counts photos being prepared', () {
    testWidgets(
      'QA S03-16 AC5, S03-18 AC8 (D03-173): a prepared gallery photo, a '
      'camera photo and a gallery photo still being prepared, and a file: '
      '"Discard 3 new photos and 1 file?" with the gallery sentence',
      (tester) async {
        final (photos, _, key) = await _ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.galleryGives(['ready.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.pumpAndSettle();
        await _attach(tester, photos, 'Feed store.pdf');
        photos.intake.hold = Completer<void>();
        photos.cameraGives('camera.jpg');
        await _pickWhileSpinning(tester, 'Take photo');
        photos.galleryGives(['later.jpg']);
        await _pickWhileSpinning(tester, 'Choose from gallery');
        await tester.pageBack();
        await _frames(tester);
        expect(_dialogTexts(), contains('Discard 3 new photos and 1 file?'));
        // S03-33: the camera photo is still being prepared, so its gallery
        // copy isn't known yet and counts as not saved (AC1's sentence for
        // 1).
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
        await tester.tap(_inDialog('Discard'));
        await _frames(tester);
        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(photos.intake.discarded, hasLength(3));
        expect(photos.attachments.discarded, hasLength(1));
      },
    );
  });

  group('QA D03-174: the dialogs with large text', () {
    for (final (name, brightness) in [
      ('light', Brightness.light),
      ('dark', Brightness.dark),
    ]) {
      testWidgets(
        'QA S03-18 AC3, AC13 (D03-174): on the Entry screen at 320 dp with '
        '2.0x text in the $name theme, "Remove <long name>?" scrolls, '
        '"Remove" is reachable and removes it',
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
              _receipt(
                property.id,
                'Receipt from the Llano County feed and supply store for '
                'the spring feeder refill and the protein pellets.pdf',
              ),
            ],
            propertyId: property.id,
            entryId: entry.id,
          )).single;
          await photos.pump(tester);
          await pushTo(tester, AppRoutes.entry(entry.id));
          await _openMenu(tester, row.id);
          await tester.tap(find.text('Remove').last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final remove = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Remove'),
          );
          await tester.ensureVisible(remove);
          await tester.pumpAndSettle();
          expect(tester.getRect(remove).bottom, lessThanOrEqualTo(640));
          await tester.tap(remove);
          await tester.pumpAndSettle();
          final after = await (photos.db.select(
            photos.db.documents,
          )..where((d) => d.id.equals(row.id))).getSingle();
          expect(after.deletedAt, isNotNull);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'QA S03-16 AC5 (D03-170, D03-174): the discard dialog at 320 dp with '
        '2.0x text in the $name theme scrolls, and "Discard" is reachable',
        (tester) async {
          tester.view.physicalSize = const Size(320 * 3, 640 * 3);
          tester.view.devicePixelRatio = 3;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearAllTestValues);
          final (photos, _, key) = await _ranch();
          await photos.pump(tester);
          await pushTo(tester, AppRoutes.logPractice(key));
          await _attach(tester, photos, 'Feed store.pdf');
          photos.cameraGives('camera.jpg');
          await _pickWhileSpinning(tester, 'Take photo');
          await tester.pumpAndSettle();
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final discard = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Discard'),
          );
          await tester.ensureVisible(discard);
          await tester.pumpAndSettle();
          expect(tester.getRect(discard).bottom, lessThanOrEqualTo(640));
          await tester.tap(discard);
          await tester.pumpAndSettle();
          expect(photos.intake.discarded, hasLength(1));
          expect(photos.attachments.discarded, hasLength(1));
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
