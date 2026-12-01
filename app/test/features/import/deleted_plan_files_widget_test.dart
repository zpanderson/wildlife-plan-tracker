// S03-31 AC5 to AC7 and AC14 (step 1): a plan file whose document row is
// deleted shows as "<name> (deleted)" in step 1, the "Plan files" sheet,
// Review and the Plan screen, and is never opened (Q110 (b), O18).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_document.dart';
import 'package:wildlife_plan_tracker/core/widgets/plan_files.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

const _deletedMessage = "This file was deleted, so it's no longer available.";

/// The titles of the file rows on screen, top to bottom.
List<String> rowTitles(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(
    find.descendant(
      of: find.byType(PlanFileTile),
      matching: find.byType(ListTile),
    ),
  ))
    ((tile.title! as Text).data!),
];

/// Deletes the document row of the file named [name] linked to
/// [versionId], as a restore from elsewhere could leave it; its link and
/// copy stay.
Future<Document> deleteDocument(
  TestApp app,
  String versionId,
  String name,
) async {
  final document = (await app.planDocuments.documentsFor(versionId))
      .singleWhere((d) => d.fileName == name);
  await app.documents.softDelete(document.id);
  return document;
}

/// A saved plan with [files], whose B.pdf document row is deleted.
Future<SavedPlan> planWithDeletedB({
  List<String> files = const ['A.pdf', 'B.pdf'],
}) async {
  final plan = await appWithSavedPlan(files: files);
  await deleteDocument(plan.app, plan.version.id, 'B.pdf');
  return plan;
}

void dismissSnackBar(WidgetTester tester) {
  ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
      .removeCurrentSnackBar();
}

/// Taps the row titled [title] and expects the deleted file's snackbar,
/// with no call to the opener.
Future<void> expectDeletedOnTap(
  WidgetTester tester,
  TestApp app,
  String title,
) async {
  final calls = app.opener.calls.length;
  await tapVisible(tester, find.text(title));
  expect(find.text(_deletedMessage), findsOneWidget);
  expect(app.opener.calls, hasLength(calls));
  dismissSnackBar(tester);
  await tester.pumpAndSettle();
}

