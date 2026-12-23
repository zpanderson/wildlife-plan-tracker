// QA (Sprint 2, round 8b): S02-14, editing and deleting log entries, with
// who and when. Probes beyond the developer's tests: Undo's exact restore
// and append-only history, "Last changed" around plan-version moves and
// Undo, dates edited across a version's effective date, the blocking
// validations the developer's AC6 tests leave out, planned against
// unplanned work, an entry deleted while its screen is open, and large
// text in both themes.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';

import '../../support/home_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';
import '../accessibility_qa_test.dart' show expectGuidelines;
import 'entry_screen_test.dart'
    show
        addEntry,
        changesOf,
        dateField,
        dateText,
        entryRow,
        fieldTexts,
        inPicker,
        localAt,
        openFromEntries,
        pickDay,
        pumpApp,
        pushEntry,
        ranch,
        saveForm,
        stored,
        tapDelete,
        tapEdit,
        testUser;

/// Brush (60 acres) and spotlight counts in v1 from 2026-01-01; v2 from
/// 2026-07-01 drops brush when [dropBrush]. The entry for brush is dated
/// [entryDate] and stored before v2 is saved.
Future<(TestApp, Property, PlannedPractice, LogEntry)> _twoVersions({
  required bool dropBrush,
  required DateTime entryDate,
}) async {
  final (app, property, [brush, _]) = await ranch();
  final entry = await addEntry(
    app,
    property,
    practice: brush,
    date: entryDate,
    amount: 10,
  );
  final draft = await app.plans.startEdit(property.id);
  if (dropBrush) {
    final copies = await app.plans.getPractices(draft.id);
    await app.plans.deletePractice(
      copies.firstWhere((p) => p.practiceKey == brush.practiceKey).id,
    );
  }
  await app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2026, 7),
    changeNote: dropBrush ? 'Dropped brush' : 'New targets',
  );
  return (app, property, brush, entry);
}

Finder _advice() => find.byKey(const ValueKey('plan-year-advice'));

Finder _snack(String text) =>
    find.descendant(of: find.byType(SnackBar), matching: find.text(text));

