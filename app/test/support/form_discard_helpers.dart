// S04-22: helpers for "Discard changes?" (D31) on the property form, the
// feature form, the chore editor and the practice editor.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';

import 'discard_helpers.dart';

/// System back (Android's back), settled.
Future<void> systemBackSettled(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// The app bar's back, settled.
Future<void> appBarBackSettled(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

/// Both ways back, named, for tests that run once for each (AC5).
const backs = [
  ("the app bar's back", appBarBackSettled),
  ('system back', systemBackSettled),
];

/// The guards registered in the running app.
FormGuards formGuardsOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

/// Every row of every table, by table, to show that "Discard" wrote
/// nothing.
Future<Map<String, List<Map<String, Object?>>>> databaseRows(
  AppDatabase db,
) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row
          in await db
              .customSelect(
                'SELECT * FROM "${table.actualTableName}" ORDER BY rowid',
              )
              .get())
        row.data,
    ],
};

/// Makes every insert and update of [table] fail, as a full disk or a
/// broken database would (AC7).
Future<void> refuseWrites(AppDatabase db, String table) async {
  for (final event in ['INSERT', 'UPDATE']) {
    await db.customStatement(
      'CREATE TRIGGER s04_22_refuse_${event.toLowerCase()}_$table '
      'BEFORE $event ON $table '
      "BEGIN SELECT RAISE(ABORT, 'refused'); END",
    );
  }
}

/// Taps "Keep editing" in "Discard changes?".
Future<void> keepEditing(WidgetTester tester) async {
  expect(discardChangesDialog, findsOneWidget);
  await tester.tap(dialogButton('Keep editing'));
  await tester.pumpAndSettle();
}

/// Taps [finder] (a form's Save whose failed write the form doesn't catch)
/// and settles; returns the errors that reached the zone, as QA round 9b's
/// observation 164 test does.
Future<List<Object>> tapCatchingErrors(
  WidgetTester tester,
  Finder finder,
) async {
  final errors = <Object>[];
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await runZonedGuarded(
    () => tester.tap(finder),
    (error, _) => errors.add(error),
  );
  await tester.pumpAndSettle();
  return errors;
}