void main() {
  test('S03-31 AC5: the title and the message', () {
    expect(planFileTitle('B.pdf', deleted: true), 'B.pdf (deleted)');
    expect(planFileTitle('A.pdf', deleted: false), 'A.pdf');
    expect(deletedPlanFileMessage, _deletedMessage);
    expect(
      planDocumentLabel([
        (
          fileName: planFileTitle('B.pdf', deleted: true),
          kind: PlanFileKind.document,
        ),
      ]),
      'B.pdf (deleted)',
    );
  });

  testWidgets(
    'S03-31 AC5: on the import wizard\'s step 1, B.pdf is in its place, titled "B.pdf (deleted)" with its icon and subtitle; tapping it shows the snackbar and doesn\'t open it, though its copy is on the phone; A.pdf opens',
    (tester) async {
      useTallScreen(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      final draft = await app.plans.getOrCreateDraft(property.id);
      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(
          importStep: Value(1),
          startYear: Value(2026),
          activities: Value([Activity.census]),
        ),
      );
      await app.importService.attachFiles(draft.id, [
        pickedFile('A.pdf'),
        pickedFile('B.pdf'),
        pickedFile('C.jpg'),
      ]);
      final b = await deleteDocument(app, draft.id, 'B.pdf');
      await app.pump(tester);
      await tapVisible(tester, find.text('Continue'));

      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)', 'C.jpg']);
      final bRow = find.ancestor(
        of: find.text('B.pdf (deleted)'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: bRow, matching: find.text('Document · 2.4 MB')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: bRow,
          matching: find.byIcon(Icons.description_outlined),
        ),
        findsOneWidget,
      );
      expect(app.store.files.keys, contains(b.fileKey!.relativePath));

      await expectDeletedOnTap(tester, app, 'B.pdf (deleted)');
      expect(app.store.deleted, isEmpty);

      await tapVisible(tester, find.text('A.pdf'));
      expect(app.opener.calls, hasLength(1));
      expect(app.opener.calls.single.path, endsWith('.pdf'));
      expect(find.text(_deletedMessage), findsNothing);
    },
  );

  testWidgets(
    'S03-31 AC5, AC6: the Plan screen reads "2 documents" and "View files" lists both; the edit wizard\'s step 1, the "Plan files" sheet from "View plan document" and Review show B.pdf as deleted and never open it',
    (tester) async {
      final plan = await planWithDeletedB();
      final app = plan.app;
      await pumpTall(app, tester);
      await openPlanScreen(tester);

      expect(planDocumentValue('2 documents'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'View files'));
      expect(find.text('Plan files'), findsOneWidget);
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);
      await tapVisible(tester, find.text('B.pdf (deleted)'));
      expect(find.text('Plan files'), findsNothing);
      expect(find.text(_deletedMessage), findsOneWidget);
      expect(app.opener.calls, isEmpty);
      dismissSnackBar(tester);
      await tester.pumpAndSettle();

      // "Edit plan" starts, with both files (AC3).
      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
      expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);
      await expectDeletedOnTap(tester, app, 'B.pdf (deleted)');

      await nextStep(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      await tester.tap(find.byTooltip('View plan document'));
      await tester.pumpAndSettle();
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);
      await tester.tap(find.text('B.pdf (deleted)'));
      await tester.pumpAndSettle();
      expect(find.text(_deletedMessage), findsOneWidget);
      expect(app.opener.calls, isEmpty);
      dismissSnackBar(tester);
      await tester.pumpAndSettle();

      await toReview(tester);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('review-property')),
          matching: find.text('2 documents'),
        ),
        findsOneWidget,
      );
      expect(app.store.deleted, isEmpty);
    },
  );

  testWidgets(
    'S03-31 AC6: with B.pdf the only file, Review and the Plan screen read "B.pdf (deleted)", and "Open" and "View plan document" show the snackbar',
    (tester) async {
      final plan = await planWithDeletedB(files: ['B.pdf']);
      final app = plan.app;
      await pumpTall(app, tester);
      await openPlanScreen(tester);

      expect(planDocumentValue('B.pdf (deleted)'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Open'));
      expect(find.text(_deletedMessage), findsOneWidget);
      expect(app.opener.calls, isEmpty);
      dismissSnackBar(tester);
      await tester.pumpAndSettle();

      await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
      await nextStep(tester);
      await tester.tap(find.byTooltip('View plan document'));
      await tester.pumpAndSettle();
      expect(find.text('Plan files'), findsNothing);
      expect(find.text(_deletedMessage), findsOneWidget);
      expect(app.opener.calls, isEmpty);
      dismissSnackBar(tester);
      await tester.pumpAndSettle();

      await toReview(tester);
      expect(find.text('B.pdf (deleted)'), findsOneWidget);
      expect(app.store.deleted, isEmpty);
    },
  );

  testWidgets(
    'S03-31 AC7: on step 1, B.pdf\'s File options move it, Replace puts the new file in its place, and Remove unlinks it, leaving its document row as it was and its copy on the phone',
    (tester) async {
      final plan = await planWithDeletedB(files: ['A.pdf', 'B.pdf', 'C.pdf']);
      final app = plan.app;
      final b = (await app.planDocuments.documentsFor(plan.version.id))[1];
      final bPath = b.fileKey!.relativePath;
      await pumpTall(app, tester);
      await openEditWizard(tester);
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)', 'C.pdf']);

      await fileOption(tester, 'B.pdf (deleted)', 'Move up');
      expect(rowTitles(tester), ['B.pdf (deleted)', 'A.pdf', 'C.pdf']);
      await fileOption(tester, 'B.pdf (deleted)', 'Move down');
      expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)', 'C.pdf']);

      app.picker.next = pickedFile('D.pdf');
      await fileOption(tester, 'B.pdf (deleted)', 'Replace');
      expect(rowTitles(tester), ['A.pdf', 'D.pdf', 'C.pdf']);
      final draft = (await app.plans.getEditDraft(plan.property.id))!;
      final documents = await app.planDocuments.documentsFor(draft.id);
      expect(
        [for (final d in documents) d.fileName],
        ['A.pdf', 'D.pdf', 'C.pdf'],
      );
      // B.pdf's row is as it was, and its copy stays: the saved version
      // still links it.
      final bRow = await (app.db.select(
        app.db.documents,
      )..where((d) => d.id.equals(b.id))).getSingle();
      expect(bRow, b);
      expect(app.store.files.keys, contains(bPath));
      expect(app.store.deleted, isEmpty);
    },
  );

  testWidgets(
    'S03-31 AC7: Remove on B.pdf unlinks it, leaving its row as it was and its copy on the phone',
    (tester) async {
      final plan = await planWithDeletedB();
      final app = plan.app;
      final b = (await app.planDocuments.documentsFor(plan.version.id))[1];
      await pumpTall(app, tester);
      await openEditWizard(tester);

      await fileOption(tester, 'B.pdf (deleted)', 'Remove');
      final remove = find.widgetWithText(TextButton, 'Remove');
      if (remove.evaluate().isNotEmpty) {
        await tester.tap(remove);
        await tester.pumpAndSettle();
      }
      expect(rowTitles(tester), ['A.pdf']);
      final bRow = await (app.db.select(
        app.db.documents,
      )..where((d) => d.id.equals(b.id))).getSingle();
      expect(bRow, b);
      expect(app.store.files.keys, contains(b.fileKey!.relativePath));
      expect(app.store.deleted, isEmpty);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'S03-31 AC14: step 1 with A.pdf and B.pdf (deleted) meets the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final plan = await planWithDeletedB();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);
        final handle = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      },
    );
  }
}