void main() {
  group('QA S02-14 Undo (D3, D5): exact restore, append-only history', () {
    testWidgets(
      'QA S02-14 AC10 Undo: restore brings back exactly the deleted row, '
      'stamped like an edit; earlier changes rows are untouched; a second '
      'Undo and an Undo after a later delete write nothing',
      (tester) async {
        final (app, property, [brush, _]) = await ranch(
          now: DateTime.utc(2026, 3, 14, 15),
        );
        final added = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 10),
          end: DateTime.utc(2026, 3, 12),
          amount: 12.5,
          hours: 3.5,
          costCents: 125050,
          performedBy: 'Jane Doe',
          notes: 'North pasture',
        );
        app.now = app.now.add(const Duration(hours: 1));
        await app.entries.update(
          added.id,
          EntryFields(
            propertyId: property.id,
            practiceKey: brush.practiceKey,
            activity: brush.activity,
            startDate: DateTime.utc(2026, 3, 10),
            endDate: DateTime.utc(2026, 3, 12),
            amount: 15,
            unit: PracticeUnit.acres,
            hours: 3.5,
            costCents: 125050,
            performedBy: 'Jane Doe',
            notes: 'North pasture',
          ),
        );
        final beforeDelete = await stored(app, added.id);
        final historyBefore = await changesOf(app, added.id);
        expect(historyBefore, hasLength(1));

        app.now = app.now.add(const Duration(hours: 1));
        final deletion = (await app.entries.softDelete(added.id))!;
        final afterDelete = await stored(app, added.id);
        final historyAfterDelete = await changesOf(app, added.id);
        expect(afterDelete.deletedAt, deletion.deletedAt);
        expect(historyAfterDelete, hasLength(2));

        app.now = app.now.add(const Duration(seconds: 3));
        expect(await app.entries.restore(deletion), isTrue);
        final restored = await stored(app, added.id);
        // Exactly what the delete took, with the restore's stamps.
        expect(
          restored,
          beforeDelete.copyWith(updatedAt: app.now, updatedBy: testUser),
        );
        expect(restored.createdAt, added.createdAt);
        expect(restored.createdBy, added.createdBy);
        expect(restored.updatedAt.isAfter(deletion.deletedAt), isTrue);
        final historyAfterRestore = await changesOf(app, added.id);
        // Append-only: every earlier row is still there, unchanged.
        expect(historyAfterRestore, hasLength(3));
        expect(historyAfterRestore.take(2).toList(), historyAfterDelete);
        final undo = historyAfterRestore.last;
        expect(undo.field, 'deleted_at');
        expect(undo.newValue, isNull);
        expect(undo.createdAt, app.now);

        // A second Undo of the same delete writes nothing.
        app.now = app.now.add(const Duration(seconds: 3));
        expect(await app.entries.restore(deletion), isFalse);
        expect(await stored(app, added.id), restored);
        expect(await changesOf(app, added.id), historyAfterRestore);

        // Deleted again: the first delete's Undo writes nothing.
        app.now = app.now.add(const Duration(minutes: 1));
        final second = (await app.entries.softDelete(added.id))!;
        final deletedAgain = await stored(app, added.id);
        final historyDeletedAgain = await changesOf(app, added.id);
        app.now = app.now.add(const Duration(seconds: 3));
        expect(await app.entries.restore(deletion), isFalse);
        expect(await stored(app, added.id), deletedAgain);
        expect(await changesOf(app, added.id), historyDeletedAgain);
        expect(await app.entries.getEntry(added.id), isNull);

        // Its own Undo still works.
        expect(await app.entries.restore(second), isTrue);
        expect(await app.entries.getEntry(added.id), isNotNull);
      },
    );

    testWidgets(
      'QA S02-14 D02-60 Undo (D7): an entry restored after a new plan '
      'version moved the dates is pointed at the version in effect on its '
      'date',
      (tester) async {
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 8, 15),
          amount: 10,
        );
        // Work still logged under v1, so the edit makes a new version.
        await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 1),
          amount: 5,
        );
        final v1 = entry.planVersionId;
        final deletion = (await app.entries.softDelete(entry.id))!;
        // While it is deleted, version 2 takes effect from Jul 1.
        final draft = await app.plans.startEdit(property.id);
        final saved = await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2026, 7),
          changeNote: 'New targets',
        );
        expect(saved.version.id, isNot(v1));

        expect(await app.entries.restore(deletion), isTrue);

        // PLN-9 and D7: the derived version follows the entry's date.
        expect((await stored(app, entry.id)).planVersionId, saved.version.id);
      },
    );

    testWidgets(
      'QA S02-14 AC10: the Undo on "Entry deleted" in Entries brings the row '
      'back; deleting again shows a new "Undo" that restores it again',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12,
        );
        await pumpApp(tester, app);

        for (var round = 0; round < 2; round++) {
          await openFromEntries(tester, entry);
          app.now = app.now.add(const Duration(minutes: 1));
          await tapDelete(tester);
          await tester.tap(find.widgetWithText(TextButton, 'Delete'));
          await tester.pumpAndSettle();
          expect(entryRow(entry), findsNothing, reason: 'round $round');
          expect(_snack('Entry deleted'), findsOneWidget);

          app.now = app.now.add(const Duration(seconds: 2));
          await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
          await tester.pumpAndSettle();
          expect(entryRow(entry), findsOneWidget, reason: 'round $round');
        }
        expect(
          [
            for (final c in await changesOf(app, entry.id))
              if (c.field == 'deleted_at') c.newValue == null,
          ],
          [false, true, false, true],
        );
      },
    );
  });

  group('QA S02-14 AC2: "Last changed" and plan-version moves', () {
    testWidgets(
      'QA S02-14 AC2 AC5: an entry moved by a new plan version shows no '
      '"Last changed", even after a Save with no change; after a delete and '
      'Undo it does',
      (tester) async {
        final (app, property, [brush, _]) = await ranch(
          now: localAt(2026, 8, 20, 10),
        );
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 8, 15),
          amount: 10,
        );
        app.now = localAt(2026, 8, 21, 10);
        final draft = await app.plans.startEdit(property.id);
        await app.plans.saveEdit(
          draft.id,
          effectiveFrom: DateTime.utc(2026, 7),
          changeNote: 'New targets',
        );
        await pumpApp(tester, app);
        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        await openFromEntries(tester, entry);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
        expect(find.textContaining('Last changed'), findsNothing);

        app.now = localAt(2026, 8, 22, 10);
        await tapEdit(tester);
        await saveForm(tester);
        expect(find.byType(SnackBar), findsNothing);
        expect(find.textContaining('Last changed'), findsNothing);
        expect((await stored(app, entry.id)).updatedAt, entry.updatedAt);

        await tapDelete(tester);
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        app.now = localAt(2026, 8, 22, 10, 1);
        await tester.tap(find.widgetWithText(SnackBarAction, 'Undo'));
        await tester.pumpAndSettle();
        await tester.tap(entryRow(entry));
        await tester.pumpAndSettle();
        expect(
          find.text('Last changed by You on Aug 22, 2026 at 10:01 AM'),
          findsOneWidget,
        );
      },
    );
  });

  group('QA S02-14 AC7: dates edited across a version\'s effective date', () {
    testWidgets(
      'QA S02-14 AC7 AC8: moving an entry back from a version without the '
      'practice to one with it shows no advice and saves under Version 1',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _, entry) = await _twoVersions(
          dropBrush: true,
          entryDate: DateTime.utc(2026, 8, 15),
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 2']);
        await tapEdit(tester);
        expect(_advice(), findsNothing);

        await pickDay(tester, 'Date', 15, months: -2);
        expect(dateText(tester, 'Date'), 'Jun 15, 2026');
        expect(_advice(), findsNothing);
        await saveForm(tester);

        expect(appBarText('Entry'), findsOneWidget);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 1']);
        expect(
          (await stored(app, entry.id)).startDate,
          DateTime.utc(2026, 6, 15),
        );
      },
    );

    testWidgets('QA S02-14 AC7: another day under the same version without the '
        'practice shows the advice; moving back to the saved day hides it; '
        'Save is never blocked', (tester) async {
      useTallScreen(tester);
      final (app, _, _, entry) = await _twoVersions(
        dropBrush: true,
        entryDate: DateTime.utc(2026, 8, 15),
      );
      await pumpApp(tester, app);
      await pushEntry(tester, entry.id);
      await tapEdit(tester);

      await pickDay(tester, 'Date', 20);
      expect(dateText(tester, 'Date'), 'Aug 20, 2026');
      expect(_advice(), findsOneWidget);
      expect(
        find.descendant(of: _advice(), matching: find.text('Recommendation')),
        findsOneWidget,
      );
      await pickDay(tester, 'Date', 15);
      expect(_advice(), findsNothing);
      await pickDay(tester, 'Date', 20);
      expect(_advice(), findsOneWidget);
      await saveForm(tester);
      expect(appBarText('Entry'), findsOneWidget);
      expect(
        (await stored(app, entry.id)).startDate,
        DateTime.utc(2026, 8, 20),
      );
    });

    testWidgets(
      'QA S02-14 AC7 (observation): an entry under v1 for a practice v2 '
      'dropped mid-year reads "Retired" for the year (S02-16 AC8), while the '
      'edit form gives no advice (the version in effect on its date has it)',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _, entry) = await _twoVersions(
          dropBrush: true,
          entryDate: DateTime.utc(2026, 6, 15),
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        expect(fieldTexts(tester, 'version'), ['Plan version', 'Version 1']);
        // The year's targets come from v2 (versionForYear), which has no
        // brush. Updated at the merge with S02-16: v2 dropped brush mid-year,
        // so the entry is "Retired" (S02-16 AC8), checked before S02-19
        // AC18's "Outside plan years".
        expect(find.text('Retired'), findsOneWidget);
        expect(find.text('Outside plan years'), findsNothing);
        await tapEdit(tester);
        await pickDay(tester, 'Date', 20, months: 0);
        expect(dateText(tester, 'Date'), 'Jun 20, 2026');
        expect(_advice(), findsNothing);
      },
    );
  });

  group('QA S02-14 AC6: S02-7 rows the developer\'s tests leave out', () {
    testWidgets(
      'QA S02-14 AC6: "What was done" over 200 characters, Hours with 3 '
      'decimals and Cost over 10,000,000 block Save as the user types',
      (tester) async {
        useTallScreen(tester);
        final (app, property, _) = await ranch();
        final entry = await addEntry(
          app,
          property,
          activity: Activity.census,
          date: DateTime.utc(2026, 3, 10),
          description: 'Counted turkeys',
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);

        final blocks = <(String, String, String, String)>[
          (
            'What was done',
            'x' * 201,
            'Use 200 characters or fewer',
            'Counted turkeys',
          ),
          ('Hours worked', '1.234', 'Use at most 2 decimal places', ''),
          ('Hours worked', '-1', 'Enter hours greater than 0', ''),
          ('Cost', '10,000,000.01', 'Use 10,000,000 or less', ''),
          ('Cost', 'abc', 'Enter a cost of 0 or more', ''),
        ];
        for (final (label, text, message, restore) in blocks) {
          await tester.enterText(field(label), text);
          await tester.pump();
          expect(find.text(message), findsOneWidget, reason: '$label $text');
          await saveForm(tester);
          expect(appBarText('Edit entry'), findsOneWidget, reason: label);
          expect(await stored(app, entry.id), entry, reason: label);
          await tester.enterText(field(label), restore);
          await tester.pump();
        }

        // Exactly 200 characters and a cost of 0 are fine.
        await tester.enterText(field('What was done'), 'y' * 200);
        await tester.enterText(field('Cost'), '0');
        await saveForm(tester);
        expect(appBarText('Entry'), findsOneWidget);
        expect(fieldTexts(tester, 'cost'), ['Cost', r'$0.00']);
        expect((await stored(app, entry.id)).description, 'y' * 200);
      },
    );

    testWidgets(
      'QA S02-14 AC6: a range edited to cross Dec 31 is blocked with S02-7\'s '
      'message; the dates can\'t be typed and the picker ends today',
      (tester) async {
        useTallScreen(tester);
        // QA round 9 (2026-12-18): the clock at 6 PM local time, so today is
        // Jan 20 in every zone (6 PM UTC is Jan 21 in Australia/Sydney).
        final (app, property, [brush, _]) = await ranch(
          startYear: 2025,
          now: localMoment(2026, 1, 20, 18),
        );
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2025, 12, 29),
          end: DateTime.utc(2025, 12, 30),
          amount: 5,
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        await tapEdit(tester);

        await pickDay(tester, 'End date', 2, months: 1);
        expect(dateText(tester, 'End date'), 'Jan 2, 2026');
        expect(
          find.text(
            'A date range must stay within one year. Log each year\'s part '
            'separately.',
          ),
          findsOneWidget,
        );
        await saveForm(tester);
        expect(appBarText('Edit entry'), findsOneWidget);
        expect(await stored(app, entry.id), entry);

        // "Date can't be in the future" can't be reached: the field is
        // read-only and the picker's last day is today.
        final textField = tester.widget<TextField>(
          find.descendant(
            of: dateField('Start date'),
            matching: find.byType(TextField),
          ),
        );
        expect(textField.readOnly, isTrue);
        await tester.ensureVisible(dateField('Start date'));
        await tester.tap(dateField('Start date'));
        await tester.pumpAndSettle();
        final picker = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(picker.lastDate, DateTime(2026, 1, 20));
        await tester.tap(inPicker(find.text('Cancel')));
        await tester.pumpAndSettle();
      },
    );
  });

  group('QA S02-14 AC3: planned against unplanned work', () {
    testWidgets(
      'QA S02-14 AC3: a planned entry with no amount gets the practice\'s '
      'unit when one is added; its practice, activity and unit stay fixed',
      (tester) async {
        useTallScreen(tester);
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          notes: 'Scouted only',
        );
        await pumpApp(tester, app);
        await pushEntry(tester, entry.id);
        expect(find.byKey(const ValueKey('entry-field-amount')), findsNothing);
        await tapEdit(tester);
        expect(find.byType(DropdownButtonFormField<Activity>), findsNothing);
        expect(
          find.byType(DropdownButtonFormField<PracticeUnit>),
          findsNothing,
        );
        expect(field('What was done'), findsNothing);

        await typeANumber(tester);
        await tester.enterText(field('Acres'), '5');
        await saveForm(tester);

        final row = await stored(app, entry.id);
        expect(row.amount, 5);
        expect(row.unit, PracticeUnit.acres);
        expect(row.practiceKey, brush.practiceKey);
        expect(row.activity, brush.activity);
        expect(row.description, entry.description);
        expect(fieldTexts(tester, 'amount'), ['Amount', '5 acres']);
      },
    );
  });

  group('QA S02-14: an entry deleted while its screen is open', () {
    testWidgets(
      'QA S02-14 AC12: the Entry screen turns into "This entry was deleted." '
      'when the entry is deleted elsewhere, and Back returns to Entries',
      (tester) async {
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12,
        );
        await pumpApp(tester, app);
        await openFromEntries(tester, entry);
        expect(find.text('Brush management'), findsOneWidget);

        await app.entries.softDelete(entry.id);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('This entry was deleted.'), findsOneWidget);
        expect(find.byTooltip('Edit entry'), findsNothing);
        expect(find.byTooltip('Delete entry'), findsNothing);
        await tester.tap(find.widgetWithText(FilledButton, 'Back'));
        await tester.pumpAndSettle();
        expect(appBarText('Entries'), findsOneWidget);
        // No "Entry deleted" or Undo: this screen didn't delete it.
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    testWidgets(
      'QA S02-14 AC12: the edit form turns into "This entry was deleted." '
      'with no Save when the entry is deleted elsewhere',
      (tester) async {
        final (app, property, [brush, _]) = await ranch();
        final entry = await addEntry(
          app,
          property,
          practice: brush,
          date: DateTime.utc(2026, 3, 14),
          amount: 12,
        );
        await pumpApp(tester, app);
        await openFromEntries(tester, entry);
        await tapEdit(tester);
        await tester.enterText(field('Acres'), '20');

        await app.entries.softDelete(entry.id);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(appBarText('Edit entry'), findsOneWidget);
        expect(find.text('This entry was deleted.'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Save'), findsNothing);
        expect((await stored(app, entry.id)).amount, 12);
      },
    );

    testWidgets('QA S02-14 AC10: confirming Delete after the entry was deleted '
        'elsewhere closes the screen with no error and no Undo', (
      tester,
    ) async {
      final (app, property, [brush, _]) = await ranch();
      final entry = await addEntry(
        app,
        property,
        practice: brush,
        date: DateTime.utc(2026, 3, 14),
        amount: 12,
      );
      await pumpApp(tester, app);
      await openFromEntries(tester, entry);
      await tapDelete(tester);
      final history = await changesOf(app, entry.id);

      // Deleted elsewhere while the dialog is open.
      unawaited(app.entries.softDelete(entry.id));
      await tester.pumpAndSettle();
      final deleted = await stored(app, entry.id);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.widgetWithText(SnackBarAction, 'Undo'), findsNothing);
      // Only the other delete was written.
      expect(await stored(app, entry.id), deleted);
      expect(await changesOf(app, entry.id), hasLength(history.length + 1));
      expect(find.byType(EntryScreen), findsNothing);
      expect(appBarText('Entries'), findsOneWidget);
    });
  });

  group('QA S02-14: large text and long values at 320 dp', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S02-14 AC13: the Entry screen and edit form at 2x text on a '
        '320 dp screen, with 200-character names and 2,000-character notes, '
        'lay out without overflow and meet the guidelines (${brightness.name})',
        (tester) async {
          tester.view.physicalSize = const Size(640, 2400);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          final longName = 'Brush management ${'w' * 30} ${'x' * 160}';
          final (app, property, [brush]) = await ranch(
            practices: [
              practiceFields(
                longName.substring(0, 200),
                Activity.habitatControl,
                target: 60,
              ),
            ],
          );
          final entry = await addEntry(
            app,
            property,
            practice: brush,
            date: DateTime.utc(2026, 3, 14),
            end: DateTime.utc(2026, 3, 16),
            amount: 9999999.99,
            hours: 9999.99,
            costCents: 999999999,
            performedBy: 'P' * 100,
            notes: List.filled(500, 'note').join(' ').substring(0, 2000),
          );
          await pumpApp(tester, app);
          await pushEntry(tester, entry.id);
          expect(tester.takeException(), isNull);
          expect(find.byType(EntryScreen), findsOneWidget);
          await expectGuidelines(tester, 'Entry, 2x text');
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('entry-field-cost')),
            200,
          );
          expect(fieldTexts(tester, 'cost'), ['Cost', r'$9,999,999.99']);
          await tester.scrollUntilVisible(
            find.byKey(const ValueKey('entry-logged')),
            400,
          );
          expect(tester.takeException(), isNull);
          await expectGuidelines(tester, 'Entry, 2x text, scrolled');
          await tester.scrollUntilVisible(
            find.byTooltip('Edit entry'),
            -400,
            scrollable: find.byType(Scrollable).first,
          );

          await tapEdit(tester);
          expect(tester.takeException(), isNull);
          expect(appBarText('Edit entry'), findsOneWidget);
          await expectGuidelines(tester, 'Edit entry, 2x text');
        },
      );
    }
  });
}
