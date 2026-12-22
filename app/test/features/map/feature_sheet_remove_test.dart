// S05-5: "Remove" with "No longer there" or "Delete", and "It's back", on
// today's map and with the current year chosen in "Filters" (AC1 to AC3,
// AC5 to AC8, AC10; design 6.1, 6.10 and 6.11). S05-14: the same on a past
// year ("Change the 2023 map?" with "It wasn't there yet", "No longer
// there" and "Delete") and on a date (AC1 to AC8). With the fake surface;
// the features were added on May 1, 2026 and today is Dec 5, 2026.
//
// S05-6 (2026-12-07): `RemoveRanch`, its feeders' places and `point` moved
// to `test/support/remove_ranch.dart`, unchanged, so "Where it's been"'s
// tests use the same ranch without importing this file (T2).
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/feature_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/widgets/add_photos_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/remove_ranch.dart';
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart' show appBarText;
import '../../support/test_dates.dart';

Finder get sheet => find.byType(FeatureSheet);
Finder inSheet(Finder finder) => find.descendant(of: sheet, matching: finder);
Finder get box => find.byType(AlertDialog);
Finder inBox(String text) =>
    find.descendant(of: box, matching: find.text(text));

Finder get noLongerThere =>
    find.byKey(const ValueKey('remove-no-longer-there'));
Finder get removeDelete => find.byKey(const ValueKey('remove-delete'));
Finder get removeChangeDate => find.byKey(const ValueKey('remove-change-date'));
Finder get itsBack => find.byKey(const ValueKey('feature-sheet-its-back'));
Finder get backChangeDate => find.byKey(const ValueKey('back-change-date'));
Finder get putItBack => find.byKey(const ValueKey('back-put'));
Finder get placeLine => find.byKey(const ValueKey('feature-sheet-place-line'));

/// A past year's "It wasn't there yet" and its "Change date" (S05-14).
Finder get notThereYet => find.byKey(const ValueKey('remove-not-there-yet'));
Finder get notThereYetChangeDate =>
    find.byKey(const ValueKey('remove-not-there-yet-change-date'));

/// The year's card (S05-3), which a past year shows.
Finder get yearCard => find.byKey(const ValueKey('map-year-card'));

/// The lines of "Remove"'s box that say why an answer isn't offered, in
/// order.
List<String> whyNotLines(WidgetTester tester) {
  final lines = <String>[];
  while (find
      .byKey(ValueKey('remove-why-not-${lines.length}'))
      .evaluate()
      .isNotEmpty) {
    lines.add(textOf(tester, 'remove-why-not-${lines.length}'));
  }
  return lines;
}

