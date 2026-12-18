// S07-6 AC3, AC4, AC5, AC9, AC10: "Add a measurement" and "Edit
// measurement" of a route (`features/map/measurement_editor.dart`): its
// fields checked as typed, Save (the route's first with its derived id;
// an edit writes only what changed, D41), "Delete measurement", the
// discard question (D42), refused writes, the editor on a small screen
// with large text, and D48's route check after every wait. S07-20: a
// stored date that isn't a real date, replaced or kept.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show workDateText;

import '../../support/feature_helpers.dart';
import '../../support/late_answer_scan.dart';
import '../../support/route_visibility_helpers.dart';
import '../../support/test_dates.dart';

/// Opens the route's "Visible acres", then [button] or [row] on it.
Future<void> _openFromList(
  WidgetTester tester,
  RouteRanch ranch, {
  String? row,
}) async {
  await pushTo(tester, AppRoutes.routeVisibility(ranch.route.id));
  final target = row == null
      ? find.text('Add a measurement')
      : measurementRow(row);
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(measurementEditor, findsOneWidget);
}

/// Types [text] in [field], as the user does, and lets it settle.
Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

/// [text] in the open dialog.
Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// The switch "From the beginning", on or off.
bool _fromStart(WidgetTester tester) =>
    tester.widget<SwitchListTile>(fromStartSwitch).value;

