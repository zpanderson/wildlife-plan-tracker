// QA round 4, S02-10 and S02-11 in the wizard: the corrected S02-11 AC6
// example on screen, untrusted names as shown, Cancel in the remove dialogs,
// each type's "no app" message, the "Plan files" sheet on every step, moves
// at the ends of the list, and the busy state while a pick is copied.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/widgets/plan_files.dart';

import '../../support/test_app.dart';

const _stays =
    'Property details, such as county and acres, stay on the property. '
    // S15-7 (2026-12-25, D103): what the map keeps is named too.
    'Places you drew and the boundary stay on the map.';

void _screen(WidgetTester tester, {double width = 540, double height = 1300}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// An app with the current property "Home Ranch" and its draft at [step],
/// with a start year and census ticked so every step can show.
Future<(TestApp, Property, PlanVersion)> _appWithDraft({int step = 1}) async {
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
    wildlifeAcres: 800,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await _setStep(app, draft, step);
  return (app, property, draft);
}

Future<void> _setStep(TestApp app, PlanVersion draft, int step) =>
    app.plans.updateDraft(
      draft.id,
      PlanVersionsCompanion(
        importStep: Value(step),
        startYear: const Value(2026),
        activities: const Value([Activity.census]),
      ),
    );

/// 2026-12-23 (S14-4): on a taller screen than the default, unless the test
/// set its own: each row has a line under it now, and [_rowNames] sees only
/// the rows that are built.
Future<void> _openWizard(WidgetTester tester, TestApp app) async {
  if (tester.view.physicalSize == const Size(2400, 1800)) {
    tester.view.physicalSize = const Size(2400, 3000);
    addTearDown(tester.view.reset);
  }
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
}

/// The names in the rows on screen (step 1 or the sheet), top to bottom.
List<String> _rowNames(WidgetTester tester) => [
  for (final tile in tester.widgetList<PlanFileTile>(find.byType(PlanFileTile)))
    tile.document.fileName,
];

Future<List<String>> _storedNames(TestApp app, PlanVersion draft) async => [
  for (final d in await app.planDocuments.documentsFor(draft.id)) d.fileName,
];

Future<List<int>> _storedPositions(TestApp app, PlanVersion draft) async => [
  for (final l in await app.planDocuments.linksFor(draft.id)) l.position,
];

void _dismissSnackBar(WidgetTester tester) {
  ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
      .removeCurrentSnackBar();
}

Finder _menuOf(String fileName) => find.descendant(
  of: find.ancestor(of: find.text(fileName), matching: find.byType(ListTile)),
  matching: find.byWidgetPredicate((w) => w is PopupMenuButton),
);

Finder _handleOf(String fileName) => find.descendant(
  of: find.ancestor(of: find.text(fileName), matching: find.byType(ListTile)),
  matching: find.byIcon(Icons.drag_handle),
);

Future<void> _openDiscardDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Discard import'));
  await tester.pumpAndSettle();
}

/// The step's vertical scroll view.
Finder _vertical() => find
    .byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    )
    .first;

/// How far [scrollable] is scrolled, to compare rows' places in its content.
double _scrolledBy(WidgetTester tester, Finder scrollable) =>
    tester.state<ScrollableState>(scrollable).position.pixels;

ButtonStyleButton _button(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text(label),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    );