/// The sheet's button [label].
Finder sheetButton(String label) => inSheet(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

/// The box's button [label].
Finder boxButton(String label) => find.ancestor(
  of: inBox(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

/// The open dialog's text button [label] ("Delete Feeder 4?"'s).
Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

bool enabled(WidgetTester tester, Finder button) =>
    tester.widget<ButtonStyleButton>(button).onPressed != null;

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

String? adviceOf(WidgetTester tester, String key) {
  final finder = find.byKey(ValueKey(key));
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder).data;
}

/// A snack bar in the Map tab's own Scaffold with [text].
Finder mapTabSnack(String text) => find.descendant(
  of: find.descendant(
    of: find.byType(MapScreen),
    matching: find.byType(SnackBar),
  ),
  matching: find.text(text),
);

/// A snack bar over the open sheet with [text] (S04-34 AC7).
Finder sheetSnack(String text) => find.descendant(
  of: find.descendant(of: sheet, matching: find.byType(SnackBar)),
  matching: find.text(text),
);

/// Opens feature [id]'s sheet.
Future<void> openSheet(WidgetTester tester, RemoveRanch r, String id) async {
  r.map.surface.tapFeature(id);
  await tester.pumpAndSettle();
  expect(sheet, findsOneWidget);
}

/// Taps the sheet's [finder], scrolled into view.
Future<void> tapInSheet(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: inSheet(find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens feature [id]'s sheet and its "Remove Feeder 4?" box.
Future<void> openRemove(WidgetTester tester, RemoveRanch r, String id) async {
  await openSheet(tester, r, id);
  await removeFromSheet(tester);
  expect(box, findsOneWidget);
}

/// Scrolls [finder] into view in the box, and taps it.
Future<void> tapInBox(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// In the open date picker, enters [date] and taps OK.
Future<void> enterPickerDate(WidgetTester tester, DateTime date) async {
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  final mm = date.month.toString().padLeft(2, '0');
  final dd = date.day.toString().padLeft(2, '0');
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    '$mm/$dd/${date.year}',
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

double heightOf(WidgetTester tester, Finder finder) =>
    tester.getSize(finder).height;

/// A feature service whose `softDelete` throws [error].
class _RefusingDeletes extends FeatureService {
  _RefusingDeletes(RemoveRanch r, this.error)
    : super(db: r.db, features: r.map.features, photos: r.photos);

  final Object error;

  @override
  Future<DateTime?> softDelete(String featureId) async => throw error;
}

void main() {
  group('S05-5 AC1: "Remove" and its box', () {
    testWidgets('S05-5 AC1: the sheet\'s button reads "Remove", not '
        '"Delete", and opens "Remove Feeder 4?" with "No longer there" and '
        'its line first, then "Delete" and its line, and "Cancel"; each '
        'button at least 48 dp', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openSheet(tester, r, r.feeder4);
      // 2026-12-21 (S09-2, M2): "Remove" is the form's, under "Edit".
      expect(sheetButton('Remove'), findsNothing);
      expect(sheetButton('Delete'), findsNothing);
      expect(heightOf(tester, sheetButton('Edit')), greaterThanOrEqualTo(48));

      await removeFromSheet(tester);
      expect(inBox('Remove Feeder 4?'), findsOneWidget);
      expect(inBox('No longer there'), findsOneWidget);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From today. It stays on earlier years' maps with its entries and "
        'photos.',
      );
      expect(inBox('Change date'), findsOneWidget);
      expect(inBox('Delete'), findsOneWidget);
      expect(
        textOf(tester, 'remove-delete-line'),
        'It was a mistake. It goes from every year.',
      );
      expect(inBox('Cancel'), findsOneWidget);
      // "No longer there" first.
      expect(
        tester.getTopLeft(noLongerThere).dy,
        lessThan(tester.getTopLeft(removeDelete).dy),
      );
      for (final label in [
        'No longer there',
        'Change date',
        'Delete',
        'Cancel',
      ]) {
        expect(
          heightOf(tester, boxButton(label)),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC1: "Change date" offers the days after the current '
        'place began up to today, today by default, with the helper; the '
        'line then names the date chosen', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2025, 3, 2));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2026, 12, 5));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(box, findsOneWidget);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From Dec 1, 2026. It stays on earlier years' maps with its entries "
        'and photos.',
      );
    });

    testWidgets('S05-5 AC1: "Cancel" closes the box: nothing is written and '
        'the sheet stays', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, boxButton('Cancel'));
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
    });
  });

  group('S05-5 AC10: "Remove" on the day the place shown began', () {
    /// Feeder 4 moved today: a new place from Dec 5, 2026.
    Future<void> movedToday(RemoveRanch r) async {
      await r.map.rawPlacement(
        'p4-today',
        r.home.id,
        r.feeder4,
        from: '2026-12-05',
        shape: point(feeder9At),
        createdAt: '2026-12-05T15:00:00.000Z',
      );
      await r.map.features.deriveGeometry(r.feeder4);
    }

    const feederLine =
        'Feeder 4 has been here since today, so "No longer there" can be '
        'chosen from tomorrow.';
    const closing = 'To change that, use "Where it\'s been".';

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    for (final year in [null, 2026]) {
      testWidgets(
        'S05-5 AC10: Feeder 4 moved today${year == null ? '' : ', '
                  'with the current year chosen'}: "No longer there" isn\'t offered; '
        'in its place "$feederLine", then once "$closing"; "Delete" is '
        'offered as before',
        (tester) async {
          final r = await RemoveRanch.make();
          await movedToday(r);
          if (year != null) await r.chooseYear(year);
          await r.open(tester);
          await openRemove(tester, r, r.feeder4);
          expect(noLongerThere, findsNothing);
          expect(removeChangeDate, findsNothing);
          expect(textOf(tester, 'remove-why-not-0'), feederLine);
          expect(textOf(tester, 'remove-why-not-1'), closing);
          expect(find.byKey(const ValueKey('remove-why-not-2')), findsNothing);
          expect(inBox(closing), findsOneWidget, reason: 'once');
          expect(
            tester
                .getTopLeft(find.byKey(const ValueKey('remove-why-not-1')))
                .dy,
            lessThan(tester.getTopLeft(removeDelete).dy),
          );
          expect(removeDelete, findsOneWidget);
          expect(
            textOf(tester, 'remove-delete-line'),
            'It was a mistake. It goes from every year.',
          );
          await tapInBox(tester, removeDelete);
          expect(inBox('Delete Feeder 4?'), findsOneWidget);
        },
      );
    }

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC10: an area added with "On the property since" '
        'today reads "Food plot 2 has had this shape since today, …"', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      final plot = await r.map.features.addPlaced(
        r.home.id,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: 'Food plot 2',
          geometry: toGeoJson(rectangle),
        ),
        since: DateTime.utc(2026, 12, 5),
      );
      await r.open(tester);
      await openRemove(tester, r, plot.id);
      expect(inBox('Remove Food plot 2?'), findsOneWidget);
      expect(noLongerThere, findsNothing);
      expect(
        textOf(tester, 'remove-why-not-0'),
        'Food plot 2 has had this shape since today, so "No longer there" '
        'can be chosen from tomorrow.',
      );
      expect(textOf(tester, 'remove-why-not-1'), closing);
    });

    testWidgets('S05-5 AC10: a place that began yesterday is offered "No '
        'longer there" from today, with no line', (tester) async {
      final r = await RemoveRanch.make();
      await r.map.rawPlacement(
        'p4-yesterday',
        r.home.id,
        r.feeder4,
        from: '2026-12-04',
        shape: point(feeder9At),
      );
      await r.map.features.deriveGeometry(r.feeder4);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      expect(noLongerThere, findsOneWidget);
      expect(find.byKey(const ValueKey('remove-why-not-0')), findsNothing);
    });
  });

  group('S05-5 AC2: "No longer there"', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC2: saved with today: the feature, its entries and '
        'its photos are kept; it is off today\'s map and on the maps of the '
        'years it was there; "Feeder 4 is off the map from Dec 5, 2026." '
        'shows', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      expect(r.drawn, contains(r.feeder4));
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);

      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-12-05', null),
      ]);
      expect((await r.row(r.feeder4)).deletedAt, isNull);
      final photos = await r.photoRows(r.feeder4);
      expect(photos, hasLength(1));
      expect(photos.single.deletedAt, isNull);
      for (final entry in r.entries) {
        expect(await r.map.linked(entry.id), {r.feeder4});
      }
      // It left today's map: its sheet closed, and the message shows.
      expect(sheet, findsNothing);
      expect(r.drawn, isNot(contains(r.feeder4)));
      expect(
        mapTabSnack('Feeder 4 is off the map from Dec 5, 2026.'),
        findsOneWidget,
      );

      // The years it was there: 2025, and this year's, where it is marked
      // removed.
      for (final year in [2025, 2026]) {
        await r.chooseYear(year);
        await tester.pumpAndSettle();
        expect(r.drawn, contains(r.feeder4), reason: '$year');
      }
      await r.chooseYear(2024);
      await tester.pumpAndSettle();
      expect(r.drawn, isNot(contains(r.feeder4)));
    });

    testWidgets('S05-5 AC2: an entry\'s link still names it, not '
        '"(deleted)"', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);
      await pushTo(tester, AppRoutes.entry(r.entries.last.id));
      expect(find.text('Location on map: Feeder 4'), findsOneWidget);
      expect(find.textContaining('(deleted)'), findsNothing);
    });

    testWidgets('S05-5 AC2: the advice shows when entries name it on or '
        'after the date, with their count; none from today; the save takes '
        'the date chosen', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      expect(adviceOf(tester, 'remove-no-longer-there-advice'), isNull);

      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 11, 1));
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '1 entry after Nov 1, 2026 names Feeder 4. The entry keeps it.',
      );
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 6, 1));
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '2 entries after Jun 1, 2026 name Feeder 4. They keep it.',
      );
      // Advice never blocks the save (O18).
      await tapInBox(tester, noLongerThere);
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-06-01', null),
      ]);
      expect(
        mapTabSnack('Feeder 4 is off the map from Jun 1, 2026.'),
        findsOneWidget,
      );
    });

    testWidgets('S05-5 AC2, AC5: with the current year chosen, a feature '
        'taken down earlier this year stays on this year\'s map, its sheet '
        'reads "Removed Dec 1, 2026" and offers "It\'s back"', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 12, 1));
      await tapInBox(tester, noLongerThere);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 4 is off the map from Dec 1, 2026.'),
        findsOneWidget,
      );
      expect(r.drawn, contains(r.feeder4));

      await openSheet(tester, r, r.feeder4);
      expect(
        tester
            .widget<Text>(
              find.descendant(of: placeLine, matching: find.byType(Text)).first,
            )
            .data,
        'Removed Dec 1, 2026',
      );
      expect(itsBack, findsOneWidget);
      // "Remove" again: "No longer there" isn't offered, and the box says
      // why; "Delete" still is.
      await removeFromSheet(tester);
      expect(noLongerThere, findsNothing);
      expect(
        textOf(tester, 'remove-why-not-0'),
        'Feeder 4 is already marked removed from Dec 1, 2026.',
      );
      expect(
        textOf(tester, 'remove-why-not-1'),
        'To change that, use "Where it\'s been".',
      );
      expect(removeDelete, findsOneWidget);
    });
  });

  group('S05-5 AC3: "Delete"', () {
    testWidgets('S05-5 AC3: "Delete" closes the box and today\'s "Delete '
        'Feeder 4?" shows, its sentences and buttons unchanged; "Cancel" '
        'returns to the sheet', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeDelete);
      expect(inBox('Remove Feeder 4?'), findsNothing);
      expect(box, findsOneWidget);
      expect(inBox('Delete Feeder 4?'), findsOneWidget);
      expect(
        inBox(
          'It will be removed from the map. Its 3 log entries are kept. '
          'Its 1 photo is deleted with it.',
        ),
        findsOneWidget,
      );
      expect(dialogButton('Cancel'), findsOneWidget);
      expect(dialogButton('Delete'), findsOneWidget);

      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect((await r.row(r.feeder4)).deletedAt, isNull);
    });

    testWidgets('S05-5 AC3: "Delete" there is a soft delete with its photos '
        'and placements, the sheet closes, and entries name it "Feeder 4 '
        '(deleted)"', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeDelete);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();

      final deletedAt = (await r.row(r.feeder4)).deletedAt;
      expect(deletedAt, isNotNull);
      expect(sheet, findsNothing);
      expect(r.drawn, isNot(contains(r.feeder4)));
      final placements = await (r.db.select(
        r.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(r.feeder4))).get();
      expect(placements.map((p) => p.deletedAt).toSet(), {deletedAt});
      final photos = await r.photoRows(r.feeder4);
      expect(photos.map((p) => p.deletedAt).toSet(), {deletedAt});

      await pushTo(tester, AppRoutes.entry(r.entries.last.id));
      expect(find.text('Location on map: Feeder 4 (deleted)'), findsOneWidget);
    });
  });

  group('S05-5 AC5: "It\'s back"', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC5: with the current year chosen, a feature taken '
        'down earlier this year: "Removed Jun 2, 2026" and "It\'s back", '
        'whose box shows its line, "Change date", the maps that change, "Put '
        'it back" and "Cancel"; "Put it back" adds a place from today with '
        'the shape it last had, and "Feeder 9 is back from Dec 5, 2026." '
        'shows', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      expect(r.drawn, contains(r.feeder9));
      await openSheet(tester, r, r.feeder9);
      expect(inSheet(find.text('Removed Jun 2, 2026')), findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
      expect(heightOf(tester, itsBack), greaterThanOrEqualTo(48));

      await tapInSheet(tester, itsBack);
      expect(inBox('Put Feeder 9 back on the map?'), findsOneWidget);
      expect(
        textOf(tester, 'back-line'),
        "From today. Earlier dates don't change.",
      );
      expect(inBox('Change date'), findsOneWidget);
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2026, and today's.",
      );
      expect(inBox('Put it back'), findsOneWidget);
      expect(inBox('Cancel'), findsOneWidget);

      await tapInBox(tester, putItBack);
      expect(await r.rows(r.feeder9), [
        ('2025-03-01', point(feeder9At)),
        ('2026-06-02', null),
        ('2026-12-05', point(feeder9At)),
      ]);
      expect(sheet, findsNothing);
      expect(mapTabSnack('Feeder 9 is back from Dec 5, 2026.'), findsOneWidget);
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(r.drawn, contains(r.feeder9), reason: "on today's map");
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC5: "Change date" offers the days after the "not '
        'there" date up to today; the line and the maps follow the date '
        'chosen, and "Put it back" takes it', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      await tapInBox(tester, backChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2026, 6, 3));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2026, 12, 5));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await enterPickerDate(tester, DateTime(2026, 9, 1));
      expect(
        textOf(tester, 'back-line'),
        "From Sep 1, 2026. Earlier dates don't change.",
      );
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2026, and today's.",
      );
      await tapInBox(tester, putItBack);
      expect((await r.rows(r.feeder9)).last, ('2026-09-01', point(feeder9At)));
      expect(mapTabSnack('Feeder 9 is back from Sep 1, 2026.'), findsOneWidget);
    });

    testWidgets('S05-5 AC5: "Cancel" writes nothing and the sheet stays', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      await tapInBox(tester, boxButton('Cancel'));
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect(await r.rows(r.feeder9), hasLength(2));
    });

    testWidgets('S05-5 AC5: a feature that isn\'t removed has no "It\'s '
        'back"', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder4);
      expect(itsBack, findsNothing);
    });

    // Changed on 2026-12-07 by S05-14 (AC5), which turns "It's back" on on
    // a past year and on a date. Was "S05-5 AC5: on a past year and on a
    // date the button shows beside "Removed Jun 2, 2026" but stays off
    // until S05-14", expecting it off in both views.
    testWidgets('S05-5 AC5, S05-14 AC5: on a past year and on a date the '
        'button shows beside "Removed Jun 2, 2026", and is on', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2025);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      expect(inSheet(find.text('Removed Jun 2, 2026')), findsOneWidget);
      expect(itsBack, findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await r.chooseYear(null);
      await goTo(
        tester,
        AppRoutes.mapFeature(r.home.id, r.feeder9, on: DateTime.utc(2025, 8)),
      );
      expect(sheet, findsOneWidget);
      expect(inSheet(find.text('Removed Jun 2, 2026')), findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
    });
  });

  group('S05-5 AC6: a failed or refused write', () {
    for (final (name, error) in [
      ('failed', Exception('disk full')),
      ('refused', const WriteRefused(WriteRefusalReason.changed)),
    ]) {
      testWidgets('S05-5 AC6: "No longer there" $name: "The change '
          'couldn\'t be saved." over the sheet, which stays open; nothing '
          'is written', (tester) async {
        final r = await RemoveRanch.make();
        final features = r.gated()..places.error = error;
        await r.open(tester, features: features);
        await openRemove(tester, r, r.feeder4);
        await tapInBox(tester, noLongerThere);
        expect(tester.takeException(), isNull);
        expect(features.places.writes, 1);
        expect(sheet, findsOneWidget);
        expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
        expect(mapTabSnack("The change couldn't be saved."), findsNothing);
        expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
        // The sheet still works: "Remove" asks again.
        await removeFromSheet(tester);
        expect(inBox('Remove Feeder 4?'), findsOneWidget);
      });

      testWidgets('S05-5 AC6: "It\'s back" $name: "The change couldn\'t be '
          'saved." over the sheet, which stays open; nothing is written', (
        tester,
      ) async {
        final r = await RemoveRanch.make();
        await r.chooseYear(2026);
        final features = r.gated()..places.error = error;
        await r.open(tester, features: features);
        await openSheet(tester, r, r.feeder9);
        await tapInSheet(tester, itsBack);
        await tapInBox(tester, putItBack);
        expect(tester.takeException(), isNull);
        expect(sheet, findsOneWidget);
        expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
        expect(mapTabSnack("The change couldn't be saved."), findsNothing);
        expect(await r.rows(r.feeder9), hasLength(2));
      });
    }

    testWidgets('S05-5 AC6: "Delete" refused: "The feature couldn\'t be '
        'deleted." over the sheet, which stays open', (tester) async {
      final r = await RemoveRanch.make();
      await r.open(
        tester,
        extra: [
          featureServiceProvider.overrideWithValue(
            _RefusingDeletes(r, StateError('gone')),
          ),
        ],
      );
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeDelete);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect(sheetSnack("The feature couldn't be deleted."), findsOneWidget);
      expect((await r.row(r.feeder4)).deletedAt, isNull);
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC6 (D04-17): "No longer there" ending after another '
        'property became current: the sheet has gone, nothing more is '
        'popped, the change is stored and nothing is said on Creek Place', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      features.places.hold();
      await tapInBox(tester, noLongerThere);
      expect(features.places.writes, 1, reason: 'the write waits');

      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(sheet, findsNothing, reason: 'the Map tab closed the sheet');

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.textContaining('is off the map'), findsNothing);
      expect((await r.rows(r.feeder4)).last, ('2026-12-05', null));
    });

    testWidgets('S05-5 AC6 (D04-17): "No longer there" refused after another '
        'property became current still says so', (tester) async {
      final r = await RemoveRanch.make();
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      features.places
        ..hold()
        ..error = StateError('gone');
      await tapInBox(tester, noLongerThere);
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.text("The change couldn't be saved."), findsOneWidget);
    });
  });

  group('S05-5 AC7: the boxes on S04-43\'s guard list', () {
    test('S05-5 AC7: "Remove Feeder 4?" and "Put Feeder 4 back on the '
        'map?" are on the guard list', () {
      final keys = barSurfaces.map((s) => s.scanKey).toSet();
      expect(
        keys,
        containsAll([
          'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
          'dialog features/map/feature_sheet.dart _FeatureSheetState._back',
        ]),
      );
    });

    testWidgets('S05-5 AC7: "Put Feeder 9 back on the map?"\'s buttons are '
        'at least 48 dp', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      for (final label in ['Change date', 'Put it back', 'Cancel']) {
        expect(
          heightOf(tester, boxButton(label)),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });
  });

  group('S05-5 AC8: nothing opens over a closing sheet', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-5 AC8: "Add photos" tapped while "No longer there" '
        'writes: nothing opens, and when the write ends the sheet closes', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      features.places.hold();
      await tapInBox(tester, noLongerThere);
      expect(features.places.writes, 1, reason: 'the write waits');

      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tapInSheet(tester, add);
      expect(find.byType(AddPhotosSheet), findsNothing);

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sheet, findsNothing, reason: 'closed when the write ended');
      expect(find.byType(AddPhotosSheet), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget, reason: 'Map tab');
      expect((await r.rows(r.feeder4)).last, ('2026-12-05', null));
    });

    testWidgets('S05-5 AC8: after a failed "No longer there", "Add photos" '
        'opens again', (tester) async {
      final r = await RemoveRanch.make();
      final features = r.gated()..places.error = Exception('disk full');
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);
      final add = inSheet(find.widgetWithText(OutlinedButton, 'Add photos'));
      await tapInSheet(tester, add);
      expect(find.byType(AddPhotosSheet), findsOneWidget);
    });
  });

  group('S05-14 AC1: a past year\'s "Remove"', () {
    testWidgets('S05-14 AC1: on the 2023 map "Remove" opens "Change the 2023 '
        'map?" with "It wasn\'t there yet", "No longer there" and "Delete", '
        'in that order, each with its lines, the maps that change and '
        '"Change date"; no line says an answer is missing', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openSheet(tester, r, r.feeder1);
      expect(enabled(tester, sheetButton('Edit')), isTrue);
      await removeFromSheet(tester);

      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('Remove Feeder 1?'), findsNothing);
      expect(inBox("It wasn't there yet"), findsOneWidget);
      expect(
        textOf(tester, 'remove-not-there-yet-line'),
        'It was put in on Jan 1, 2024.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-sentence'),
        'It comes off the 2023 map and earlier ones. From Jan 1, 2024 '
        'nothing changes.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-maps'),
        'Maps that change: 2023 and earlier.',
      );
      expect(notThereYetChangeDate, findsOneWidget);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        'It was taken down on Jan 1, 2023.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-sentence'),
        "It comes off the 2023 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: 2023 to 2026, and today's.",
      );
      expect(removeChangeDate, findsOneWidget);
      expect(
        textOf(tester, 'remove-delete-line'),
        'It was a mistake. It goes from every year.',
      );
      expect(inBox('Cancel'), findsOneWidget);
      expect(find.byKey(const ValueKey('remove-why-not-0')), findsNothing);
      // In that order (Q202's assumption).
      final tops = [
        for (final finder in [notThereYet, noLongerThere, removeDelete])
          tester.getTopLeft(finder).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      expect(tops.toSet(), hasLength(3));
    });

    testWidgets('S05-14 AC1: the advice under each answer counts the '
        'entries on the side of its date it takes Feeder 1 off', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      expect(
        adviceOf(tester, 'remove-not-there-yet-advice'),
        '1 entry before Jan 1, 2024 names Feeder 1. The entry keeps it.',
      );
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '2 entries after Jan 1, 2023 name Feeder 1. They keep it.',
      );
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 67): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-14 AC1, AC8: "Change date" under each answer offers its '
        'limits; the lines, the maps and the advice follow the date chosen', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);

      await tapInBox(tester, notThereYetChangeDate);
      var picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2024));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2024));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await enterPickerDate(tester, DateTime(2025, 3, 3));
      expect(
        textOf(tester, 'remove-not-there-yet-line'),
        'It was put in on Mar 3, 2025.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-sentence'),
        'It comes off the 2024 map and earlier ones. From Mar 3, 2025 '
        'nothing changes.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-maps'),
        'Maps that change: 2024 and earlier.',
      );
      expect(
        adviceOf(tester, 'remove-not-there-yet-advice'),
        '1 entry before Mar 3, 2025 names Feeder 1. The entry keeps it.',
      );
      // The other answer keeps its own date.
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        'It was taken down on Jan 1, 2023.',
      );

      await tapInBox(tester, removeChangeDate);
      picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
      expect(picker.firstDate, DateTime(2023));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2023));
      await enterPickerDate(tester, DateTime(2023, 6, 2));
      // AC8: Jun 2, 2023 keeps it on the 2023 map, marked "Removed".
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        'It was taken down on Jun 2, 2023.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-sentence'),
        "It comes off the 2024 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: 2024 to 2026, and today's.",
      );
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '1 entry after Jun 2, 2023 names Feeder 1. The entry keeps it.',
      );

      // AC8: a date after Jan 1 of this year changes no year's map.
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 3, 1));
      expect(
        textOf(tester, 'remove-no-longer-there-sentence'),
        "It comes off today's map. Earlier maps keep it.",
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: today's.",
      );
      expect(adviceOf(tester, 'remove-no-longer-there-advice'), isNull);
    });

    testWidgets('S05-14 AC1: a feeder that moved in 2024: "No longer there" '
        'isn\'t offered and one line says why, then "To change that, use '
        '"Where it\'s been"."; "It wasn\'t there yet" and "Delete" are', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder2);
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(notThereYet, findsOneWidget);
      expect(noLongerThere, findsNothing);
      expect(whyNotLines(tester), [
        'Feeder 2 moved on Mar 3, 2024, so it was still there after 2023.',
        'To change that, use "Where it\'s been".',
      ]);
      expect(removeDelete, findsOneWidget);
      // The lines sit in the missing answer's place, above "Delete".
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('remove-why-not-1'))).dy,
        lessThan(tester.getTopLeft(removeDelete).dy),
      );
    });

    testWidgets('S05-14 AC1: a feeder that was somewhere else before: "It '
        'wasn\'t there yet" isn\'t offered, with its line; "No longer there" '
        'from Jan 1, 2023 is', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder5);
      expect(notThereYet, findsNothing);
      expect(noLongerThere, findsOneWidget);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        'It was taken down on Jan 1, 2023.',
      );
      expect(whyNotLines(tester), [
        'Feeder 5 was somewhere else before Jun 14, 2022, so it was already '
            'on the map.',
        'To change that, use "Where it\'s been".',
      ]);
    });

    testWidgets('S05-14 AC1: a feeder taken down in 2023: neither answer is '
        'offered, each line says why once, then the closing line once; '
        '"Delete" is offered', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder6);
      expect(notThereYet, findsNothing);
      expect(noLongerThere, findsNothing);
      expect(whyNotLines(tester), [
        'Feeder 6 was removed on Jun 2, 2023, so it was put in before that.',
        'Feeder 6 is already marked removed from Jun 2, 2023.',
        'To change that, use "Where it\'s been".',
      ]);
      expect(removeDelete, findsOneWidget);
    });

    testWidgets('S05-14 AC1 (S05-10 AC12): the place shown ended on Dec 31, '
        '2023 with a move on Jan 1, 2024: neither answer, and S05-10 AC12\'s '
        'line once, then the closing line', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder3);
      expect(notThereYet, findsNothing);
      expect(noLongerThere, findsNothing);
      expect(whyNotLines(tester), [
        'Feeder 3 moved on Jan 1, 2024, so 2023 was its last year here.',
        'To change that, use "Where it\'s been".',
      ]);
      expect(removeDelete, findsOneWidget);
    });

    testWidgets('S05-14 AC1: "Delete" opens "Delete Feeder 1?" as S05-5 AC3: '
        '"Cancel" returns to the sheet, "Delete" soft-deletes it from every '
        'year', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      await tapInBox(tester, removeDelete);
      expect(inBox('Change the 2023 map?'), findsNothing);
      expect(inBox('Delete Feeder 1?'), findsOneWidget);
      expect(
        inBox('It will be removed from the map. Its 2 log entries are kept.'),
        findsOneWidget,
      );
      await tester.tap(dialogButton('Cancel'));
      await tester.pumpAndSettle();
      expect(sheet, findsOneWidget);
      expect((await r.row(r.feeder1)).deletedAt, isNull);

      await removeFromSheet(tester);
      await tapInBox(tester, removeDelete);
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect((await r.row(r.feeder1)).deletedAt, isNotNull);
      expect(sheet, findsNothing);
      expect(r.drawn, isNot(contains(r.feeder1)));
      expect(yearCard, findsOneWidget, reason: 'the view stays');
    });

    testWidgets('S05-14 AC1: "Cancel" writes nothing and the sheet stays', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      await tapInBox(tester, boxButton('Cancel'));
      expect(box, findsNothing);
      expect(sheet, findsOneWidget);
      expect(await r.rows(r.feeder1), [(null, point(pastAt['Feeder 1']!))]);
    });
  });

  group('S05-14 AC2: "It wasn\'t there yet"', () {
    testWidgets('S05-14 AC2: saved from Jan 1, 2024: Feeder 1 is off the 2023 '
        'map and earlier ones and unchanged from the date on; "Feeder 1 is on '
        'the map from Jan 1, 2024." shows and the view stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      final at = point(pastAt['Feeder 1']!);
      await openRemove(tester, r, r.feeder1);
      await tapInBox(tester, notThereYet);

      expect(await r.rows(r.feeder1), [('2024-01-01', at)]);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 1 is on the map from Jan 1, 2024.'),
        findsOneWidget,
      );
      expect(yearCard, findsOneWidget, reason: 'the 2023 map stays');
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(r.drawn, isNot(contains(r.feeder1)), reason: '2023');
      expect(await r.storedYear(), 2023);
      for (final (year, there) in [
        (2021, false),
        (2022, false),
        (2024, true),
        (2025, true),
        (2026, true),
        (null, true),
      ]) {
        await r.chooseYear(year);
        await tester.pumpAndSettle();
        expect(
          r.drawn.contains(r.feeder1),
          there,
          reason: '${year ?? 'today'}',
        );
      }
      // Its entries still name it.
      for (final entry in r.pastEntries) {
        expect(await r.map.linked(entry.id), {r.feeder1});
      }
    });

    testWidgets('S05-14 AC2: with a date chosen, the save and the message '
        'take it, and the advice before it never blocks the save', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      await tapInBox(tester, notThereYetChangeDate);
      await enterPickerDate(tester, DateTime(2025, 7, 1));
      expect(
        adviceOf(tester, 'remove-not-there-yet-advice'),
        '2 entries before Jul 1, 2025 name Feeder 1. They keep it.',
      );
      await tapInBox(tester, notThereYet);
      expect(await r.rows(r.feeder1), [
        ('2025-07-01', point(pastAt['Feeder 1']!)),
      ]);
      expect(
        mapTabSnack('Feeder 1 is on the map from Jul 1, 2025.'),
        findsOneWidget,
      );
      await r.chooseYear(2024);
      await tester.pumpAndSettle();
      expect(r.drawn, isNot(contains(r.feeder1)), reason: '2024');
      await r.chooseYear(2025);
      await tester.pumpAndSettle();
      expect(r.drawn, contains(r.feeder1), reason: '2025');
    });
  });

  group('S05-14 AC3: "No longer there" on a past year', () {
    testWidgets('S05-14 AC3: saved from Jan 1, 2023: Feeder 1 is off the 2023 '
        'map and every later one, today\'s included, and on 2022\'s; "Feeder '
        '1 is off the map from Jan 1, 2023." shows', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      final at = point(pastAt['Feeder 1']!);
      await openRemove(tester, r, r.feeder1);
      await tapInBox(tester, noLongerThere);

      expect(await r.rows(r.feeder1), [(null, at), ('2023-01-01', null)]);
      expect((await r.row(r.feeder1)).deletedAt, isNull);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 1 is off the map from Jan 1, 2023.'),
        findsOneWidget,
      );
      expect(yearCard, findsOneWidget, reason: 'the 2023 map stays');
      for (final (year, there) in [
        (2022, true),
        (2023, false),
        (2024, false),
        (2026, false),
        (null, false),
      ]) {
        await r.chooseYear(year);
        await tester.pumpAndSettle();
        expect(
          r.drawn.contains(r.feeder1),
          there,
          reason: '${year ?? 'today'}',
        );
      }
    });

    testWidgets('S05-14 AC3: saved from Jun 2, 2023, Feeder 1 is still on the '
        '2023 map, its sheet marked "Removed Jun 2, 2023" with "It\'s back"; '
        'off 2024\'s and today\'s', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2023, 6, 2));
      await tapInBox(tester, noLongerThere);
      expect(
        mapTabSnack('Feeder 1 is off the map from Jun 2, 2023.'),
        findsOneWidget,
      );
      expect(r.drawn, contains(r.feeder1));
      await openSheet(tester, r, r.feeder1);
      expect(inSheet(find.text('Removed Jun 2, 2023')), findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      for (final year in [2024, null]) {
        await r.chooseYear(year);
        await tester.pumpAndSettle();
        expect(r.drawn, isNot(contains(r.feeder1)), reason: '$year');
      }
    });
  });

  group('S05-14 AC4: "Remove" on a date', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 67): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-14 AC4: on the map on May 1, 2023, "Remove" opens '
        '"Remove Feeder 5?" with "No longer there" (from today, after the '
        'place shown began, with the maps that change) and "Delete"; saved, '
        'the visit stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      // 2021's map has Feeder 5 at its first place, so the link to May 1,
      // 2023 visits the date (S05-12's table).
      await r.chooseYear(2021);
      await r.open(tester);
      await goTo(
        tester,
        AppRoutes.mapFeature(r.home.id, r.feeder5, on: DateTime.utc(2023, 5)),
      );
      expect(find.text('Showing the map on May 1, 2023'), findsOneWidget);
      expect(sheet, findsOneWidget);
      expect(enabled(tester, sheetButton('Edit')), isTrue);
      await removeFromSheet(tester);

      expect(inBox('Remove Feeder 5?'), findsOneWidget);
      expect(find.textContaining('Change the'), findsNothing);
      expect(notThereYet, findsNothing);
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From today. It stays on earlier years' maps with its entries and "
        'photos.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: today's.",
      );
      expect(removeDelete, findsOneWidget);
      expect(find.byKey(const ValueKey('remove-why-not-0')), findsNothing);

      await tapInBox(tester, removeChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2022, 6, 15));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      expect(picker.initialDate, DateTime(2026, 12, 5));
      await enterPickerDate(tester, DateTime(2025));
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From Jan 1, 2025. It stays on earlier years' maps with its entries "
        'and photos.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: 2025 to 2026, and today's.",
      );
      await tapInBox(tester, noLongerThere);
      expect(await r.rows(r.feeder5), [
        (null, point(pastAt['Feeder 5']!)),
        ('2022-06-14', point(movedAt['Feeder 5']!)),
        ('2025-01-01', null),
      ]);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 5 is off the map from Jan 1, 2025.'),
        findsOneWidget,
      );
      expect(find.text('Showing the map on May 1, 2023'), findsOneWidget);
      expect(r.drawn, contains(r.feeder5), reason: 'there on May 1, 2023');
    });

    testWidgets('S05-14 AC4: a place followed by a move offers "Delete" '
        'alone, with no line (as on a date, S05-13\'s reading 7)', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await goTo(
        tester,
        AppRoutes.mapFeature(r.home.id, r.feeder2, on: DateTime.utc(2023, 5)),
      );
      expect(find.text('Showing the map on May 1, 2023'), findsOneWidget);
      await removeFromSheet(tester);
      expect(inBox('Remove Feeder 2?'), findsOneWidget);
      expect(noLongerThere, findsNothing);
      expect(notThereYet, findsNothing);
      expect(find.byKey(const ValueKey('remove-why-not-0')), findsNothing);
      expect(removeDelete, findsOneWidget);
    });
  });

  group('S05-14 AC5: "It\'s back" on a past year and on a date', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 67): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-14 AC5: on the 2023 map, Feeder 6 "Removed Jun 2, 2023" '
        'offers "It\'s back" with S05-5 AC5\'s box, its own title and the '
        'maps that change; "Put it back" from Jun 3, 2023 is saved and the '
        '2023 map stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openSheet(tester, r, r.feeder6);
      expect(inSheet(find.text('Removed Jun 2, 2023')), findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
      await tapInSheet(tester, itsBack);

      expect(inBox('Put Feeder 6 back on the map?'), findsOneWidget);
      expect(inBox('Change the 2023 map?'), findsNothing);
      expect(
        textOf(tester, 'back-line'),
        "From today. Earlier dates don't change.",
      );
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2026, and today's.",
      );
      await tapInBox(tester, backChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2023, 6, 3));
      expect(picker.lastDate, DateTime(2026, 12, 5));
      await enterPickerDate(tester, DateTime(2023, 6, 3));
      expect(
        textOf(tester, 'back-line'),
        "From Jun 3, 2023. Earlier dates don't change.",
      );
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2023 to 2026, and today's.",
      );
      await tapInBox(tester, putItBack);

      final at = point(pastAt['Feeder 6']!);
      expect(await r.rows(r.feeder6), [
        (null, at),
        ('2023-06-02', null),
        ('2023-06-03', at),
      ]);
      expect(sheet, findsNothing);
      expect(mapTabSnack('Feeder 6 is back from Jun 3, 2023.'), findsOneWidget);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(await r.storedYear(), 2023, reason: 'the view stays');
      expect(r.drawn, contains(r.feeder6));
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 67): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('S05-14 AC5: on the map on Mar 1, 2023, Feeder 6 shows '
        '"Removed Jun 2, 2023" and "It\'s back"; put back from today, the '
        'visit stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await goTo(
        tester,
        AppRoutes.mapFeature(r.home.id, r.feeder6, on: DateTime.utc(2023, 3)),
      );
      expect(find.text('Showing the map on Mar 1, 2023'), findsOneWidget);
      expect(inSheet(find.text('Removed Jun 2, 2023')), findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
      await tapInSheet(tester, itsBack);
      expect(inBox('Put Feeder 6 back on the map?'), findsOneWidget);
      expect(
        textOf(tester, 'back-maps'),
        "Maps that change: 2026, and today's.",
      );
      await tapInBox(tester, putItBack);
      expect((await r.rows(r.feeder6)).last, (
        '2026-12-05',
        point(pastAt['Feeder 6']!),
      ));
      expect(mapTabSnack('Feeder 6 is back from Dec 5, 2026.'), findsOneWidget);
      expect(find.text('Showing the map on Mar 1, 2023'), findsOneWidget);
    });
  });

  group('S05-14 AC6: a failed or refused write', () {
    for (final (name, error) in [
      ('failed', Exception('disk full')),
      ('refused', const WriteRefused(WriteRefusalReason.changed)),
    ]) {
      for (final (label, answer) in [
        ("It wasn't there yet", () => notThereYet),
        ('No longer there', () => noLongerThere),
      ]) {
        testWidgets('S05-14 AC6: "$label" on the 2023 map $name: "The change '
            'couldn\'t be saved." over the sheet, which stays open and works; '
            'nothing is written', (tester) async {
          final r = await RemoveRanch.make(past: true);
          await r.chooseYear(2023);
          final features = r.gated()..places.error = error;
          await r.open(tester, features: features);
          await openRemove(tester, r, r.feeder1);
          await tapInBox(tester, answer());
          expect(tester.takeException(), isNull);
          expect(features.places.writes, 1);
          expect(sheet, findsOneWidget);
          expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
          expect(mapTabSnack("The change couldn't be saved."), findsNothing);
          expect(await r.rows(r.feeder1), [(null, point(pastAt['Feeder 1']!))]);
          await removeFromSheet(tester);
          expect(inBox('Change the 2023 map?'), findsOneWidget);
        });
      }

      testWidgets('S05-14 AC6: "It\'s back" on the 2023 map $name: "The '
          'change couldn\'t be saved." over the sheet, which stays open', (
        tester,
      ) async {
        final r = await RemoveRanch.make(past: true);
        await r.chooseYear(2023);
        final features = r.gated()..places.error = error;
        await r.open(tester, features: features);
        await openSheet(tester, r, r.feeder6);
        await tapInSheet(tester, itsBack);
        await tapInBox(tester, putItBack);
        expect(tester.takeException(), isNull);
        expect(sheet, findsOneWidget);
        expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
        expect(await r.rows(r.feeder6), hasLength(2));
      });
    }

    testWidgets('S05-14 AC6 (D40): Feeder 1 moved by another write while '
        '"Change the 2023 map?" is open: "It wasn\'t there yet" is refused, '
        '"The change couldn\'t be saved." shows over the sheet, and nothing '
        'more is written', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      await r.map.rawPlacement(
        'p1-moved',
        r.home.id,
        r.feeder1,
        from: '2025-01-01',
        shape: point(feederAt),
      );
      await tapInBox(tester, notThereYet);
      expect(tester.takeException(), isNull);
      expect(sheet, findsOneWidget);
      expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
      expect(await r.rows(r.feeder1), [
        (null, point(pastAt['Feeder 1']!)),
        ('2025-01-01', point(feederAt)),
      ]);
    });

    testWidgets('S05-14 AC6 (D04-17): "It wasn\'t there yet" ending after '
        'another property became current: the sheet has gone, nothing more '
        'is popped, the change is stored and nothing is said on Creek '
        'Place', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      final features = r.gated();
      await r.open(tester, features: features);
      await openRemove(tester, r, r.feeder1);
      features.places.hold();
      await tapInBox(tester, notThereYet);
      expect(features.places.writes, 1, reason: 'the write waits');

      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(sheet, findsNothing, reason: 'the Map tab closed the sheet');

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget, reason: 'Map tab');
      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.textContaining('is on the map from'), findsNothing);
      expect(await r.rows(r.feeder1), [
        ('2024-01-01', point(pastAt['Feeder 1']!)),
      ]);
    });

    testWidgets('S05-14 AC6 (D04-17): "It\'s back" on the 2023 map refused '
        'after another property became current still says so', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      final features = r.gated();
      await r.open(tester, features: features);
      await openSheet(tester, r, r.feeder6);
      await tapInSheet(tester, itsBack);
      features.places
        ..hold()
        ..error = StateError('gone');
      await tapInBox(tester, putItBack);
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();

      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.text("The change couldn't be saved."), findsOneWidget);
    });
  });

  group('S05-14 AC7: the new boxes on S04-43\'s guard list', () {
    test('S05-14 AC7: a past year\'s "Remove" box, the date\'s, and "It\'s '
        'back" there are named rows of the guard list, on the keys their '
        'showDialog calls have', () {
      final rows = {for (final s in barSurfaces) s.name: s.scanKey};
      expect(
        rows['"Change the 2023 map?" from "Remove" on a past year, with "It '
            'wasn\'t there yet", "No longer there" and "Delete" (S05-14 '
            'AC1)'],
        'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
      );
      expect(
        rows['"Remove Feeder 4?" on a date, with the maps that change '
            '(S05-14 AC4)'],
        'dialog features/map/feature_sheet.dart _FeatureSheetState._remove',
      );
      expect(
        rows['"Put Feeder 4 back on the map?" on a past year and on a date '
            '(S05-14 AC5)'],
        'dialog features/map/feature_sheet.dart _FeatureSheetState._back',
      );
    });

    testWidgets('S05-14 AC7: "Change the 2023 map?"\'s buttons are at least '
        '48 dp', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      for (final (label, finder) in [
        ("It wasn't there yet", notThereYet),
        ('its Change date', notThereYetChangeDate),
        ('No longer there', noLongerThere),
        ('its Change date', removeChangeDate),
        ('Delete', removeDelete),
        ('Cancel', boxButton('Cancel')),
      ]) {
        expect(
          heightOf(tester, finder),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });

    testWidgets('S05-14 AC7: on a 360 x 640 dp phone at 2.0x text, "Change '
        'the 2023 map?" scrolls, nothing overflows, and each button can be '
        'scrolled to and hit', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openRemove(tester, r, r.feeder1);
      expect(tester.takeException(), isNull);
      for (final (label, finder) in [
        ("It wasn't there yet", notThereYet),
        ('its Change date', notThereYetChangeDate),
        ('No longer there', noLongerThere),
        ('its Change date', removeChangeDate),
        ('Delete', removeDelete),
        ('Cancel', boxButton('Cancel')),
      ]) {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final target = finder.evaluate().single.renderObject!;
        final path = tester.hitTestOnBinding(tester.getCenter(finder)).path;
        expect(
          path.any((entry) => identical(entry.target, target)),
          isTrue,
          reason: label,
        );
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S05-5 (round 13)', () {
    testWidgets('QA S05-5 AC6 (round 13, D40): Feeder 4 moved by another '
        'write while "Remove Feeder 4?" is open: "No longer there" is '
        'refused as the rows changed, "The change couldn\'t be saved." shows '
        'over the sheet, which stays, and nothing more is written', (
      tester,
    ) async {
      final r = await RemoveRanch.make();
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await r.map.rawPlacement(
        'p4-moved',
        r.home.id,
        r.feeder4,
        from: '2026-12-01',
        shape: point(feeder9At),
      );
      await r.map.features.deriveGeometry(r.feeder4);
      await tester.pumpAndSettle();
      expect(inBox('Remove Feeder 4?'), findsOneWidget);
      await tapInBox(tester, noLongerThere);
      expect(tester.takeException(), isNull);
      expect(sheet, findsOneWidget);
      expect(sheetSnack("The change couldn't be saved."), findsOneWidget);
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-12-01', point(feeder9At)),
      ]);
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('QA S05-5 (round 13, reading 3\'s second case): removed today '
        'with the current year chosen: "Removed Dec 5, 2026" and no "It\'s '
        'back" (no day after the "not there" date is left); "Remove" says '
        'it is already marked removed and offers "Delete"', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, noLongerThere);
      expect(
        mapTabSnack('Feeder 4 is off the map from Dec 5, 2026.'),
        findsOneWidget,
      );
      expect(r.drawn, contains(r.feeder4), reason: "on 2026's map");
      await openSheet(tester, r, r.feeder4);
      expect(inSheet(find.text('Removed Dec 5, 2026')), findsOneWidget);
      expect(itsBack, findsNothing);
      await removeFromSheet(tester);
      expect(noLongerThere, findsNothing);
      expect(
        textOf(tester, 'remove-why-not-0'),
        'Feeder 4 is already marked removed from Dec 5, 2026.',
      );
      expect(removeDelete, findsOneWidget);
      await tapInBox(tester, boxButton('Cancel'));
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(r.drawn, isNot(contains(r.feeder4)), reason: "today's map");
    });

    // Changed on 2026-12-07 by S05-14 (AC5), which turns "It's back" on on
    // a past year: the last line expects it on. Was "… where its sheet
    // reads "Removed Jan 1, 2026" with "It's back" off (a past year)".
    testWidgets('QA S05-5 AC2 (round 13, the year boundary): with 2026 '
        'chosen, "No longer there" from Jan 1, 2026: the advice counts the '
        'two entries of 2026; saved, Feeder 4 leaves 2026\'s map and stays on '
        '2025\'s, where its sheet reads "Removed Jan 1, 2026" with "It\'s '
        'back" on (S05-14)', (tester) async {
      final r = await RemoveRanch.make();
      await r.chooseYear(2026);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      await tapInBox(tester, removeChangeDate);
      await enterPickerDate(tester, DateTime(2026, 1, 1));
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        "From Jan 1, 2026. It stays on earlier years' maps with its entries "
        'and photos.',
      );
      expect(
        adviceOf(tester, 'remove-no-longer-there-advice'),
        '2 entries after Jan 1, 2026 name Feeder 4. They keep it.',
      );
      await tapInBox(tester, noLongerThere);
      expect(sheet, findsNothing);
      expect(
        mapTabSnack('Feeder 4 is off the map from Jan 1, 2026.'),
        findsOneWidget,
      );
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-01-01', null),
      ]);
      expect(r.drawn, isNot(contains(r.feeder4)), reason: "2026's map");

      await r.chooseYear(2025);
      await tester.pumpAndSettle();
      expect(r.drawn, contains(r.feeder4), reason: "2025's map");
      await openSheet(tester, r, r.feeder4);
      expect(inSheet(find.text('Removed Jan 1, 2026')), findsOneWidget);
      expect(itsBack, findsOneWidget);
      expect(enabled(tester, itsBack), isTrue);
    });

    testWidgets('QA S05-5 AC1, AC5, AC7 (round 13): on a 360 x 640 dp phone '
        'at 2.0x text, with a 60-character name, "Remove …?" and "Put … back '
        'on the map?" scroll, nothing overflows, and each button can be '
        'scrolled to and hit', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final r = await RemoveRanch.make();
      const name =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      expect(name.length, 60);
      for (final id in [r.feeder4, r.feeder9]) {
        await r.db.customStatement(
          'UPDATE map_features SET name = ? WHERE id = ?',
          [name, id],
        );
      }
      await r.chooseYear(2026);
      await r.open(tester);

      Future<void> reach(Finder finder, String label) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final target = finder.evaluate().single.renderObject!;
        final path = tester.hitTestOnBinding(tester.getCenter(finder)).path;
        expect(
          path.any((entry) => identical(entry.target, target)),
          isTrue,
          reason: label,
        );
      }

      await openRemove(tester, r, r.feeder4);
      expect(inBox('Remove $name?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await reach(noLongerThere, 'No longer there');
      await reach(removeChangeDate, 'Change date');
      await reach(removeDelete, 'Delete');
      await reach(boxButton('Cancel'), 'Cancel');
      await tester.tap(boxButton('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await openSheet(tester, r, r.feeder9);
      await tapInSheet(tester, itsBack);
      expect(inBox('Put $name back on the map?'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await reach(backChangeDate, 'Change date');
      await reach(boxButton('Cancel'), 'Cancel');
      await reach(putItBack, 'Put it back');
      await tester.tap(boxButton('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await r.rows(r.feeder9), hasLength(2));
    });

    // 2026-12-07 (main session, merging QA round 13 after S05-11): QA wrote
    // this "(as built, observation 60)" on `51eac7f`, where a 60-character
    // name overflowed `MapOverlays`' column by 4 dp. S05-11's room check in
    // `map_overlays.dart` (the Add button steps aside while a snack bar
    // leaves it too little room) fixed it, so the test now checks that
    // neither name overflows (T3).
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 66): the
    // ranch's clock is 15:00 local time on Dec 5, 2026 (`RemoveRanch`),
    // so today is Dec 5 in every zone; at 15:00 UTC it was Dec 6 east of
    // UTC+9. The assertions are as they were.
    testWidgets('QA S05-5 AC2 (round 13, observation 60): on a 360 x 640 dp '
        'phone at 2.0x text, "… is off the map from Dec 5, 2026." for a 50- '
        'or a 60-character name shows without the Map tab\'s overlays '
        'overflowing', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const long =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      for (final name in [long.substring(0, 50), long]) {
        final r = await RemoveRanch.make();
        await r.db.customStatement(
          'UPDATE map_features SET name = ? WHERE id = ?',
          [name, r.feeder4],
        );
        await r.open(tester);
        await openRemove(tester, r, r.feeder4);
        await tester.ensureVisible(noLongerThere);
        await tester.pumpAndSettle();
        await tester.tap(noLongerThere);
        await tester.pumpAndSettle();
        expect(
          mapTabSnack('$name is off the map from Dec 5, 2026.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: name);
        await tester.pumpWidget(const SizedBox());
        await r.db.close();
      }
    });
  });

  // QA S05-11 (round 14): observation 60's fix on the Map tab, S05-11's
  // room check in `map_overlays.dart`.
  group('QA S05-11 (round 14): observation 60 on today\'s map', () {
    /// Today as the app reads it, in the zone the test runs in. Changed on
    /// 2026-12-07 by S05-28: the shared helper (`test_dates.dart`) replaces
    /// this group's copy, and the ranch's clock is 15:00 local time on Dec
    /// 5, 2026, so it is Dec 5 in every zone.
    String localToday(RemoveRanch r) => localDateText(r.map.app.now);

    testWidgets('QA S05-11 (round 14, observation 60): on a 360 x 640 dp '
        'phone at 2.0x text, while "… is off the map from …" for '
        'a 60-character name shows, "Add" steps aside and nothing '
        'overflows; once the message goes, "Add" is back and it and the '
        'map\'s buttons are where they were before it', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      final r = await RemoveRanch.make();
      await r.db.customStatement(
        'UPDATE map_features SET name = ? WHERE id = ?',
        [name, r.feeder4],
      );
      await r.open(tester);
      final add = find.widgetWithText(FloatingActionButton, addLabel);
      final locate = find.byTooltip('Go to my location');
      expect(add, findsOneWidget);
      expect(locate, findsOneWidget);
      final addBefore = tester.getRect(add);
      final locateBefore = tester.getRect(locate);

      await openRemove(tester, r, r.feeder4);
      await tester.ensureVisible(noLongerThere);
      await tester.pumpAndSettle();
      await tester.tap(noLongerThere);
      await tester.pumpAndSettle();
      expect(
        mapTabSnack('$name is off the map from ${localToday(r)}.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      expect(add, findsNothing, reason: 'it steps aside');
      expect(locate, findsOneWidget);

      // The message's 4 seconds, and its exit.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(
        mapTabSnack('$name is off the map from ${localToday(r)}.'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      expect(add, findsOneWidget, reason: 'back once the message goes');
      expect(tester.getRect(add), addBefore);
      expect(tester.getRect(locate), locateBefore);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Add to the map'), findsOneWidget);
    });

    testWidgets('QA S05-11 (round 14, observation 60): at 1.0x text, a '
        'short message leaves "Add" where it is: it and the map\'s buttons '
        'are lifted together and come back to where they were', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final r = await RemoveRanch.make();
      await r.open(tester);
      final add = find.widgetWithText(FloatingActionButton, addLabel);
      final locate = find.byTooltip('Go to my location');
      final addBefore = tester.getRect(add);
      final locateBefore = tester.getRect(locate);

      await openRemove(tester, r, r.feeder4);
      await tester.ensureVisible(noLongerThere);
      await tester.pumpAndSettle();
      await tester.tap(noLongerThere);
      await tester.pumpAndSettle();
      expect(
        mapTabSnack('Feeder 4 is off the map from ${localToday(r)}.'),
        findsOneWidget,
      );
      expect(add, findsOneWidget, reason: 'room for it');
      final lift = addBefore.top - tester.getRect(add).top;
      expect(lift, greaterThan(0));
      expect(tester.getRect(add), addBefore.shift(Offset(0, -lift)));
      expect(tester.getRect(locate), locateBefore.shift(Offset(0, -lift)));

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.getRect(add), addBefore);
      expect(tester.getRect(locate), locateBefore);
      expect(tester.takeException(), isNull);
    });
  });

  // QA Sprint 5 round 15 (2026-12-07): S05-14 at the year's end, for an
  // area, and for a place with a first day of its own.
  group('QA S05-14 (round 15)', () {
    /// Today as the app reads it, in the zone the test runs in.
    DateTime todayOf(RemoveRanch r) {
      final local = r.map.app.now.toLocal();
      return DateTime(local.year, local.month, local.day);
    }

    /// A square area with its corner at [lat], -98.
    AreaGeometry square(double lat) => AreaGeometry.ring([
      gp(lat, -98.00),
      gp(lat, -97.99),
      gp(lat + 0.01, -97.99),
      gp(lat + 0.01, -98.00),
    ]);

    /// Adds [name], an area from the beginning, changed on [changedOn].
    Future<String> addPlot(RemoveRanch r, String name, String changedOn) async {
      final stored = await r.map.features.addPlaced(
        r.home.id,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: name,
          geometry: toGeoJson(square(30.00)),
          activity: Activity.supplementalFood,
        ),
      );
      await r.map.rawPlacement(
        'plot-$name',
        r.home.id,
        stored.id,
        from: changedOn,
        shape: toGeoJson(square(30.05)),
        createdAt: '2026-05-02T15:00:00.000Z',
      );
      await r.map.features.deriveGeometry(stored.id);
      return stored.id;
    }

    testWidgets('QA S05-14 AC1, AC2, AC8 (round 15, the year\'s end): on '
        'Jan 1, 2027 the 2026 map is a past year. "Change the 2026 map?" '
        'offers "It wasn\'t there yet" on Jan 1, 2027 alone and "No longer '
        'there" from Jan 1, 2026; saved, "It wasn\'t there yet" takes Feeder '
        '1 off 2026\'s map and leaves it on today\'s', (tester) async {
      final r = await RemoveRanch.make(past: true);
      // Noon on Jan 1, 2027 in the zone the test runs in.
      r.map.app.now = DateTime(2027, 1, 1, 12).toUtc();
      await r.chooseYear(2026);
      await r.open(tester);
      expect(find.text('Showing the 2026 map'), findsOneWidget);
      await openRemove(tester, r, r.feeder1);

      expect(inBox('Change the 2026 map?'), findsOneWidget);
      expect(
        textOf(tester, 'remove-not-there-yet-line'),
        'It was put in on Jan 1, 2027.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-sentence'),
        'It comes off the 2026 map and earlier ones. From Jan 1, 2027 '
        'nothing changes.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-maps'),
        'Maps that change: 2026 and earlier.',
      );
      expect(
        adviceOf(tester, 'remove-not-there-yet-advice'),
        '2 entries before Jan 1, 2027 name Feeder 1. They keep it.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        'It was taken down on Jan 1, 2026.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-sentence'),
        "It comes off the 2026 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: 2026 to 2027, and today's.",
      );

      // "It wasn't there yet" has one day left: today.
      await tapInBox(tester, notThereYetChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2027));
      expect(picker.lastDate, DateTime(2027));
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      await tapInBox(tester, notThereYet);
      expect(await r.rows(r.feeder1), [
        ('2027-01-01', point(pastAt['Feeder 1']!)),
      ]);
      expect(
        mapTabSnack('Feeder 1 is on the map from Jan 1, 2027.'),
        findsOneWidget,
      );
      expect(r.drawn, isNot(contains(r.feeder1)), reason: '2026');
      expect(await r.storedYear(), 2026, reason: 'the view stays');
      for (final year in [2027, null]) {
        await r.chooseYear(year);
        await tester.pumpAndSettle();
        expect(r.drawn, contains(r.feeder1), reason: '${year ?? 'today'}');
      }
    });

    testWidgets('QA S05-14 AC1 (round 15): a place with a first day of its '
        'own (Feeder 4, from Mar 1, 2025) on the 2025 map: "It wasn\'t there '
        'yet" changes the 2025 map only; "No longer there" starts the day '
        'after the place began, which keeps it on 2025\'s map, so its line '
        'names 2026 (AC8)', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2025);
      await r.open(tester);
      await openRemove(tester, r, r.feeder4);
      expect(inBox('Change the 2025 map?'), findsOneWidget);
      expect(
        textOf(tester, 'remove-not-there-yet-sentence'),
        'It comes off the 2025 map and earlier ones. From Jan 1, 2026 '
        'nothing changes.',
      );
      expect(
        textOf(tester, 'remove-not-there-yet-maps'),
        'Maps that change: 2025.',
      );
      expect(
        adviceOf(tester, 'remove-not-there-yet-advice'),
        '1 entry before Jan 1, 2026 names Feeder 4. The entry keeps it.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-line'),
        'It was taken down on Mar 2, 2025.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-sentence'),
        "It comes off the 2026 map and every later one, today's included. "
        'Earlier maps keep it.',
      );
      expect(
        textOf(tester, 'remove-no-longer-there-maps'),
        "Maps that change: 2026, and today's.",
      );

      await tapInBox(tester, notThereYetChangeDate);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2026));
      expect(picker.lastDate, todayOf(r));
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      await tapInBox(tester, notThereYet);
      expect(await r.rows(r.feeder4), [('2026-01-01', point(feederAt))]);
      expect(
        mapTabSnack('Feeder 4 is on the map from Jan 1, 2026.'),
        findsOneWidget,
      );
      expect(r.drawn, isNot(contains(r.feeder4)), reason: '2025');
      await r.chooseYear(2026);
      await tester.pumpAndSettle();
      expect(r.drawn, contains(r.feeder4), reason: '2026');
      // Its entries and its photo are kept.
      for (final entry in r.entries) {
        expect(await r.map.linked(entry.id), {r.feeder4});
      }
      expect(await r.photoRows(r.feeder4), hasLength(1));
    });

    testWidgets('QA S05-14 AC1 (round 15): for an area the lines say '
        '"changed": one changed on Jan 1, 2024 has S05-10 AC12\'s line, one '
        'changed on Mar 3, 2024 has "… so it was still there after 2023.", '
        'each followed once by "To change that, use "Where it\'s been"."', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      final jan = await addPlot(r, 'Food plot 1', '2024-01-01');
      final march = await addPlot(r, 'Food plot 2', '2024-03-03');
      await r.chooseYear(2023);
      await r.open(tester);

      await openRemove(tester, r, jan);
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(notThereYet, findsNothing);
      expect(noLongerThere, findsNothing);
      expect(whyNotLines(tester), [
        'Food plot 1 changed on Jan 1, 2024, so 2023 was its last year with '
            'this shape.',
        'To change that, use "Where it\'s been".',
      ]);
      await tapInBox(tester, boxButton('Cancel'));
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await openRemove(tester, r, march);
      expect(notThereYet, findsOneWidget);
      expect(
        textOf(tester, 'remove-not-there-yet-maps'),
        'Maps that change: 2023 and earlier.',
      );
      expect(noLongerThere, findsNothing);
      expect(whyNotLines(tester), [
        'Food plot 2 changed on Mar 3, 2024, so it was still there after '
            '2023.',
        'To change that, use "Where it\'s been".',
      ]);
      await tapInBox(tester, notThereYet);
      // The place shown takes the date; the later shape is untouched.
      expect(await r.rows(march), [
        ('2024-01-01', toGeoJson(square(30.00))),
        ('2024-03-03', toGeoJson(square(30.05))),
      ]);
      expect(
        mapTabSnack('Food plot 2 is on the map from Jan 1, 2024.'),
        findsOneWidget,
      );
    });
  });
}
