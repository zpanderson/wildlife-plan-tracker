// S02-10 and S02-11 in the wizard: step 1's list of documents and page
// photos, its menu, Remove all, the "Plan files" sheet, Review's "Plan
// document" and the discard dialog.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';
import 'package:wildlife_plan_tracker/core/widgets/plan_files.dart';

import '../../support/test_app.dart';

const _documentExtensions = ['pdf', 'doc', 'docx', 'odt', 'rtf', 'txt'];
const _imageExtensions = ['jpg', 'jpeg', 'png', 'heic', 'heif', 'tif', 'tiff'];

// Changed on 2026-12-23 (S14-4): the app can read a plan now.
// S08-8 I1 (2026-12-21): plain words; the file types moved to the picker's
// error, pinned below with unsupportedFileMessage.
const _emptyText =
    'Attach your plan to keep it at hand while you enter it. You can skip '
    'this.';

const _stays =
    'Property details, such as county and acres, stay on the property. '
    // S15-7 (2026-12-25, D103): what the map keeps is named too.
    'Places you drew and the boundary stay on the map.';

/// An app with the current property "Home Ranch" and its draft saved at
/// [step], with a start year and census ticked, so every step can show.
Future<(TestApp, Property, PlanVersion)> appWithDraft({int step = 1}) async {
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
    wildlifeAcres: 800,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      importStep: Value(step),
      startYear: const Value(2026),
      activities: const Value([Activity.census]),
    ),
  );
  return (app, property, draft);
}

/// S02-11 AC2's files: "Plan 2024.PDF", then three page photos.
Future<void> attachAc2Files(TestApp app, PlanVersion draft) async {
  await app.importService.attachFiles(draft.id, [
    pickedFile('Plan 2024.PDF', size: 2400000),
  ]);
  await app.importService.attachFiles(draft.id, [
    pickedFile('IMG_0001.HEIC', size: 2100000),
    pickedFile('IMG_0002.jpg', size: 1800000),
    pickedFile('Scan 3.TIFF', size: 5300000),
  ]);
}

/// Pumps the app and opens the wizard at the draft's saved step.
///
/// 2026-12-23 (S14-4): on a taller screen than the default, unless the test
/// set its own: each row has a line under it now, and [rowNames] sees only
/// the rows that are built.
Future<void> openWizard(WidgetTester tester, TestApp app) async {
  if (tester.view.physicalSize == const Size(2400, 1800)) {
    tester.view.physicalSize = const Size(2400, 3000);
    addTearDown(tester.view.reset);
  }
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
}

/// The file names in step 1's rows, or the sheet's, top to bottom.
List<String> rowNames(WidgetTester tester) => [
  for (final tile in tester.widgetList<PlanFileTile>(find.byType(PlanFileTile)))
    tile.document.fileName,
];

/// The draft's files as stored, by position.
Future<List<String>> storedNames(TestApp app, PlanVersion draft) async => [
  for (final d in await app.planDocuments.documentsFor(draft.id)) d.fileName,
];

Future<List<int>> storedPositions(TestApp app, PlanVersion draft) async => [
  for (final l in await app.planDocuments.linksFor(draft.id)) l.position,
];

/// The items in the open "File options" menu.
List<String> menuItems(WidgetTester tester) => [
  for (final item in tester.widgetList<PopupMenuItem<Object?>>(
    find.byWidgetPredicate((w) => w is PopupMenuItem),
  ))
    ((item.child! as Text).data!),
];

Future<void> openMenu(WidgetTester tester, String fileName) async {
  final row = find.ancestor(
    of: find.text(fileName),
    matching: find.byType(ListTile),
  );
  await tapVisible(
    tester,
    find.descendant(of: row, matching: find.byTooltip('File options')),
  );
}

Future<void> closeMenu(WidgetTester tester) async {
  await tester.tapAt(Offset.zero);
  await tester.pumpAndSettle();
}

void dismissSnackBar(WidgetTester tester) {
  ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
      .removeCurrentSnackBar();
}

Future<void> openDiscardDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Discard import'));
  await tester.pumpAndSettle();
}

