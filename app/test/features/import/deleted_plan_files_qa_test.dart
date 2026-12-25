// QA, Sprint 3 round 6b: S03-31 AC3, AC4 and AC7 probes with a plan file
// whose document row is deleted: the discard dialog counts only the file
// attached during the edit, removing the deleted file then discarding
// keeps it, and two saved versions linking it keep its copy through the
// sweep.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/file_sweep.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';
import 'deleted_plan_files_widget_test.dart' show planWithDeletedB, rowTitles;

Finder _dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

Future<void> _discard(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Discard changes'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('QA S03-31 AC3: with B.pdf (deleted) and a file attached during '
      'the edit, the discard dialog counts 1 file; Discard deletes only the '
      'new copy and the saved version keeps A.pdf and B.pdf', (tester) async {
    final plan = await planWithDeletedB();
    final app = plan.app;
    final before = await app.planDocuments.documentsFor(plan.version.id);
    await pumpTall(app, tester);
    await openEditWizard(tester);
    expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)']);

    app.picker.nextFiles = [pickedFile('C.pdf')];
    await tapVisible(tester, find.text('Add documents'));
    expect(rowTitles(tester), ['A.pdf', 'B.pdf (deleted)', 'C.pdf']);
    final cPath = app.store.files.keys.singleWhere(
      (path) => !before.any((d) => d.localPath == path),
    );

    await _discard(tester);
    expect(
      find.text(
        'The saved plan stays as it is. Property details you changed, such '
        'as county and acres, are kept. '
        // S15-7 (2026-12-25, D103): what the map keeps is named too.
        "Changes to places are kept for the saved plan's practices, and places "
        'you drew and the boundary stay on the map. The file you attached while editing '
        'will be deleted.',
      ),
      findsOneWidget,
    );
    await tester.tap(_dialogButton('Discard'));
    await tester.pumpAndSettle();
    expect(app.store.deleted, [cPath]);
    final after = await app.planDocuments.documentsFor(plan.version.id);
    expect([for (final d in after) d.title], ['A.pdf', 'B.pdf (deleted)']);
    for (final d in before) {
      expect(app.store.files.keys, contains(d.localPath));
    }
  });

  testWidgets('QA S03-31 AC7: removing B.pdf (deleted) on step 1, then '
      'discarding, counts no file and leaves the saved version and every '
      'copy as they were', (tester) async {
    final plan = await planWithDeletedB();
    final app = plan.app;
    await pumpTall(app, tester);
    await openEditWizard(tester);
    await fileOption(tester, 'B.pdf (deleted)', 'Remove');
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, 'Remove'),
    );
    if (confirm.evaluate().isNotEmpty) {
      await tester.tap(confirm);
      await tester.pumpAndSettle();
    }
    expect(rowTitles(tester), ['A.pdf']);
    await _discard(tester);
    expect(
      find.text(
        'The saved plan stays as it is. Property details you changed, such '
        'as county and acres, are kept. '
        "Changes to places are kept for the saved plan's practices, and places "
        'you drew and the boundary stay on the map.',
      ),
      findsOneWidget,
    );
    await tester.tap(_dialogButton('Discard'));
    await tester.pumpAndSettle();
    expect(app.store.deleted, isEmpty);
    expect(
      [
        for (final d in await app.planDocuments.documentsFor(plan.version.id))
          d.title,
      ],
      ['A.pdf', 'B.pdf (deleted)'],
    );
  });

  testWidgets('QA S03-31 AC4: B.pdf (deleted) linked by version 1 and by '
      'version 2 (saved as a new version) keeps its copy through the sweep '
      'after version 2 drops it; once nothing links it, the sweep deletes '
      'it', (tester) async {
    final plan = await planWithDeletedB();
    final app = plan.app;
    final version2 = await saveSecondVersion(
      plan,
      effectiveFrom: DateTime.utc(2026, 7, 1),
    );
    final b = (await app.planDocuments.documentsFor(version2.id))
        .singleWhere((d) => d.fileName == 'B.pdf');
    expect(b.deletedAt, isNotNull);
    final bPath = b.fileKey!.relativePath;
    FileSweep sweep() => FileSweep(
      store: app.store,
      documents: app.documents,
      planDocuments: app.planDocuments,
      clock: () => app.now.add(const Duration(days: 3)),
    );

    // Version 2's edit drops B.pdf and is saved in place.
    final draft = (await app.importService.openEditDraft(plan.property.id))!;
    await app.importService.removeFile(draft.id, b.id);
    await app.importService.saveEdit(draft.id);
    expect(await sweep().run(), isEmpty, reason: 'version 1 still links it');
    expect(app.store.files.keys, contains(bPath));

    // Version 1's link goes too (as if it were deleted with its version).
    await app.planDocuments.unlink(plan.version.id, b.id);
    expect(await sweep().run(), [bPath]);
  });
}