void main() {
  group('S07-6 AC3: "Add a measurement"', () {
    testWidgets('S07-6 AC3: the route\'s first: "From the beginning" on; '
        'Save writes it with its derived id and returns to the list', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await _openFromList(tester, ranch);

      expect(find.text('In effect from'), findsOneWidget);
      expect(find.text('From the beginning'), findsOneWidget);
      expect(_fromStart(tester), isTrue);
      expect(measurementDate, findsNothing);
      expect(find.text('Visible acres'), findsOneWidget);
      expect(find.text('Miles driven'), findsOneWidget);
      expect(find.text('Notes'), findsOneWidget);

      await _type(tester, acresField, '420');
      await _type(tester, milesField, '7.42');
      await _type(tester, notesField, 'Measured with the biologist');
      await _save(tester);

      expect(measurementEditor, findsNothing);
      expect(visibleAcresScreen, findsOneWidget);
      expect(
        find.text('From the beginning · 420.00 visible acres'),
        findsOneWidget,
      );
      final rows = (await tester.runAsync(
        () => ranch.measurements.measurementsFor(ranch.route.id),
      ))!;
      expect(rows, hasLength(1));
      expect(rows.single.id, firstRouteVisibilityId(ranch.route.id));
      expect(rows.single.effectiveFromText, isNull);
      expect(rows.single.visibleAcres, 420);
      expect(rows.single.routeMiles, 7.42);
      expect(rows.single.notes, 'Measured with the biologist');
    });

    testWidgets('S07-6 AC3: a later one: the switch off, with today\'s '
        'date; Save writes it from today', (tester) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(tester);
      await _openFromList(tester, ranch);

      expect(_fromStart(tester), isFalse);
      expect(measurementDate, findsOneWidget);
      expect(
        find.descendant(
          of: measurementDate,
          matching: find.text(localDateText(ranch.map.app.now)),
        ),
        findsOneWidget,
      );
      await _type(tester, acresField, '380');
      await _save(tester);

      expect(visibleAcresScreen, findsOneWidget);
      final rows = (await tester.runAsync(
        () => ranch.measurements.measurementsFor(ranch.route.id),
      ))!;
      expect(rows, hasLength(2));
      final added = rows.firstWhere((row) => row.id != first.id);
      expect(added.id, isNot(firstRouteVisibilityId(ranch.route.id)));
      expect(
        added.effectiveFromText,
        workDateText(localDate(ranch.map.app.now)),
      );
      expect(added.visibleAcres, 380);
      expect(added.routeMiles, isNull);
      expect(added.notes, isNull);
    });

    testWidgets('S07-6 AC3: "In effect from" takes a day picked up to '
        'today', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      await ranch.pump(tester);
      await _openFromList(tester, ranch);

      await tester.tap(measurementDate);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await enterPickerDate(tester, DateTime.utc(2026, 9, 1));
      expect(
        find.descendant(
          of: measurementDate,
          matching: find.text('Sep 1, 2026'),
        ),
        findsOneWidget,
      );
      await _type(tester, acresField, '380');
      await _save(tester);

      final rows = (await tester.runAsync(
        () => ranch.measurements.measurementsFor(ranch.route.id),
      ))!;
      // Both rows share the test clock's created time, so the repository's
      // order between them is by id: compare them as a set.
      expect([
        for (final row in rows) row.effectiveFromText,
      ], unorderedEquals([null, '2026-09-01']));
    });

    testWidgets('S07-6 AC3: each field is checked as typed, with "Fields '
        'and their rules"\' errors, and Save writes nothing while one '
        'shows', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await _openFromList(tester, ranch);

      for (final (text, error) in [
        ('0', 'Enter acres greater than 0'),
        ('1000000', 'Use 999,999 or less'),
        ('1.234', 'Use at most 2 decimal places'),
        ('abc', 'Enter acres greater than 0'),
        ('', 'Enter acres greater than 0'),
      ]) {
        await _type(tester, acresField, text);
        expect(
          find.descendant(of: acresField, matching: find.text(error)),
          findsOneWidget,
          reason: '"$text"',
        );
      }
      await _type(tester, acresField, '999,999');
      expect(
        find.descendant(of: acresField, matching: find.textContaining('Use')),
        findsNothing,
      );

      for (final (text, error) in [
        ('0', 'Enter miles greater than 0'),
        ('1000', 'Use 999 or less'),
        ('1.234', 'Use at most 2 decimal places'),
      ]) {
        await _type(tester, milesField, text);
        expect(
          find.descendant(of: milesField, matching: find.text(error)),
          findsOneWidget,
          reason: '"$text"',
        );
      }

      await _type(tester, notesField, 'x' * 2001);
      expect(
        find.descendant(
          of: notesField,
          matching: find.text('Use 2,000 characters or fewer'),
        ),
        findsOneWidget,
      );

      await _save(tester);
      expect(measurementEditor, findsOneWidget);
      expect(
        await tester.runAsync(
          () => ranch.measurements.measurementsFor(ranch.route.id),
        ),
        isEmpty,
      );
    });
  });

  group('S07-6 AC4: "Edit measurement" and "Delete measurement"', () {
    testWidgets('S07-6 AC4: a row opens "Edit measurement" with its '
        'values', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final later = await ranch.measure(
        380,
        from: DateTime.utc(2026, 9, 1),
        miles: 8.4,
        notes: 'After the burn',
      );
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: later.id);

      expect(find.text('Edit measurement'), findsOneWidget);
      expect(_fromStart(tester), isFalse);
      expect(
        find.descendant(
          of: measurementDate,
          matching: find.text('Sep 1, 2026'),
        ),
        findsOneWidget,
      );
      expect(fieldText(tester, acresField), '380');
      expect(fieldText(tester, milesField), '8.4');
      expect(fieldText(tester, notesField), 'After the burn');
      expect(deleteButton, findsOneWidget);
    });

    testWidgets('S07-6 AC4: Save writes only what changed (D41): another '
        'phone\'s acres, written meanwhile, survive a change of notes', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420, miles: 7.42);
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: first.id);

      await tester.runAsync(
        () => ranch.db.customStatement(
          'UPDATE route_visibility SET visible_acres = 395, '
          "effective_from = '2026-01-01' WHERE id = ?",
          [first.id],
        ),
      );
      await tester.pumpAndSettle();
      await _type(tester, notesField, 'Checked again');
      await _save(tester);

      expect(visibleAcresScreen, findsOneWidget);
      final row = (await tester.runAsync(
        () => ranch.measurements.getMeasurement(first.id),
      ))!;
      expect(row.notes, 'Checked again');
      expect(row.visibleAcres, 395);
      expect(row.effectiveFromText, '2026-01-01');
      expect(row.routeMiles, 7.42);
    });

    testWidgets('S07-6 AC4: "Delete measurement" asks "Delete this '
        'measurement?" with what counts will use, then soft-deletes it', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final later = await ranch.measure(380, from: DateTime.utc(2026, 9, 1));
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: later.id);

      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(_inDialog('Delete this measurement?'), findsOneWidget);
      expect(
        _inDialog(
          'Counts from Sep 1, 2026 will use the measurement before it, if '
          'there is one.',
        ),
        findsOneWidget,
      );
      expect(_inDialog('Cancel'), findsOneWidget);
      await tester.tap(_inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(measurementEditor, findsNothing);
      expect(visibleAcresScreen, findsOneWidget);
      expect(measurementRow(later.id), findsNothing);
      final row = (await tester.runAsync(
        () => ranch.measurements.getMeasurement(later.id),
      ))!;
      expect(row.isDeleted, isTrue);
    });

    testWidgets('S07-6 AC4: the one from the beginning: "Counts before the '
        'next measurement will have no visible acres."; "Cancel" keeps it', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: first.id);

      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(
        _inDialog(
          'Counts before the next measurement will have no visible acres.',
        ),
        findsOneWidget,
      );
      await tester.tap(_inDialog('Cancel'));
      await tester.pumpAndSettle();

      expect(measurementEditor, findsOneWidget);
      final row = (await tester.runAsync(
        () => ranch.measurements.getMeasurement(first.id),
      ))!;
      expect(row.isDeleted, isFalse);
    });

    testWidgets('S07-6 AC4: a measurement from readings keeps them; its '
        'date, miles and notes can be edited', (tester) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.db.customStatement(
        "UPDATE route_visibility SET readings = '[[30,40],[50,60]]', "
        'route_miles = 7.7',
      );
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: first.id);

      expect(find.text('From 2 visibility readings'), findsOneWidget);
      expect(acresField, findsNothing);
      await _type(tester, milesField, '7.8');
      await _save(tester);

      final row = (await tester.runAsync(
        () => ranch.measurements.getMeasurement(first.id),
      ))!;
      expect(row.routeMiles, 7.8);
      expect(row.readingsText, '[[30,40],[50,60]]');
      expect(row.visibleAcres, 420);
    });
  });

  group('S07-20: a stored date that isn\'t a real date', () {
    const odd = '2026-02-30';

    /// The route's one measurement, 400 acres, its date set to [odd] as
    /// another version's data might hold it; its editor opened from the
    /// list, its switch off and the stored text shown.
    Future<(RouteRanch, String)> openOdd(WidgetTester tester) async {
      final ranch = await RouteRanch.make();
      final row = await ranch.measure(
        400,
        from: DateTime.utc(2026, 2, 1),
        miles: 7.4,
        notes: 'Measured',
      );
      await ranch.db.customStatement(
        "UPDATE route_visibility SET effective_from = '$odd' WHERE id = ?",
        [row.id],
      );
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: row.id);
      expect(_fromStart(tester), isFalse);
      expect(
        find.descendant(of: measurementDate, matching: find.text(odd)),
        findsOneWidget,
      );
      return (ranch, row.id);
    }

    Future<String?> storedDate(
      WidgetTester tester,
      RouteRanch ranch,
      String id,
    ) async =>
        (await tester.runAsync(() => ranch.measurements.getMeasurement(id)))!
            .effectiveFromText;

    Finder rowText(String id, String text) =>
        find.descendant(of: measurementRow(id), matching: find.text(text));

    testWidgets('S07-20 AC1: "From the beginning" turned on and Save writes '
        'effective_from NULL; its row reads "From the beginning · 400.00 '
        'visible acres"', (tester) async {
      final (ranch, id) = await openOdd(tester);
      await tester.tap(fromStartSwitch);
      await tester.pumpAndSettle();
      expect(_fromStart(tester), isTrue);
      await _save(tester);

      expect(measurementEditor, findsNothing);
      expect(visibleAcresScreen, findsOneWidget);
      expect(await storedDate(tester, ranch, id), isNull);
      expect(
        rowText(id, 'From the beginning · 400.00 visible acres'),
        findsOneWidget,
      );
      expect(find.textContaining(odd), findsNothing);
    });

    testWidgets('S07-20 AC2: a date picked (Sep 1, 2026) and Save writes '
        "'2026-09-01'; its row reads \"From Sep 1, 2026 · 400.00 visible "
        'acres"', (tester) async {
      final (ranch, id) = await openOdd(tester);
      await tester.tap(measurementDate);
      await tester.pumpAndSettle();
      await enterPickerDate(tester, DateTime.utc(2026, 9, 1));
      expect(
        find.descendant(
          of: measurementDate,
          matching: find.text('Sep 1, 2026'),
        ),
        findsOneWidget,
      );
      await _save(tester);

      expect(visibleAcresScreen, findsOneWidget);
      expect(await storedDate(tester, ranch, id), '2026-09-01');
      expect(
        rowText(id, 'From Sep 1, 2026 · 400.00 visible acres'),
        findsOneWidget,
      );
    });

    for (final (what, field, text) in [
      ('acres', acresField, '410'),
      ('miles', milesField, '8'),
      ('notes', notesField, 'Checked again'),
    ]) {
      testWidgets('S07-20 AC3: only its $what changed and Save keeps '
          "'2026-02-30', with no date error", (tester) async {
        final (ranch, id) = await openOdd(tester);
        await _type(tester, field, text);
        expect(find.text("Date can't be in the future"), findsNothing);
        await _save(tester);

        expect(measurementEditor, findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        final row = (await tester.runAsync(
          () => ranch.measurements.getMeasurement(id),
        ))!;
        expect(row.effectiveFromText, odd);
        expect(
          (row.visibleAcres, row.routeMiles, row.notes),
          switch (what) {
            'acres' => (410, 7.4, 'Measured'),
            'miles' => (400, 8, 'Measured'),
            _ => (400, 7.4, 'Checked again'),
          },
        );
        expect(
          rowText(
            id,
            'From $odd · ${what == 'acres' ? '410' : '400'}.00 visible acres',
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('S07-20 AC3: "From the beginning" turned on and off again '
        "keeps '2026-02-30' too", (tester) async {
      final (ranch, id) = await openOdd(tester);
      await tester.tap(fromStartSwitch);
      await tester.pumpAndSettle();
      await tester.tap(fromStartSwitch);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: measurementDate, matching: find.text(odd)),
        findsOneWidget,
      );
      await _type(tester, acresField, '410');
      await _save(tester);

      expect(measurementEditor, findsNothing);
      expect(await storedDate(tester, ranch, id), odd);
    });
  });

  group('S07-6 AC5: leaving, and writes that fail', () {
    testWidgets('S07-6 AC5: with a change, Back asks "Discard changes?"; '
        '"Keep editing" stays, "Discard" leaves and writes nothing', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await _openFromList(tester, ranch);

      await _type(tester, acresField, '420');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_inDialog('Discard changes?'), findsOneWidget);
      await tester.tap(_inDialog('Keep editing'));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsOneWidget);
      expect(fieldText(tester, acresField), '420');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(_inDialog('Discard'));
      await tester.pumpAndSettle();
      expect(measurementEditor, findsNothing);
      expect(visibleAcresScreen, findsOneWidget);
      expect(
        await tester.runAsync(
          () => ranch.measurements.measurementsFor(ranch.route.id),
        ),
        isEmpty,
      );
    });

    testWidgets('S07-6 AC5: unchanged, Back leaves without asking', (
      tester,
    ) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: first.id);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(visibleAcresScreen, findsOneWidget);
    });

    testWidgets('S07-6 AC5: a refused Save says "The measurement couldn\'t '
        'be saved." and keeps the editor with its values', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester, overrides: [ranch.refusingWrites]);
      await _openFromList(tester, ranch);

      await _type(tester, acresField, '420');
      await _save(tester);

      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text("The measurement couldn't be saved."),
        ),
        findsOneWidget,
      );
      expect(measurementEditor, findsOneWidget);
      expect(fieldText(tester, acresField), '420');
    });

    testWidgets('S07-6 AC5: a refused delete says "The measurement couldn\'t '
        'be deleted." and keeps the editor', (tester) async {
      final ranch = await RouteRanch.make();
      final first = await ranch.measure(420);
      await ranch.pump(tester, overrides: [ranch.refusingWrites]);
      await _openFromList(tester, ranch, row: first.id);

      await tester.ensureVisible(deleteButton);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      await tester.tap(_inDialog('Delete'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.text("The measurement couldn't be deleted."),
        ),
        findsOneWidget,
      );
      expect(measurementEditor, findsOneWidget);
      // It can be tried again.
      expect(
        tester.widget<ButtonStyleButton>(deleteButton).onPressed,
        isNotNull,
      );
    });

    testWidgets('S07-6 AC5: the route deleted while the editor is open: '
        '"This feature was deleted."', (tester) async {
      final ranch = await RouteRanch.make();
      await ranch.pump(tester);
      await _openFromList(tester, ranch);

      await tester.runAsync(
        () => ranch.map.features.softDelete(ranch.route.id),
      );
      await tester.pumpAndSettle();
      expect(find.text('This feature was deleted.'), findsWidgets);
    });
  });

  group('S07-6 AC9: the editor on a 320 dp screen at 200% text', () {
    testWidgets('S07-6 AC9: nothing overflows, and its buttons and switch '
        'are at least 48 dp high', (tester) async {
      tester.view.physicalSize = const Size(640, 1136);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final ranch = await RouteRanch.make();
      await ranch.measure(420);
      final later = await ranch.measure(
        380,
        from: DateTime.utc(2026, 9, 1),
        miles: 8.4,
      );
      await ranch.pump(tester);
      await _openFromList(tester, ranch, row: later.id);
      expect(tester.takeException(), isNull);

      await _type(tester, acresField, '1.234');
      await tester.ensureVisible(deleteButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final finder in [deleteButton, saveButton, fromStartSwitch]) {
        final rect = tester.getRect(finder);
        expect(rect.height, greaterThanOrEqualTo(48), reason: '$finder');
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
      }

      // The delete box too.
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final label in ['Cancel', 'Delete']) {
        final button = find.ancestor(
          of: _inDialog(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      }
    });
  });

  group('S07-6 AC10: D48\'s route check after every wait', () {
    const files = ['measurement_editor.dart', 'visible_acres_screen.dart'];

    String read(String file) =>
        File('lib/features/map/$file').readAsStringSync();

    test('S07-6 AC10: the screen\'s and the editor\'s waits are each '
        'followed by the check, none exempt', () {
      var waits = 0;
      for (final file in files) {
        final scan = scanLateAnswerSource(file, read(file));
        expect(scan.problems, isEmpty, reason: file);
        expect(scan.exemptions, isEmpty, reason: file);
        waits += scan.waits;
      }
      // The date picker, the delete box and the delete's write.
      expect(waits, greaterThanOrEqualTo(3));
    });

    test('S07-6 AC10: the scan fails the editor when a check is taken '
        'away', () {
      for (final (member, index, waitsFor) in [
        ('_MeasurementFormState._pickDate', 0, 'showDatePicker'),
        ('_MeasurementFormState._delete', 0, 'showDialog'),
        ('_MeasurementFormState._delete', 1, 'writeSucceeded'),
      ]) {
        final source = withoutCheckAfter(
          read(files.first),
          member: member,
          index: index,
          waitsFor: waitsFor,
        );
        expect(
          scanLateAnswerSource(files.first, source).problems,
          isNotEmpty,
          reason: '$member #$index',
        );
      }
    });
  });
}