void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets(
      'S02-10 AC2 (QA observation 38): on a 320 dp screen at ${scale}x text, step 1\'s empty state fits and "Continue without a document" wraps instead of overflowing',
      (tester) async {
        tester.view.physicalSize = const Size(640, 1280);
        tester.view.devicePixelRatio = 2;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final (app, _, _) = await appWithDraft();
        await openWizard(tester, app);

        expect(tester.takeException(), isNull);
        final button = find.widgetWithText(
          TextButton,
          'Continue without a document',
        );
        expect(button, findsOneWidget);
        final rect = tester.getRect(button);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      },
    );
  }

  group('S02-10: documents', () {
    testWidgets(
      'S02-10 AC2: with nothing attached, step 1 offers "Choose documents" and "Continue without a document", and the picker asks for the six document extensions and several files',
      (tester) async {
        final (app, _, _) = await appWithDraft();
        await openWizard(tester, app);

        expect(find.text('Choose documents'), findsOneWidget);
        expect(find.text('Choose PDF or DOCX'), findsNothing);
        expect(find.text('Continue without a document'), findsOneWidget);
        // S02-11 AC1 replaces S02-10 AC2's text.
        expect(find.text(_emptyText), findsOneWidget);

        app.picker.next = null;
        await tapVisible(tester, find.text('Choose documents'));
        expect(app.picker.requests.single.extensions, _documentExtensions);
        expect(app.picker.requests.single.allowMultiple, isTrue);
      },
    );

    testWidgets(
      'S02-10 AC3: four documents in one pick each get a row "Document · <size>" with "File options", in the picker\'s order; a row opens its own file; "Add documents" adds after the last',
      (tester) async {
        final (app, property, draft) = await appWithDraft();
        await openWizard(tester, app);

        app.picker.nextFiles = [
          pickedFile('Plan.DOC', size: 2400000),
          pickedFile('Plan.odt', size: 1200000),
          pickedFile('Plan.rtf', size: 50000),
          pickedFile('Plan.TXT', size: 300000),
        ];
        await tapVisible(tester, find.text('Choose documents'));

        final stored = await app.planDocuments.documentsFor(draft.id);
        expect(
          [for (final d in stored) d.fileName],
          ['Plan.DOC', 'Plan.odt', 'Plan.rtf', 'Plan.TXT'],
        );
        expect(
          [for (final d in stored) d.localPath],
          [
            for (final (d, ext) in [
              (stored[0], 'doc'),
              (stored[1], 'odt'),
              (stored[2], 'rtf'),
              (stored[3], 'txt'),
            ])
              'documents/${property.id}/${d.id}.$ext',
          ],
        );
        expect(
          [for (final d in stored) d.mimeType],
          [
            'application/msword',
            'application/vnd.oasis.opendocument.text',
            'application/rtf',
            'text/plain',
          ],
        );
        expect(stored.every((d) => d.kind == DocumentKind.planSource), isTrue);
        expect(app.store.files.keys, [for (final d in stored) d.localPath]);

        expect(rowNames(tester), [
          'Plan.DOC',
          'Plan.odt',
          'Plan.rtf',
          'Plan.TXT',
        ]);
        for (final subtitle in [
          'Document · 2.4 MB',
          'Document · 1.2 MB',
          'Document · <0.1 MB',
          'Document · 0.3 MB',
        ]) {
          expect(find.text(subtitle), findsOneWidget, reason: subtitle);
        }
        expect(find.byTooltip('File options'), findsNWidgets(4));
        expect(find.text('Open'), findsNothing);

        await tapVisible(tester, find.text('Plan.rtf'));
        expect(
          app.opener.calls.single.path,
          '/app-docs/${stored[2].localPath}',
        );
        expect(app.opener.calls.single.mimeType, 'application/rtf');

        app.picker.nextFiles = null;
        app.picker.next = pickedFile('Amendment.docx');
        await tapVisible(tester, find.text('Add documents'));
        expect(rowNames(tester).last, 'Amendment.docx');
        expect(await storedPositions(app, draft), [1, 2, 3, 4, 5]);
        expect(app.picker.requests.last.extensions, _documentExtensions);
        expect(app.picker.requests.last.allowMultiple, isTrue);
      },
    );

    testWidgets(
      'S02-10 AC4: a pick with a file AC1 doesn\'t know names the first one and stores nothing from that pick',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openWizard(tester, app);

        app.picker.nextFiles = [
          pickedFile('Plan.pdf'),
          pickedFile('Plan.pages'),
          pickedFile('Plan.xlsx'),
        ];
        await tapVisible(tester, find.text('Choose documents'));

        // The message as S02-11 AC7 ends it.
        expect(
          find.text(
            "Plan.pages can't be attached. Choose PDF, Word (DOC or DOCX), "
            'OpenDocument (ODT), RTF or text (TXT) files, or photos of the '
            'pages (JPG, PNG, HEIC or TIFF).',
          ),
          findsOneWidget,
        );
        expect(await app.db.select(app.db.documents).get(), isEmpty);
        expect(app.store.files, isEmpty);
        expect(await storedNames(app, draft), isEmpty);
        expect(find.text('Choose documents'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-10 AC5: a file over 50 MB, more than 100 files and more than 300 MB each show their message and attach nothing',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan.pdf', size: 1000000),
        ]);
        await openWizard(tester, app);

        app.picker.nextFiles = [
          pickedFile('Amendment.pdf', size: 1000),
          pickedFile('Plan.pdf', size: 50000001),
        ];
        await tapVisible(tester, find.text('Add documents'));
        expect(
          find.text("Plan.pdf is larger than 50 MB, so it can't be attached."),
          findsOneWidget,
        );
        dismissSnackBar(tester);
        await tester.pumpAndSettle();

        app.picker.nextFiles = [
          for (var i = 1; i <= 100; i++) pickedFile('Part $i.txt', size: 10),
        ];
        await tapVisible(tester, find.text('Add documents'));
        expect(
          find.text(
            'A plan can have up to 100 attached files, counting documents '
            'and page photos together.',
          ),
          findsOneWidget,
        );
        dismissSnackBar(tester);
        await tester.pumpAndSettle();

        app.picker.nextFiles = [
          for (var i = 1; i <= 6; i++)
            pickedFile('Part $i.pdf', size: 50000000),
        ];
        await tapVisible(tester, find.text('Add documents'));
        expect(
          find.text(
            "These files would take the plan's attachments past 300 MB. "
            'Remove some files or attach smaller ones.',
          ),
          findsOneWidget,
        );

        expect(await storedNames(app, draft), ['Plan.pdf']);
        expect(app.store.files, hasLength(1));
        expect(rowNames(tester), ['Plan.pdf']);
      },
    );

    testWidgets(
      'S02-10 AC6: "File options" has "Replace" and "Remove"; Replace picks one document into that row\'s place',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan.pdf'),
          pickedFile('Plan.odt'),
          pickedFile('Plan.rtf'),
        ]);
        final old = (await app.planDocuments.documentsFor(draft.id))[1];
        await openWizard(tester, app);

        await openMenu(tester, 'Plan.odt');
        expect(menuItems(tester), [
          'Move up',
          'Move down',
          'Replace',
          'Remove',
        ]);
        await closeMenu(tester);

        app.picker.next = pickedFile('Plan v2.docx');
        await fileOption(tester, 'Plan.odt', 'Replace');

        expect(app.picker.requests.last.extensions, _documentExtensions);
        expect(app.picker.requests.last.allowMultiple, isFalse);
        expect(rowNames(tester), ['Plan.pdf', 'Plan v2.docx', 'Plan.rtf']);
        expect(await storedNames(app, draft), [
          'Plan.pdf',
          'Plan v2.docx',
          'Plan.rtf',
        ]);
        expect(await app.documents.getById(old.id), isNull);
        expect(app.store.deleted, [old.localPath]);
      },
    );

    testWidgets(
      'S02-10 AC6: Remove asks first, then removes the file and its copy; the others keep their order; removing the last file shows the empty state',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan.pdf'),
          pickedFile('Plan.odt'),
          pickedFile('Plan.rtf'),
        ]);
        final files = await app.planDocuments.documentsFor(draft.id);
        await openWizard(tester, app);

        await fileOption(tester, 'Plan.odt', 'Remove');
        expect(find.text('Remove Plan.odt?'), findsOneWidget);
        expect(
          find.text(
            'It will be removed from the plan. Nothing else in the plan '
            'changes.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(rowNames(tester), ['Plan.pdf', 'Plan.odt', 'Plan.rtf']);
        expect(app.store.deleted, isEmpty);

        await fileOption(tester, 'Plan.odt', 'Remove');
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(rowNames(tester), ['Plan.pdf', 'Plan.rtf']);
        expect(await storedNames(app, draft), ['Plan.pdf', 'Plan.rtf']);
        expect(await storedPositions(app, draft), [1, 2]);
        final removed = await (app.db.select(
          app.db.documents,
        )..where((d) => d.id.equals(files[1].id))).getSingle();
        expect(removed.deletedAt, isNotNull);
        expect(app.store.deleted, [files[1].localPath]);

        for (final name in ['Plan.pdf', 'Plan.rtf']) {
          await fileOption(tester, name, 'Remove');
          await tester.tap(find.widgetWithText(TextButton, 'Remove'));
          await tester.pumpAndSettle();
        }
        expect(find.text(_emptyText), findsOneWidget);
        expect(find.text('Choose documents'), findsOneWidget);
        expect(find.text('Continue without a document'), findsOneWidget);
        expect(app.store.files, isEmpty);
      },
    );

    testWidgets(
      'S02-10 AC7: with no app for a file, the message names its type, and only the tapped file is opened',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan.pdf'),
          pickedFile('Plan.rtf'),
          pickedFile('Plan.TXT'),
        ]);
        final rtf = (await app.planDocuments.documentsFor(draft.id))[1];
        await openWizard(tester, app);

        app.opener.result = DocumentOpenResult.noAppToOpen;
        await tapVisible(tester, find.text('Plan.rtf'));

        expect(
          find.text(
            'No app on this phone can open RTF files. Install one from the '
            'Play Store and try again.',
          ),
          findsOneWidget,
        );
        expect(app.opener.calls, hasLength(1));
        expect(app.opener.calls.single.path, '/app-docs/${rtf.localPath}');
        expect(app.opener.calls.single.mimeType, 'application/rtf');

        dismissSnackBar(tester);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Plan.TXT'));
        expect(
          find.text(
            'No app on this phone can open text files. Install one from the '
            'Play Store and try again.',
          ),
          findsOneWidget,
        );
      },
    );

    for (final (count, text) in [
      (
        1,
        'The attached file and the plan entered in the wizard will be '
            'deleted. $_stays',
      ),
      (
        4,
        'The 4 attached files and the plan entered in the wizard will be '
            'deleted. $_stays',
      ),
      (0, 'The plan entered in the wizard will be deleted. $_stays'),
    ]) {
      testWidgets(
        'S02-10 AC8: the discard dialog counts $count attached files, and Discard deletes every file\'s link, row and copy',
        (tester) async {
          final (app, property, draft) = await appWithDraft(step: 3);
          await app.importService.attachFiles(draft.id, [
            for (var i = 1; i <= count; i++) pickedFile('Part $i.docx'),
          ]);
          await openWizard(tester, app);

          await openDiscardDialog(tester);
          expect(find.text('Discard this plan import?'), findsOneWidget);
          expect(find.text(text), findsOneWidget);
          await tester.tap(find.text('Discard'));
          await tester.pumpAndSettle();

          expect(find.text('No plan yet'), findsOneWidget);
          expect(await app.draftOf(property.id), isNull);
          final documents = await app.db.select(app.db.documents).get();
          expect(documents, hasLength(count));
          expect(documents.every((d) => d.deletedAt != null), isTrue);
          final links = await app.db.select(app.db.planDocuments).get();
          expect(links.every((l) => l.deletedAt != null), isTrue);
          expect(app.store.files, isEmpty);
          expect(app.store.deleted, hasLength(count));
        },
      );
    }

    testWidgets(
      'S02-10 AC9: with several files, "View plan document" lists them in a "Plan files" sheet and opens the one tapped; Review shows "4 documents"',
      (tester) async {
        final (app, _, draft) = await appWithDraft(step: 2);
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan.DOC'),
          pickedFile('Plan.odt'),
          pickedFile('Plan.rtf'),
          pickedFile('Plan.TXT'),
        ]);
        final odt = (await app.planDocuments.documentsFor(draft.id))[1];
        await openWizard(tester, app);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);

        await tester.tap(find.byTooltip('View plan document'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsOneWidget);
        expect(rowNames(tester), [
          'Plan.DOC',
          'Plan.odt',
          'Plan.rtf',
          'Plan.TXT',
        ]);
        expect(find.text('Document · 2.4 MB'), findsNWidgets(4));
        expect(app.opener.calls, isEmpty);

        await tester.tap(find.text('Plan.odt'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsNothing);
        expect(app.opener.calls.single.path, '/app-docs/${odt.localPath}');
        expect(
          app.opener.calls.single.mimeType,
          'application/vnd.oasis.opendocument.text',
        );

        await app.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(importStep: Value(5)),
        );
        await tester.pumpWidget(const SizedBox());
        await openWizard(tester, app);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.text('4 documents'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-10 AC9: with one file, "View plan document" opens it directly, and Review shows its name',
      (tester) async {
        final (app, _, draft) = await appWithDraft(step: 5);
        final document = await app.importService.attachDocument(
          draft.id,
          pickedFile('Plan.DOC'),
        );
        await openWizard(tester, app);

        expect(find.text('Plan.DOC'), findsOneWidget);
        await tester.tap(find.byTooltip('View plan document'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsNothing);
        expect(app.opener.calls.single.path, '/app-docs/${document.localPath}');
        expect(app.opener.calls.single.mimeType, 'application/msword');
      },
    );
  });

  group('S02-11: page photos', () {
    testWidgets(
      'S02-11 AC1: with nothing attached, step 1 has "Choose page photos" and the new text; the photo picker offers the image extensions and several files',
      (tester) async {
        final (app, _, _) = await appWithDraft();
        await openWizard(tester, app);

        expect(find.text(_emptyText), findsOneWidget);
        expect(find.text('Choose documents'), findsOneWidget);
        expect(find.text('Choose page photos'), findsOneWidget);

        app.picker.next = null;
        await tapVisible(tester, find.text('Choose page photos'));
        expect(app.picker.requests.single.extensions, _imageExtensions);
        expect(app.picker.requests.single.allowMultiple, isTrue);
      },
    );

    testWidgets(
      'S02-11 AC2: photos added after a PDF are copied and linked at positions 2 to 4 and show as four rows in that order',
      (tester) async {
        final (app, property, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan 2024.PDF', size: 2400000),
        ]);
        await openWizard(tester, app);
        expect(find.text('Remove all'), findsNothing);

        app.picker.nextFiles = [
          pickedFile('IMG_0001.HEIC', size: 2100000),
          pickedFile('IMG_0002.jpg', size: 1800000),
          pickedFile('Scan 3.TIFF', size: 5300000),
        ];
        await tapVisible(tester, find.text('Add page photos'));
        expect(app.picker.requests.single.extensions, _imageExtensions);

        final stored = await app.planDocuments.documentsFor(draft.id);
        expect(await storedPositions(app, draft), [1, 2, 3, 4]);
        expect(
          [for (final d in stored.skip(1)) d.localPath],
          [
            'documents/${property.id}/${stored[1].id}.heic',
            'documents/${property.id}/${stored[2].id}.jpg',
            'documents/${property.id}/${stored[3].id}.tiff',
          ],
        );
        expect(
          [for (final d in stored.skip(1)) d.mimeType],
          ['image/heic', 'image/jpeg', 'image/tiff'],
        );
        expect(
          [for (final d in stored.skip(1)) d.sizeBytes],
          [2100000, 1800000, 5300000],
        );
        expect(stored.every((d) => d.kind == DocumentKind.planSource), isTrue);

        expect(rowNames(tester), [
          'Plan 2024.PDF',
          'IMG_0001.HEIC',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
        ]);
        expect(find.text('Document · 2.4 MB'), findsOneWidget);
        expect(find.text('Page photo · 2.1 MB'), findsOneWidget);
        expect(find.text('Page photo · 1.8 MB'), findsOneWidget);
        expect(find.text('Page photo · 5.3 MB'), findsOneWidget);

        await tapVisible(tester, find.text('IMG_0002.jpg'));
        expect(
          app.opener.calls.single.path,
          '/app-docs/${stored[2].localPath}',
        );
        expect(app.opener.calls.single.mimeType, 'image/jpeg');

        expect(find.text('Add documents'), findsOneWidget);
        expect(find.text('Add page photos'), findsOneWidget);
        expect(find.text('Remove all'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-11 AC3: the menu has "Move up" except on the first row and "Move down" except on the last; moves cross kinds and save positions 1 to n',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await attachAc2Files(app, draft);
        await openWizard(tester, app);

        await openMenu(tester, 'Plan 2024.PDF');
        expect(menuItems(tester), ['Move down', 'Replace', 'Remove']);
        await closeMenu(tester);
        await openMenu(tester, 'Scan 3.TIFF');
        expect(menuItems(tester), ['Move up', 'Replace', 'Remove']);
        await closeMenu(tester);

        await fileOption(tester, 'IMG_0001.HEIC', 'Move up');
        expect(rowNames(tester), [
          'IMG_0001.HEIC',
          'Plan 2024.PDF',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
        ]);
        expect(await storedNames(app, draft), rowNames(tester));
        expect(await storedPositions(app, draft), [1, 2, 3, 4]);

        await fileOption(tester, 'Plan 2024.PDF', 'Move down');
        expect(await storedNames(app, draft), [
          'IMG_0001.HEIC',
          'IMG_0002.jpg',
          'Plan 2024.PDF',
          'Scan 3.TIFF',
        ]);
        expect(await storedPositions(app, draft), [1, 2, 3, 4]);
      },
    );

    testWidgets('S02-11 AC3: a row can be dragged by its handle', (
      tester,
    ) async {
      final (app, _, draft) = await appWithDraft();
      await attachAc2Files(app, draft);
      await openWizard(tester, app);

      expect(find.byIcon(Icons.drag_handle), findsNWidgets(4));
      final scan = find.ancestor(
        of: find.text('Scan 3.TIFF'),
        matching: find.byType(ListTile),
      );
      final handle = find.descendant(
        of: scan,
        matching: find.byIcon(Icons.drag_handle),
      );
      final top = tester.getTopLeft(find.text('Plan 2024.PDF')).dy;
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      final distance = tester.getCenter(handle).dy - top + 20;
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, -distance / 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(await storedNames(app, draft), [
        'Scan 3.TIFF',
        'Plan 2024.PDF',
        'IMG_0001.HEIC',
        'IMG_0002.jpg',
      ]);
      expect(await storedPositions(app, draft), [1, 2, 3, 4]);
      expect(rowNames(tester), await storedNames(app, draft));
    });

    testWidgets(
      'S02-11 AC3: with one file the menu has no moves and no handle; a photo\'s Replace opens the photo picker for one file',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('IMG_0001.HEIC'),
        ]);
        await openWizard(tester, app);

        expect(find.byIcon(Icons.drag_handle), findsNothing);
        await openMenu(tester, 'IMG_0001.HEIC');
        expect(menuItems(tester), ['Replace', 'Remove']);
        await closeMenu(tester);

        app.picker.next = pickedFile('IMG_0001.jpg');
        await fileOption(tester, 'IMG_0001.HEIC', 'Replace');
        expect(app.picker.requests.last.extensions, _imageExtensions);
        expect(app.picker.requests.last.allowMultiple, isFalse);
        expect(rowNames(tester), ['IMG_0001.jpg']);
        expect(
          (await app.planDocuments.documentsFor(draft.id)).single.mimeType,
          'image/jpeg',
        );
      },
    );

    testWidgets(
      'S02-11 AC4: "Remove all" asks "Remove all 4 files?", then removes documents and photos alike and shows the empty state',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await attachAc2Files(app, draft);
        final files = await app.planDocuments.documentsFor(draft.id);
        await openWizard(tester, app);

        await tapVisible(tester, find.text('Remove all'));
        expect(find.text('Remove all 4 files?'), findsOneWidget);
        expect(
          find.text(
            'They will be removed from the plan. Nothing else in the plan '
            'changes.',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(rowNames(tester), hasLength(4));

        await tapVisible(tester, find.text('Remove all'));
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(find.text(_emptyText), findsOneWidget);
        expect(find.byType(PlanFileTile), findsNothing);
        expect(await storedNames(app, draft), isEmpty);
        expect(
          (await app.db.select(app.db.documents).get()).every(
            (d) => d.deletedAt != null,
          ),
          isTrue,
        );
        expect(app.store.files, isEmpty);
        expect(app.store.deleted.toSet(), {for (final d in files) d.localPath});
      },
    );

    testWidgets(
      'S02-11 AC4: removing one of the four keeps the other three in order at positions 1 to 3',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await attachAc2Files(app, draft);
        await openWizard(tester, app);

        await fileOption(tester, 'IMG_0001.HEIC', 'Remove');
        expect(find.text('Remove IMG_0001.HEIC?'), findsOneWidget);
        await tester.tap(find.widgetWithText(TextButton, 'Remove'));
        await tester.pumpAndSettle();

        expect(rowNames(tester), [
          'Plan 2024.PDF',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
        ]);
        expect(await storedNames(app, draft), rowNames(tester));
        expect(await storedPositions(app, draft), [1, 2, 3]);
      },
    );

    testWidgets(
      'S02-11 AC5: "Add documents" after the four puts Amendment.docx fifth',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await attachAc2Files(app, draft);
        await openWizard(tester, app);

        app.picker.next = pickedFile('Amendment.docx');
        await tapVisible(tester, find.text('Add documents'));

        expect(rowNames(tester), [
          'Plan 2024.PDF',
          'IMG_0001.HEIC',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
          'Amendment.docx',
        ]);
        expect(await storedPositions(app, draft), [1, 2, 3, 4, 5]);
      },
    );

    testWidgets(
      'S02-11 AC6: a photo over 50 MB shows "<file name> is larger than 50 MB, so it can\'t be attached."',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan 2024.PDF'),
        ]);
        await openWizard(tester, app);

        app.picker.next = pickedFile('IMG_0001.HEIC', size: 60000000);
        await tapVisible(tester, find.text('Add page photos'));

        expect(
          find.text(
            "IMG_0001.HEIC is larger than 50 MB, so it can't be attached.",
          ),
          findsOneWidget,
        );
        expect(await storedNames(app, draft), ['Plan 2024.PDF']);
      },
    );

    testWidgets(
      'S02-11 AC7: a photo picked through "Add documents" and a document through "Add page photos" are each attached as their kind; an unknown file rejects the pick',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openWizard(tester, app);

        app.picker.next = pickedFile('IMG_0001.jpg', size: 2100000);
        await tapVisible(tester, find.text('Choose documents'));
        expect(find.text('Page photo · 2.1 MB'), findsOneWidget);

        app.picker.next = pickedFile('Amendment.pdf', size: 1200000);
        await tapVisible(tester, find.text('Add page photos'));
        expect(find.text('Document · 1.2 MB'), findsOneWidget);
        expect(
          [
            for (final d in await app.planDocuments.documentsFor(draft.id))
              d.mimeType,
          ],
          ['image/jpeg', 'application/pdf'],
        );

        app.picker.nextFiles = [
          pickedFile('IMG_0002.jpg'),
          pickedFile('Photo.gif'),
        ];
        await tapVisible(tester, find.text('Add page photos'));
        expect(
          find.text(
            "Photo.gif can't be attached. Choose PDF, Word (DOC or DOCX), "
            'OpenDocument (ODT), RTF or text (TXT) files, or photos of the '
            'pages (JPG, PNG, HEIC or TIFF).',
          ),
          findsOneWidget,
        );
        expect(await storedNames(app, draft), [
          'IMG_0001.jpg',
          'Amendment.pdf',
        ]);
      },
    );

    testWidgets(
      'S02-11 AC8: the "Plan files" sheet lists the document and photos in order; a photo opens with its MIME type, or names HEIC when no app can',
      (tester) async {
        final (app, _, draft) = await appWithDraft(step: 3);
        await attachAc2Files(app, draft);
        final heic = (await app.planDocuments.documentsFor(draft.id))[1];
        await openWizard(tester, app);

        await tester.tap(find.byTooltip('View plan document'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsOneWidget);
        expect(rowNames(tester), [
          'Plan 2024.PDF',
          'IMG_0001.HEIC',
          'IMG_0002.jpg',
          'Scan 3.TIFF',
        ]);
        expect(find.text('Document · 2.4 MB'), findsOneWidget);
        expect(find.text('Page photo · 2.1 MB'), findsOneWidget);

        app.opener.result = DocumentOpenResult.noAppToOpen;
        await tester.tap(find.text('IMG_0001.HEIC'));
        await tester.pumpAndSettle();
        expect(app.opener.calls.single.path, '/app-docs/${heic.localPath}');
        expect(app.opener.calls.single.mimeType, 'image/heic');
        expect(
          find.text(
            'No app on this phone can open HEIC files. Install one from the '
            'Play Store and try again.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S02-11 AC8: with exactly one file, a photo, "View plan document" opens it directly',
      (tester) async {
        final (app, _, draft) = await appWithDraft(step: 2);
        final photo = await app.importService.attachDocument(
          draft.id,
          pickedFile('Scan 3.TIFF'),
        );
        await openWizard(tester, app);

        await tester.tap(find.byTooltip('View plan document'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsNothing);
        expect(app.opener.calls.single.path, '/app-docs/${photo.localPath}');
        expect(app.opener.calls.single.mimeType, 'image/tiff');
      },
    );

    testWidgets(
      'S02-11 AC9: Review\'s "Plan document" counts documents and page photos',
      (tester) async {
        final (app, _, draft) = await appWithDraft(step: 5);
        await attachAc2Files(app, draft);
        final files = await app.planDocuments.documentsFor(draft.id);
        await openWizard(tester, app);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.text('1 document and 3 page photos'), findsOneWidget);

        await app.importService.removeFile(draft.id, files[0].id);
        await tester.pumpAndSettle();
        expect(find.text('3 page photos'), findsOneWidget);

        await app.importService.removeFile(draft.id, files[1].id);
        await app.importService.removeFile(draft.id, files[2].id);
        await tester.pumpAndSettle();
        expect(find.text('1 page photo'), findsOneWidget);

        await app.importService.removeAllFiles(draft.id);
        await app.importService.attachFiles(draft.id, [
          pickedFile('Plan.pdf'),
          pickedFile('IMG_0001.jpg'),
          pickedFile('Amendment.docx'),
        ]);
        await tester.pumpAndSettle();
        expect(find.text('2 documents and 1 page photo'), findsOneWidget);
      },
    );

    testWidgets(
      'S02-11 AC10: discarding with the four files says "The 4 attached files …" and deletes every link, row and copy',
      (tester) async {
        final (app, property, draft) = await appWithDraft(step: 2);
        await attachAc2Files(app, draft);
        final files = await app.planDocuments.documentsFor(draft.id);
        await openWizard(tester, app);

        await openDiscardDialog(tester);
        expect(
          find.text(
            'The 4 attached files and the plan entered in the wizard will be '
            'deleted. $_stays',
          ),
          findsOneWidget,
        );
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(await app.draftOf(property.id), isNull);
        expect(
          (await app.db.select(app.db.planDocuments).get()).every(
            (l) => l.deletedAt != null,
          ),
          isTrue,
        );
        expect(
          (await app.db.select(app.db.documents).get()).every(
            (d) => d.deletedAt != null,
          ),
          isTrue,
        );
        expect(app.store.files, isEmpty);
        expect(app.store.deleted.toSet(), {for (final d in files) d.localPath});
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'S02-11 AC12: step 1 with a PDF and 3 page photos meets the tap-target and text-contrast guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final (app, _, draft) = await appWithDraft();
          await attachAc2Files(app, draft);
          await openWizard(tester, app);
          expect(rowNames(tester), hasLength(4));

          final handle = tester.ensureSemantics();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }
  });
}