void main() {
  test('QA S02-11 AC9: the "Plan document" label at 100 files and with one kind only', () {
    ({String fileName, PlanFileKind kind}) doc(String n) =>
        (fileName: n, kind: PlanFileKind.document);
    ({String fileName, PlanFileKind kind}) photo(String n) =>
        (fileName: n, kind: PlanFileKind.image);
    expect(
      planDocumentLabel([
        doc('Plan.pdf'),
        for (var i = 0; i < 99; i++) photo('IMG_$i.jpg'),
      ]),
      '1 document and 99 page photos',
    );
    expect(
      planDocumentLabel([for (var i = 0; i < 100; i++) photo('IMG_$i.jpg')]),
      '100 page photos',
    );
    expect(
      planDocumentLabel([for (var i = 0; i < 100; i++) doc('Part $i.txt')]),
      '100 documents',
    );
    // Photos listed first still count documents first.
    expect(
      planDocumentLabel([photo('a.png'), photo('b.png'), doc('c.rtf')]),
      '1 document and 2 page photos',
    );
    expect(planDocumentLabel([photo('Scan.tif')]), '1 page photo');
    expect(planDocumentLabel([doc('Plan.TXT')]), 'Plan.TXT');
  });

  testWidgets(
    'QA S02-11 AC6: with a PDF and 98 photos attached, "Add page photos" picking 2 shows the 100-files message and attaches neither; picking 1 is accepted, and Discard then counts 100 files',
    (tester) async {
      final (app, _, draft) = await _appWithDraft();
      await app.importService.attachFiles(draft.id, [
        pickedFile('Plan.pdf', size: 1000000),
      ]);
      await app.importService.attachFiles(draft.id, [
        for (var i = 1; i <= 98; i++) pickedFile('IMG_$i.jpg', size: 1000000),
      ]);
      await _openWizard(tester, app);
      final scrollable = _vertical();

      app.picker.nextFiles = [
        pickedFile('IMG_99.jpg', size: 1000000),
        pickedFile('IMG_100.jpg', size: 1000000),
      ];
      await tester.scrollUntilVisible(
        find.text('Add page photos'),
        600,
        scrollable: scrollable,
      );
      await tapVisible(tester, find.text('Add page photos'));
      expect(
        find.text(
          'A plan can have up to 100 attached files, counting documents and '
          'page photos together.',
        ),
        findsOneWidget,
      );
      expect(await _storedPositions(app, draft), hasLength(99));
      expect(app.store.files, hasLength(99));
      _dismissSnackBar(tester);
      await tester.pumpAndSettle();

      app.picker.nextFiles = [pickedFile('IMG_99.jpg', size: 1000000)];
      await tapVisible(tester, find.text('Add page photos'));
      expect(await _storedPositions(app, draft), [
        for (var i = 1; i <= 100; i++) i,
      ]);
      expect(find.byType(SnackBar), findsNothing);
      await tester.scrollUntilVisible(
        find.text('IMG_99.jpg'),
        600,
        scrollable: scrollable,
      );
      expect(find.text('IMG_99.jpg'), findsOneWidget);

      await _openDiscardDialog(tester);
      expect(
        find.text(
          'The 100 attached files and the plan entered in the wizard will be '
          'deleted. $_stays',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await _storedPositions(app, draft), hasLength(100));
    },
  );

  testWidgets(
    'QA S02-10: untrusted names show cleaned and wrap without overflow at 320 dp, on step 1 and in the "Plan files" sheet',
    (tester) async {
      // Attached at 540 dp, then shown at 320 dp: the empty state's
      // "Continue without a document" bar overflows below about 420 dp in
      // the test font, where every glyph is 1 em wide (QA report,
      // observation 38).
      _screen(tester, width: 540, height: 640);
      final (app, _, draft) = await _appWithDraft();
      await _openWizard(tester, app);

      final spaced = 'Wildlife management plan for Home Ranch ' * 7;
      app.picker.nextFiles = [
        pickedFile('../../Download/\u202Egpj.Plan 2024.PDF'),
        pickedFile('${spaced.trim()}.pdf'),
        pickedFile('${'B' * 300}.jpg'),
      ];
      await tapVisible(tester, find.text('Choose documents'));
      final expected = [
        'gpj.Plan 2024.PDF',
        planFileName('${spaced.trim()}.pdf'),
        '${'B' * 250}….jpg',
      ];
      expect(await _storedNames(app, draft), expected);
      expect(expected[1].length, 255);
      tester.view.physicalSize = const Size(640, 1280);
      await tester.pumpAndSettle();
      final scrollable = _vertical();
      for (final name in expected) {
        await tester.scrollUntilVisible(
          find.text(name),
          200,
          scrollable: scrollable,
        );
        final rect = tester.getRect(find.text(name));
        expect(rect.right, lessThanOrEqualTo(320), reason: name);
        expect(rect.left, greaterThanOrEqualTo(0), reason: name);
      }
      expect(tester.takeException(), isNull);

      await tester.scrollUntilVisible(
        find.widgetWithText(TextButton, 'Next'),
        200,
        scrollable: scrollable,
      );
      await tapVisible(tester, find.widgetWithText(TextButton, 'Next'));
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      await tester.tap(find.byTooltip('View plan document'));
      await tester.pumpAndSettle();
      expect(find.text('Plan files'), findsOneWidget);
      // The sheet's list is lazy and the long names make tall rows, so each
      // row is scrolled into view in turn, in order.
      final sheetList = find
          .descendant(
            of: find.byType(BottomSheet),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .first;
      var lastTop = double.negativeInfinity;
      for (final name in expected) {
        final row = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text(name),
        );
        await tester.scrollUntilVisible(row, 100, scrollable: sheetList);
        final rect = tester.getRect(row);
        expect(rect.right, lessThanOrEqualTo(320), reason: name);
        expect(rect.left, greaterThanOrEqualTo(0), reason: name);
        // Each row comes after the one before it.
        final tile = tester.widget<PlanFileTile>(
          find.ancestor(of: row, matching: find.byType(PlanFileTile)),
        );
        expect(tile.document.fileName, name);
        expect(
          tester.getTopLeft(row).dy + _scrolledBy(tester, sheetList),
          greaterThan(lastTop),
          reason: name,
        );
        lastTop = tester.getTopLeft(row).dy + _scrolledBy(tester, sheetList);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'QA S01-9 AC13 S02-10 AC9: Review shows a cleaned 255-character document name in full at 320 dp',
    (tester) async {
      _screen(tester, width: 320, height: 640);
      final (app, _, draft) = await _appWithDraft(step: 5);
      final name = '${'Plan for the Home Ranch, Llano County ' * 8}.docx';
      await app.importService.attachFiles(draft.id, [pickedFile('a/b/$name')]);
      final stored = planFileName(name);
      expect(stored.length, 255);
      await _openWizard(tester, app);
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(stored),
        200,
        scrollable: _vertical(),
      );
      final text = tester.widget<Text>(find.text(stored));
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      expect(tester.getRect(find.text(stored)).right, lessThanOrEqualTo(320));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'QA S02-10 AC6 S02-11 AC4 S02-10 AC8: Cancel in "Remove …?", "Remove all 2 files?" and "Discard this plan import?" changes nothing; one file has no "Remove all"',
    (tester) async {
      final (app, _, draft) = await _appWithDraft();
      await app.importService.attachFiles(draft.id, [
        pickedFile('Plan.odt'),
        pickedFile('IMG_1.png'),
      ]);
      await _openWizard(tester, app);

      await fileOption(tester, 'Plan.odt', 'Remove');
      expect(find.text('Remove Plan.odt?'), findsOneWidget);
      expect(
        find.text(
          'It will be removed from the plan. Nothing else in the plan changes.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await _storedNames(app, draft), ['Plan.odt', 'IMG_1.png']);

      await tapVisible(tester, find.text('Remove all'));
      expect(find.text('Remove all 2 files?'), findsOneWidget);
      expect(
        find.text(
          'They will be removed from the plan. Nothing else in the plan '
          'changes.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await _storedNames(app, draft), ['Plan.odt', 'IMG_1.png']);
      expect(app.store.files, hasLength(2));

      await _openDiscardDialog(tester);
      expect(
        find.text(
          'The 2 attached files and the plan entered in the wizard will be '
          'deleted. $_stays',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await app.draftOf(draft.propertyId), isNotNull);
      expect(await _storedNames(app, draft), ['Plan.odt', 'IMG_1.png']);

      await fileOption(tester, 'Plan.odt', 'Remove');
      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(_rowNames(tester), ['IMG_1.png']);
      expect(find.text('Remove all'), findsNothing);
      expect(find.byIcon(Icons.drag_handle), findsNothing);
    },
  );

  testWidgets(
    'QA S02-10 AC7 S02-11 AC8: with no app, the message names each type, each file opens alone with its MIME type, a Sprint 1 file without an extension uses its MIME type, and an unknown one reads as missing (S03-23)',
    (tester) async {
      _screen(tester, height: 2400);
      final (app, property, draft) = await _appWithDraft();
      const types = <(String, String, String)>[
        ('Plan.pdf', 'application/pdf', 'PDF'),
        ('Plan.doc', 'application/msword', 'Word'),
        (
          'Plan.docx',
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          'Word',
        ),
        (
          'Plan.odt',
          'application/vnd.oasis.opendocument.text',
          'OpenDocument text',
        ),
        ('Plan.rtf', 'application/rtf', 'RTF'),
        ('Plan.txt', 'text/plain', 'text'),
        ('Page.jpg', 'image/jpeg', 'JPEG'),
        ('Page.JPEG', 'image/jpeg', 'JPEG'),
        ('Page.png', 'image/png', 'PNG'),
        ('Page.heic', 'image/heic', 'HEIC'),
        ('Page.HEIF', 'image/heif', 'HEIC'),
        ('Page.tif', 'image/tiff', 'TIFF'),
        ('Page.tiff', 'image/tiff', 'TIFF'),
      ];
      await app.importService.attachFiles(draft.id, [
        for (final (name, _, _) in types) pickedFile(name),
      ]);
      // Rows written before S02-10, with no extension in the name. S03-23:
      // the copy is where S01-8 put it, `<documentId>.pdf`, and the path is
      // built from the row's ids and MIME type, never read from it.
      const legacyId = '5d6e7f80-91a2-4b3c-8d4e-5f60718293a4';
      final legacy = await app.documents.add(
        id: legacyId,
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Plan',
        localPath: 'documents/${property.id}/$legacyId.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 2400000,
      );
      final unknown = await app.documents.add(
        propertyId: property.id,
        kind: DocumentKind.planSource,
        fileName: 'Notes',
        localPath: 'documents/${property.id}/notes.bin',
        mimeType: 'application/octet-stream',
        sizeBytes: 10,
      );
      await app.planDocuments.link(draft.id, [legacy.id, unknown.id]);
      final stored = await app.planDocuments.documentsFor(draft.id);
      await _openWizard(tester, app);
      app.opener.result = DocumentOpenResult.noAppToOpen;

      final all = <(String, String, String?)>[
        for (final (name, mime, type) in types) (name, mime, type),
        ('Plan', 'application/pdf', 'PDF'),
      ];
      for (final (i, (name, mime, type)) in all.indexed) {
        await tapVisible(tester, find.text(name));
        expect(app.opener.calls, hasLength(i + 1), reason: name);
        expect(app.opener.calls.last.mimeType, mime, reason: name);
        expect(
          app.opener.calls.last.path,
          '/app-docs/${stored[i].localPath}',
          reason: name,
        );
        final what = type == null ? 'this file' : '$type files';
        expect(
          find.text(
            'No app on this phone can open $what. Install one from the Play '
            'Store and try again.',
          ),
          findsOneWidget,
          reason: name,
        );
        _dismissSnackBar(tester);
        await tester.pumpAndSettle();
      }
      // S03-23: a row whose type isn't known names no file the store can
      // reach (the app never stored one), so nothing is opened and it reads
      // as missing. Before S03-23 its stored path was opened and the
      // message said "this file".
      await tapVisible(tester, find.text('Notes'));
      expect(app.opener.calls, hasLength(all.length));
      expect(
        find.text('This file is no longer on this phone.'),
        findsOneWidget,
      );
      _dismissSnackBar(tester);
      await tester.pumpAndSettle();
      // The Sprint 1 rows show by their MIME type's kind.
      expect(find.text('Document · 2.4 MB'), findsWidgets);
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('Plan'),
            matching: find.byType(ListTile),
          ),
          matching: find.byIcon(Icons.description_outlined),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'QA S02-10 AC9 S02-11 AC8: on steps 2 to 5, "View plan document" lists the files in order; a tap outside closes the sheet and opens nothing; step 1 has no such action; one file opens directly',
    (tester) async {
      final (app, _, draft) = await _appWithDraft();
      await app.importService.attachFiles(draft.id, [
        pickedFile('Plan 2024.PDF'),
        pickedFile('IMG_0001.HEIC'),
        pickedFile('Scan 3.TIFF'),
      ]);
      await _openWizard(tester, app);
      expect(find.byTooltip('View plan document'), findsNothing);

      for (final step in [2, 3, 4, 5]) {
        await _setStep(app, draft, step);
        await tester.pumpWidget(const SizedBox());
        await _openWizard(tester, app);
        expect(find.textContaining('Step $step of 5'), findsOneWidget);
        await tester.tap(find.byTooltip('View plan document'));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsOneWidget, reason: '$step');
        expect(_rowNames(tester), [
          'Plan 2024.PDF',
          'IMG_0001.HEIC',
          'Scan 3.TIFF',
        ], reason: '$step');
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(find.text('Plan files'), findsNothing, reason: '$step');
        expect(app.opener.calls, isEmpty, reason: '$step');
      }

      await tester.tap(find.byTooltip('View plan document'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scan 3.TIFF'));
      await tester.pumpAndSettle();
      expect(app.opener.calls.single.mimeType, 'image/tiff');
      expect(find.text('Plan files'), findsNothing);

      final files = await app.planDocuments.documentsFor(draft.id);
      await app.importService.removeFile(draft.id, files[0].id);
      await app.importService.removeFile(draft.id, files[1].id);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('View plan document'));
      await tester.pumpAndSettle();
      expect(find.text('Plan files'), findsNothing);
      expect(app.opener.calls, hasLength(2));
      expect(app.opener.calls.last.mimeType, 'image/tiff');
    },
  );

  testWidgets(
    'QA S02-11 AC3: "Move down" on the first row, "Move up" on the last, and dragging the first row below the last each save positions 1 to n at once',
    (tester) async {
      final (app, _, draft) = await _appWithDraft();
      await app.importService.attachFiles(draft.id, [
        pickedFile('Plan 2024.PDF'),
        pickedFile('IMG_0001.HEIC'),
        pickedFile('IMG_0002.jpg'),
        pickedFile('Scan 3.TIFF'),
      ]);
      await _openWizard(tester, app);

      await fileOption(tester, 'Plan 2024.PDF', 'Move down');
      expect(await _storedNames(app, draft), [
        'IMG_0001.HEIC',
        'Plan 2024.PDF',
        'IMG_0002.jpg',
        'Scan 3.TIFF',
      ]);
      await fileOption(tester, 'Scan 3.TIFF', 'Move up');
      expect(await _storedNames(app, draft), [
        'IMG_0001.HEIC',
        'Plan 2024.PDF',
        'Scan 3.TIFF',
        'IMG_0002.jpg',
      ]);
      expect(_rowNames(tester), await _storedNames(app, draft));

      final handle = _handleOf('IMG_0001.HEIC');
      final bottom = tester.getBottomLeft(find.text('IMG_0002.jpg')).dy;
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      final distance = bottom - tester.getCenter(handle).dy + 30;
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, distance / 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(await _storedNames(app, draft), [
        'Plan 2024.PDF',
        'Scan 3.TIFF',
        'IMG_0002.jpg',
        'IMG_0001.HEIC',
      ]);
      expect(await _storedPositions(app, draft), [1, 2, 3, 4]);
      expect(_rowNames(tester), await _storedNames(app, draft));
    },
  );

  testWidgets(
    'QA S02-10 S02-11: while a pick is being copied, the add buttons, Remove all, Next and each row\'s menu and handle are disabled, so no second action starts',
    (tester) async {
      final (app, _, draft) = await _appWithDraft();
      await app.importService.attachFiles(draft.id, [
        pickedFile('Plan.pdf'),
        pickedFile('IMG_1.jpg'),
      ]);
      await _openWizard(tester, app);

      // No size from the picker, so the store reads the bytes, which arrive
      // only when the test sends them.
      final bytes = StreamController<List<int>>();
      app.picker.nextFiles = [
        PickedFile(name: 'Slow scan.tiff', openRead: () => bytes.stream),
      ];
      await tester.tap(find.text('Add page photos'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(app.picker.calls, 1);
      for (final label in [
        'Add documents',
        'Add page photos',
        'Remove all',
        'Next',
      ]) {
        expect(_button(tester, label).onPressed, isNull, reason: label);
      }
      for (final name in ['Plan.pdf', 'IMG_1.jpg']) {
        expect(
          (tester.widget(_menuOf(name)) as PopupMenuButton).enabled,
          isFalse,
          reason: name,
        );
        expect(
          tester
              .widget<ReorderableDragStartListener>(
                find.ancestor(
                  of: _handleOf(name),
                  matching: find.byType(ReorderableDragStartListener),
                ),
              )
              .enabled,
          isFalse,
          reason: name,
        );
      }
      await tester.tap(find.text('Add documents'), warnIfMissed: false);
      await tester.pump();
      expect(app.picker.calls, 1);

      bytes.add(List.filled(2100000, 0));
      await bytes.close();
      await tester.pumpAndSettle();
      expect(await _storedNames(app, draft), [
        'Plan.pdf',
        'IMG_1.jpg',
        'Slow scan.tiff',
      ]);
      expect(find.text('Page photo · 2.1 MB'), findsOneWidget);
      for (final label in [
        'Add documents',
        'Add page photos',
        'Remove all',
        'Next',
      ]) {
        expect(_button(tester, label).onPressed, isNotNull, reason: label);
      }
    },
  );
}
