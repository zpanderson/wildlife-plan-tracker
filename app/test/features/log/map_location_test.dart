// S03-10 AC8 to AC10: "Location on map" on the entry form and the Entry
// screen, and "Choose locations on the map".
// S05-7 AC1 to AC3 and AC6: the same, by the entry's start date: the link
// carries it, the picker groups by it, and the advice names what wasn't on
// the map that day (with `YearRanch`, today Nov 28, 2026: Feeder 1 moved on
// Jun 14, 2024, Feeder 2 taken down on Mar 1, 2024, Feeder 3 put in on May
// 1, 2025, Feeder 4 taken down on Apr 1, 2026). S05-27 AC2: an entry dated
// after this phone's today opens as a link with no date.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/change_recorder.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';
import 'package:wildlife_plan_tracker/core/domain/map/symbol_library.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/map/feature_badge.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/log/map_location_picker.dart';

import '../../support/feature_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';
import '../../support/year_map_helpers.dart';

Finder get locationField => find.byKey(const ValueKey('location-on-map'));

Finder fieldText(String text) =>
    find.descendant(of: locationField, matching: find.text(text));

Finder pickerRow(String id) => find.byKey(ValueKey('picker-feature-$id'));

/// Scrolls the form to "Location on map" and taps it.
Future<void> openPicker(WidgetTester tester) async {
  await tester.ensureVisible(locationField);
  await tester.pumpAndSettle();
  await tester.tap(locationField);
  await tester.pumpAndSettle();
}

Future<void> tapDone(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, LocationOnMapTexts.done));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

bool checked(WidgetTester tester, String id) =>
    tester.widget<CheckboxListTile>(pickerRow(id)).value!;

/// The Entry screen's "Location on map" line.
Finder get entryLocation => find.byKey(const ValueKey('entry-location-on-map'));

/// The visit card of the map on a date (S05-12 AC3).
Finder get visitCard => find.byKey(const ValueKey('map-visit-card'));

/// The feature sheet's name.
String sheetName(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('feature-sheet-name'))).data!;

/// The feature sheet's "It wasn't on the map on …" line (S05-12 AC2).
Finder get notThereLine =>
    find.byKey(const ValueKey('feature-sheet-not-there'));

/// "Feeder 4 wasn't on the map on Mar 3, 2021. The entry keeps it."
String notThereAdvice(String name, String date) =>
    "$name wasn't on the map on $date. The entry keeps it.";

/// The picker's group header [title], keyed by [key].
Finder pickerGroup(String key) => find.byKey(ValueKey('picker-group-$key'));

/// The ids of the picker's rows between group [key]'s header and the next
/// header, top to bottom.
List<String> rowsUnder(WidgetTester tester, String key, Iterable<String> ids) {
  if (pickerGroup(key).evaluate().isEmpty) return const [];
  final top = tester.getTopLeft(pickerGroup(key)).dy;
  final headers = [
    for (final other in ['under', 'other', 'not-there', 'deleted'])
      if (other != key && pickerGroup(other).evaluate().isNotEmpty)
        tester.getTopLeft(pickerGroup(other)).dy,
  ].where((dy) => dy > top);
  final bottom = headers.isEmpty
      ? double.infinity
      : headers.reduce((a, b) => a < b ? a : b);
  final rows =
      [
          for (final id in ids)
            if (pickerRow(id).evaluate().isNotEmpty)
              (id: id, dy: tester.getTopLeft(pickerRow(id)).dy),
        ].where((r) => r.dy > top && r.dy < bottom).toList()
        ..sort((a, b) => a.dy.compareTo(b.dy));
  return [for (final r in rows) r.id];
}

/// Picks [day] in the form's date picker for "Date", moving [months]
/// months first (negative goes back).
Future<void> pickStartDay(
  WidgetTester tester,
  int day, {
  int months = 0,
}) async {
  Finder inPicker(Finder finder) =>
      find.descendant(of: find.byType(DatePickerDialog), matching: finder);
  await tapVisible(tester, find.byKey(const ValueKey('date-Date')));
  for (var i = 0; i < months.abs(); i++) {
    await tester.tap(
      inPicker(find.byTooltip(months < 0 ? 'Previous month' : 'Next month')),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(inPicker(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(inPicker(find.text('OK')));
  await tester.pumpAndSettle();
}

/// The ranch's only planned practice, "Fill feeders".
Future<String> fillFeedersKey(YearRanch ranch) async =>
    (await ranch.map.db.select(ranch.map.db.plannedPractices).get())
        .first
        .practiceKey;

/// An entry of the ranch on [date] under Supplemental food, naming [ids].
Future<LogEntry> entryNaming(
  YearRanch ranch,
  DateTime date,
  List<String> ids,
) async {
  final entry = await ranch.map.app.logWork(
    propertyId: ranch.property.id,
    activity: Activity.supplementalFood,
    date: date,
    description: 'Filled the feeders',
  );
  await ranch.map.links.setFeatures(entry.id, ids);
  return entry;
}

/// Opens the Entry screen of [entry] over the Map tab and taps its
/// "Location on map".
Future<void> tapEntryLocation(WidgetTester tester, LogEntry entry) async {
  await pushTo(tester, AppRoutes.entry(entry.id));
  await tapVisible(tester, entryLocation);
}

/// "Home Ranch", current, with a plan from 2025 of feeders (Supplemental
/// food) and brush (Habitat control).
Future<(FeatureTestApp, Property, List<PlannedPractice>)> ranch() async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  final (_, practices) = await map.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [
      // S12-2: counted each time, so no places give its amount and the form
      // keeps "Location on map".
      practiceFields(
        'Fill feeders',
        Activity.supplementalFood,
        unit: PracticeUnit.each,
      ),
      practiceFields('Brush management', Activity.habitatControl),
    ],
  );
  return (map, property, practices);
}

void main() {
  group('S03-10 AC8: "Location on map" when logging', () {
    testWidgets('S03-10 AC8: the field reads "None"; the picker lists the '
        "entry's activity first, then \"Other features\", each sorted by name "
        'ignoring case, each a checkbox with its icon and color; deleted '
        'features aren\'t listed', (tester) async {
      final (map, property, practices) = await ranch();
      final f2 = await map.feeder(property.id, 'feeder 2');
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final gate = await map.add(
        property.id,
        'Gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final plot = await map.add(
        property.id,
        'Big plot',
        rectangle,
        type: MapFeatureType.brushTreatment,
        activity: Activity.habitatControl,
      );
      final gone = await map.feeder(property.id, 'Feeder 0');
      await map.features.softDelete(gone.id);
      final other = await map.app.addProperty('Other Ranch');
      final theirs = await map.feeder(other.id, 'Their feeder');
      await map.pump(tester);

      await pushTo(tester, AppRoutes.logPractice(practices.first.practiceKey));
      await tester.ensureVisible(locationField);
      expect(fieldText(LocationOnMapTexts.field), findsOneWidget);
      expect(fieldText('None'), findsOneWidget);

      await openPicker(tester);
      expect(appBarText('Choose locations on the map'), findsOneWidget);
      final headers = [
        find.text('Supplemental food'),
        find.text('Other features'),
      ];
      for (final header in headers) {
        expect(header, findsOneWidget);
      }
      final order = [f1.id, f2.id, plot.id, gate.id];
      final tops = [
        for (final id in order) tester.getTopLeft(pickerRow(id)).dy,
      ];
      expect([...tops]..sort(), tops);
      expect(
        tester.getTopLeft(headers[0]).dy,
        lessThan(tester.getTopLeft(pickerRow(f1.id)).dy),
      );
      expect(
        tester.getTopLeft(headers[1]).dy,
        lessThan(tester.getTopLeft(pickerRow(plot.id)).dy),
      );
      expect(
        tester.getTopLeft(headers[1]).dy,
        greaterThan(tester.getTopLeft(pickerRow(f2.id)).dy),
      );
      expect(pickerRow(gone.id), findsNothing);
      expect(pickerRow(theirs.id), findsNothing);
      expect(find.text('Deleted'), findsNothing);
      for (final id in order) {
        expect(checked(tester, id), isFalse);
      }
      final gateBadge = tester.widget<FeatureBadge>(
        find.descendant(
          of: pickerRow(gate.id),
          matching: find.byType(FeatureBadge),
        ),
      );
      // S04-6 AC6: the badge draws the picture of the feature's symbol.
      expect(gateBadge.picture, defaultPictureOf(MapSymbol.gate));
      expect(gateBadge.activity, isNull);
      final plotBadge = tester.widget<FeatureBadge>(
        find.descendant(
          of: pickerRow(plot.id),
          matching: find.byType(FeatureBadge),
        ),
      );
      expect(plotBadge.picture, defaultPictureOf(MapSymbol.brushTreatment));
      expect(plotBadge.activity, Activity.habitatControl);
    });

    testWidgets('S03-10 AC8: "Done" returns the choice; Save writes the '
        'entry and its links', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f2 = await map.feeder(property.id, 'Feeder 2');
      final f3 = await map.feeder(property.id, 'Feeder 3');
      await map.pump(tester);

      await pushTo(tester, AppRoutes.logPractice(practices.first.practiceKey));
      await openPicker(tester);
      await tester.tap(pickerRow(f2.id));
      await tester.tap(pickerRow(f1.id));
      await tester.pump();
      expect(checked(tester, f1.id), isTrue);
      await tapDone(tester);
      expect(fieldText('Feeder 1 and Feeder 2'), findsOneWidget);

      await openPicker(tester);
      expect(checked(tester, f1.id), isTrue);
      expect(checked(tester, f2.id), isTrue);
      await tester.tap(pickerRow(f3.id));
      await tapDone(tester);
      expect(fieldText('Feeder 1, Feeder 2 and 1 more'), findsOneWidget);
      // Nothing is written before Save.
      expect(await map.db.select(map.db.entryFeatures).get(), isEmpty);

      await save(tester);
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(await map.linked(entry.id), {f1.id, f2.id, f3.id});
    });

    testWidgets('S03-10 AC8: "Clear all" unchecks everything; leaving '
        'without "Done" keeps the earlier choice', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f2 = await map.feeder(property.id, 'Feeder 2');
      await map.pump(tester);

      await pushTo(
        tester,
        AppRoutes.logPractice(practices.first.practiceKey, mapFeatureId: f1.id),
      );
      await tester.ensureVisible(locationField);
      expect(fieldText('Feeder 1'), findsOneWidget);

      await openPicker(tester);
      await tester.tap(pickerRow(f2.id));
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Clear all'));
      await tester.pump();
      expect(checked(tester, f1.id), isFalse);
      expect(checked(tester, f2.id), isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(fieldText('Feeder 1'), findsOneWidget);

      await openPicker(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Clear all'));
      await tapDone(tester);
      expect(fieldText('None'), findsOneWidget);
      await save(tester);
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(await map.linked(entry.id), isEmpty);
    });

    testWidgets("S03-10 AC8: unplanned work's picker follows the form's "
        'activity', (tester) async {
      final (map, property, _) = await ranch();
      final feeder = await map.feeder(property.id, 'Feeder 1');
      final plot = await map.add(
        property.id,
        'Big plot',
        rectangle,
        type: MapFeatureType.brushTreatment,
        activity: Activity.habitatControl,
      );
      await map.pump(tester);

      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.habitatControl));
      await openPicker(tester);
      expect(
        tester.getTopLeft(pickerRow(plot.id)).dy,
        lessThan(tester.getTopLeft(pickerRow(feeder.id)).dy),
      );
      expect(find.text('Habitat control'), findsOneWidget);
    });

    testWidgets('S03-10 AC8: a feature id that isn\'t one of the property\'s '
        'is never written (Q110)', (tester) async {
      final (map, property, practices) = await ranch();
      final other = await map.app.addProperty('Other Ranch');
      final theirs = await map.feeder(other.id, 'Their feeder');
      await map.pump(tester);

      await pushTo(
        tester,
        AppRoutes.logPractice(
          practices.first.practiceKey,
          mapFeatureId: theirs.id,
        ),
      );
      await tester.ensureVisible(locationField);
      expect(fieldText('None'), findsOneWidget);
      await save(tester);
      final entry = (await map.db.select(map.db.logEntries).get()).single;
      expect(await map.linked(entry.id), isEmpty);
      expect(entry.propertyId, property.id);
    });
  });

  group('S03-10 AC8: "Location on map" when editing (S02-14 AC3)', () {
    testWidgets('S03-10 AC8: a deleted linked feature is listed last under '
        '"Deleted" as "Feeder 4 (deleted)", checked; unchecking it removes '
        'the link on Save, which is recorded and keeps the entry\'s '
        'updated_at', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f4 = await map.feeder(property.id, 'Feeder 4');
      final gate = await map.add(
        property.id,
        'Gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [f1.id, f4.id]);
      await map.features.softDelete(f4.id);
      map.app.now = map.app.now.add(const Duration(hours: 1));
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await tester.ensureVisible(locationField);
      expect(fieldText('Feeder 1 and Feeder 4 (deleted)'), findsOneWidget);

      await openPicker(tester);
      expect(find.text('Deleted'), findsOneWidget);
      expect(find.text('Feeder 4 (deleted)'), findsOneWidget);
      expect(checked(tester, f4.id), isTrue);
      expect(checked(tester, f1.id), isTrue);
      expect(checked(tester, gate.id), isFalse);
      expect(
        tester.getTopLeft(pickerRow(f4.id)).dy,
        greaterThan(tester.getTopLeft(pickerRow(gate.id)).dy),
      );
      await tester.tap(pickerRow(f4.id));
      await tester.pump();
      // Unchecked, it stays listed until "Done".
      expect(pickerRow(f4.id), findsOneWidget);
      expect(checked(tester, f4.id), isFalse);
      await tapDone(tester);
      expect(fieldText('Feeder 1'), findsOneWidget);

      await save(tester);
      expect(find.text(EntryTexts.updated), findsOneWidget);
      expect(await map.linked(entry.id), {f1.id});
      final stored = (await map.db.select(map.db.logEntries).get()).single;
      expect(stored.updatedAt, entry.updatedAt);
      final changes = await ChangeRecorder(map.db).changesFor(
        'entry_features',
        EntryFeatureRepository.linkId(entry.id, f4.id),
      );
      expect(changes.last.field, 'deleted_at');
      expect(changes.last.newValue, isNotNull);
      expect(find.text('Location on map: Feeder 1'), findsOneWidget);
    });

    testWidgets('S03-10 AC8: an unchanged edit still says nothing (S02-14 '
        'AC5), and linking a feature alone is "Entry updated"', (tester) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.pump(tester);

      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await save(tester);
      expect(find.text(EntryTexts.updated), findsNothing);

      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await openPicker(tester);
      await tester.tap(pickerRow(f1.id));
      await tapDone(tester);
      await save(tester);
      expect(find.text(EntryTexts.updated), findsOneWidget);
      expect(await map.linked(entry.id), {f1.id});
      final stored = (await map.db.select(map.db.logEntries).get()).single;
      expect(stored.updatedAt, entry.updatedAt);
    });
  });

  group('S03-10 AC9: the Entry screen', () {
    testWidgets('S03-10 AC9: an entry with no features shows no "Location on '
        'map"', (tester) async {
      final (map, property, practices) = await ranch();
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.textContaining('Location on map'), findsNothing);
    });

    testWidgets('S03-10 AC9: two features read "Feeder 1 and Feeder 2"', (
      tester,
    ) async {
      final (map, property, practices) = await ranch();
      final f1 = await map.feeder(property.id, 'Feeder 1');
      final f2 = await map.feeder(property.id, 'Feeder 2');
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practices.first,
        date: DateTime.utc(2026, 7, 1),
      );
      await map.links.setFeatures(entry.id, [f2.id, f1.id]);
      await map.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(
        find.text('Location on map: Feeder 1 and Feeder 2'),
        findsOneWidget,
      );
    });
  });

  group('S03-10 AC10: accessibility', () {
    for (final brightness in Brightness.values) {
      testWidgets('S03-10 AC10: the location picker with sample data passes '
          'the guidelines (${brightness.name})', (tester) async {
        final semantics = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final (map, property, practices) = await ranch();
        final features = [
          await map.feeder(property.id, 'Feeder 1'),
          await map.feeder(property.id, 'Feeder 2'),
          await map.add(
            property.id,
            'Gate',
            PointGeometry(gp(30.75, -98.67)),
            type: MapFeatureType.gate,
          ),
          await map.add(
            property.id,
            'Big plot',
            rectangle,
            type: MapFeatureType.brushTreatment,
            activity: Activity.habitatControl,
          ),
          await map.add(
            property.id,
            'Spotlight route',
            route,
            activity: Activity.census,
          ),
        ];
        final gone = await map.feeder(property.id, 'Feeder 4');
        final entry = await map.app.logWork(
          propertyId: property.id,
          practice: practices.first,
          date: DateTime.utc(2026, 7, 1),
        );
        await map.links.setFeatures(entry.id, [features.first.id, gone.id]);
        await map.features.softDelete(gone.id);
        await map.pump(tester);

        await pushTo(tester, AppRoutes.editEntry(entry.id));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await openPicker(tester);
        expect(find.text('Feeder 4 (deleted)'), findsOneWidget);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });

  group("S05-7 AC1: the Entry screen's link carries the entry's start "
      'date', () {
    testWidgets('S05-7 AC1: an entry from before a move opens the map on its '
        'date, the feature at its old place with its sheet open', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      // YearRanch's entry: Jul 1, 2023, naming Feeder 1.
      final entry =
          (await ranch.map.db.select(ranch.map.db.logEntries).get()).single;
      await ranch.open(tester);
      await tapEntryLocation(tester, entry);

      expect(visitCard, findsOneWidget);
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Jul 1, 2023'),
        ),
        findsOneWidget,
      );
      expect(ranch.pointOf(ranch.f1), feeder1Before);
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(feeder1Before, pointZoom),
      );
      expect(sheetName(tester), 'Feeder 1');
      expect(notThereLine, findsNothing);
    });

    testWidgets('S05-7 AC1: an entry from after the move opens the map as '
        "today: the place today's map has, with no visit", (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2025, 1, 5), [
        ranch.f1,
      ]);
      await ranch.open(tester);
      await tapEntryLocation(tester, entry);

      expect(visitCard, findsNothing);
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(feeder1After, pointZoom),
      );
      expect(sheetName(tester), 'Feeder 1');
    });

    testWidgets('S05-7 AC1 (QA observation 40): with 2023 chosen in '
        '"Filters", an entry naming a feature the 2023 map hasn\'t opens a '
        'visit to its date, never the 2023 map without it', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2025, 7, 1), [
        ranch.f3,
      ]);
      await ranch.saveFilter(MapFilter(year: 2023, onlyWithWork: false));
      await ranch.open(tester);
      expect(ranch.drawn.contains(ranch.f3), isFalse);
      await tapEntryLocation(tester, entry);

      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Jul 1, 2025'),
        ),
        findsOneWidget,
      );
      expect(yearCard, findsNothing);
      expect(ranch.drawn, contains(ranch.f3));
      expect(sheetName(tester), 'Feeder 3');
      expect(inFeatureSheet(find.text('Show')), findsNothing);
      expect((await ranch.storedFilter()).year, 2023);
    });

    testWidgets('S05-7 AC1: "Places on the map" opens the feature chosen on '
        "the entry's date", (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2023, 7, 1), [
        ranch.f1,
        ranch.f2,
      ]);
      await ranch.open(tester);
      await tapEntryLocation(tester, entry);
      expect(find.text(LocationOnMapTexts.placesTitle), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('place-${ranch.f2}')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Jul 1, 2023'),
        ),
        findsOneWidget,
      );
      // Jul 1, 2023: Feeder 2 not yet taken down, Feeder 3 not yet put in.
      expect(ranch.drawn, {ranch.f1, ranch.f2, ranch.f4});
      expect(sheetName(tester), 'Feeder 2');
      expect(notThereLine, findsNothing);
    });
  });

  group('S05-7 AC2: the picker groups by the entry\'s date', () {
    testWidgets('S05-7 AC2: the features there on the date first, the others '
        'under "Not there on that date", still choosable; changing the date '
        'regroups them, and a chosen feature stays listed and checked', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final gate = await ranch.map.add(
        ranch.property.id,
        'Gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final all = [ranch.f1, ranch.f2, ranch.f3, ranch.f4, gate.id];
      await ranch.open(tester);
      // A new entry: today, Nov 28, 2026.
      await pushTo(tester, AppRoutes.logPractice(await fillFeedersKey(ranch)));
      await openPicker(tester);
      expect(find.text(LocationOnMapTexts.notThere), findsOneWidget);
      expect(rowsUnder(tester, 'under', all), [ranch.f1, ranch.f3]);
      expect(rowsUnder(tester, 'other', all), [gate.id]);
      expect(rowsUnder(tester, 'not-there', all), [ranch.f2, ranch.f4]);
      expect(
        tester.getTopLeft(pickerGroup('not-there')).dy,
        greaterThan(tester.getTopLeft(pickerRow(gate.id)).dy),
      );
      // Still choosable.
      await tester.tap(pickerRow(ranch.f4));
      await tester.pump();
      expect(checked(tester, ranch.f4), isTrue);
      await tapDone(tester);
      expect(fieldText('Feeder 4'), findsOneWidget);

      // Mar 15, 2026: Feeder 4 was still there.
      await pickStartDay(tester, 15, months: -8);
      await openPicker(tester);
      expect(rowsUnder(tester, 'under', all), [ranch.f1, ranch.f3, ranch.f4]);
      expect(rowsUnder(tester, 'not-there', all), [ranch.f2]);
      expect(checked(tester, ranch.f4), isTrue);
      await tapDone(tester);

      // Mar 15, 2025: Feeder 3 wasn't put in yet; the chosen Feeder 4
      // stays listed.
      await pickStartDay(tester, 15, months: -12);
      await openPicker(tester);
      expect(rowsUnder(tester, 'under', all), [ranch.f1, ranch.f4]);
      expect(rowsUnder(tester, 'not-there', all), [ranch.f2, ranch.f3]);
      expect(checked(tester, ranch.f4), isTrue);
    });

    testWidgets('S05-7 AC2: with every feature there on the date, no "Not '
        'there on that date"', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.map.features.softDelete(ranch.f2);
      await ranch.map.features.softDelete(ranch.f3);
      // Jun 1, 2025: Feeder 1 and Feeder 4 were there.
      final entry = await entryNaming(ranch, DateTime.utc(2025, 6, 1), []);
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await openPicker(tester);
      expect(rowsUnder(tester, 'under', [ranch.f1, ranch.f4]), [
        ranch.f1,
        ranch.f4,
      ]);
      expect(find.text(LocationOnMapTexts.notThere), findsNothing);
      expect(pickerGroup('not-there'), findsNothing);
    });
  });

  group('S05-7 AC3: advice on an entry naming a feature for a date it '
      "wasn't there", () {
    testWidgets('S05-7 AC3: the Entry screen shows the advice, and the link '
        "opens the feature where it is now, as today, with \"It wasn't on "
        'the map on …" on its sheet', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2023, 7, 1), [
        ranch.f3,
      ]);
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(
        find.text(notThereAdvice('Feeder 3', 'Jul 1, 2023')),
        findsOneWidget,
      );
      await tapVisible(tester, entryLocation);

      expect(visitCard, findsNothing);
      expect(sheetName(tester), 'Feeder 3');
      expect(
        inFeatureSheet(find.text("It wasn't on the map on Jul 1, 2023.")),
        findsOneWidget,
      );
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(ranch.pointOf(ranch.f3)!, pointZoom),
      );
    });

    testWidgets('S05-7 AC3: a feature taken down before the entry: the advice, '
        'and a visit to the last day it stood, with the line', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2025, 1, 1), [
        ranch.f2,
      ]);
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(
        find.text(notThereAdvice('Feeder 2', 'Jan 1, 2025')),
        findsOneWidget,
      );
      await tapVisible(tester, entryLocation);

      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Feb 29, 2024'),
        ),
        findsOneWidget,
      );
      expect(sheetName(tester), 'Feeder 2');
      expect(
        inFeatureSheet(find.text("It wasn't on the map on Jan 1, 2025.")),
        findsOneWidget,
      );
    });

    testWidgets('S05-7 AC3: no advice for a feature there on the date; one '
        'for each that wasn\'t, by name', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2025, 1, 1), [
        ranch.f3,
        ranch.f1,
        ranch.f2,
      ]);
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      final advice = find.byKey(const ValueKey('entry-location-advice'));
      expect(
        tester
            .widgetList<Text>(
              find.descendant(of: advice, matching: find.byType(Text)),
            )
            .map((t) => t.data),
        [
          notThereAdvice('Feeder 2', 'Jan 1, 2025'),
          notThereAdvice('Feeder 3', 'Jan 1, 2025'),
        ],
      );
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 41): the form
    // opens on today, read from the clock in the zone the test runs in
    // (D2), where it was Nov 28, 2026, which is Nov 29 east of UTC+9. The
    // clock and the assertions are as they were.
    testWidgets('S05-7 AC3: the entry form shows the advice under "Location '
        'on map", following the date, and the entry saves with the feature', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.logPractice(await fillFeedersKey(ranch)));
      final advice = find.text(
        notThereAdvice('Feeder 4', localDateText(ranch.map.app.now)),
      );
      expect(advice, findsNothing);
      await openPicker(tester);
      await tester.tap(pickerRow(ranch.f4));
      await tapDone(tester);
      await tester.ensureVisible(locationField);
      expect(advice, findsOneWidget);
      expect(
        find.byKey(const ValueKey('location-on-map-advice')),
        findsOneWidget,
      );

      // Mar 15, 2026: it was there, and the advice goes.
      await pickStartDay(tester, 15, months: -8);
      expect(
        find.byKey(const ValueKey('location-on-map-advice')),
        findsNothing,
      );
      // Nov 15, 2026: back.
      await pickStartDay(tester, 15, months: 8);
      expect(
        find.text(notThereAdvice('Feeder 4', 'Nov 15, 2026')),
        findsOneWidget,
      );

      await save(tester);
      final entries = await ranch.map.db.select(ranch.map.db.logEntries).get();
      final saved = entries.singleWhere(
        (e) => e.startDate == DateTime.utc(2026, 11, 15),
      );
      expect(await ranch.map.linked(saved.id), {ranch.f4});
    });

    testWidgets('S05-7 AC3: editing an entry that names a feature not there '
        'shows the advice, and Save keeps the link', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2023, 7, 1), [
        ranch.f3,
      ]);
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await tester.ensureVisible(locationField);
      expect(
        find.text(notThereAdvice('Feeder 3', 'Jul 1, 2023')),
        findsOneWidget,
      );
      final notes = find.widgetWithText(TextFormField, 'Notes');
      await tester.ensureVisible(notes);
      await tester.enterText(notes, 'Checked the feeder');
      await save(tester);
      // Saved: the form closed, the notes stored, the link kept.
      expect(locationField, findsNothing);
      final stored = (await ranch.map.db.select(ranch.map.db.logEntries).get())
          .singleWhere((e) => e.id == entry.id);
      expect(stored.notes, 'Checked the feeder');
      expect(await ranch.map.linked(entry.id), {ranch.f3});
    });
  });

  group('S05-7 AC6: a deleted feature, or one with no rows, is one place '
      'from the beginning', () {
    testWidgets('S05-7 AC6: "Feeder 3 (deleted)" on an entry from before it '
        'was put in: no advice on the Entry screen or the form, and listed '
        'under "Deleted", never under "Not there on that date"', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2023, 7, 1), [
        ranch.f3,
      ]);
      await ranch.map.features.softDelete(ranch.f3);
      // Its rows back as live, as another phone could leave them: they
      // say it was put in on May 1, 2025.
      await ranch.map.db.customStatement(
        'UPDATE map_feature_placements SET deleted_at = NULL '
        'WHERE map_feature_id = ?',
        [ranch.f3],
      );
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.text('Location on map: Feeder 3 (deleted)'), findsOneWidget);
      expect(find.byKey(const ValueKey('entry-location-advice')), findsNothing);

      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await tester.ensureVisible(locationField);
      expect(
        find.byKey(const ValueKey('location-on-map-advice')),
        findsNothing,
      );
      await openPicker(tester);
      final all = [ranch.f1, ranch.f2, ranch.f3, ranch.f4];
      expect(rowsUnder(tester, 'deleted', all), [ranch.f3]);
      expect(rowsUnder(tester, 'not-there', all), isNot(contains(ranch.f3)));
    });

    testWidgets('S05-7 AC6: a live feature with no placement rows is there on '
        'any date: listed first, with no advice', (tester) async {
      final ranch = await YearRanch.make();
      final bare = await ranch.map.feeder(ranch.property.id, 'Feeder 9');
      await ranch.map.db.customStatement(
        'DELETE FROM map_feature_placements WHERE map_feature_id = ?',
        [bare.info.id],
      );
      final entry = await entryNaming(ranch, DateTime.utc(2019, 7, 1), [
        bare.info.id,
      ]);
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.text('Location on map: Feeder 9'), findsOneWidget);
      expect(find.byKey(const ValueKey('entry-location-advice')), findsNothing);
      await tester.tap(find.byTooltip(EntryTexts.editTooltip));
      await tester.pumpAndSettle();
      await openPicker(tester);
      expect(rowsUnder(tester, 'under', [bare.info.id]), [bare.info.id]);
      expect(rowsUnder(tester, 'not-there', [bare.info.id]), isEmpty);
    });
  });

  group('QA S05-7 (round 7)', () {
    testWidgets('QA S05-7 AC2 (round 7): the four groups top to bottom: the '
        'entry\'s activity, "Other features", "Not there on that date", '
        '"Deleted"; a named feature not there that day stays listed, and '
        'stays when unchecked until "Done"', (tester) async {
      final ranch = await YearRanch.make();
      final gate = await ranch.map.add(
        ranch.property.id,
        'Gate',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      // Nov 1, 2026: Feeder 2 and Feeder 4 had been taken down.
      final entry = await entryNaming(ranch, DateTime.utc(2026, 11, 1), [
        ranch.f2,
        ranch.f3,
      ]);
      await ranch.map.features.softDelete(ranch.f3);
      final all = [ranch.f1, ranch.f2, ranch.f3, ranch.f4, gate.id];
      await ranch.open(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await openPicker(tester);

      double top(String key) => tester.getTopLeft(pickerGroup(key)).dy;
      expect(top('under'), lessThan(top('other')));
      expect(top('other'), lessThan(top('not-there')));
      expect(top('not-there'), lessThan(top('deleted')));
      expect(rowsUnder(tester, 'under', all), [ranch.f1]);
      expect(rowsUnder(tester, 'other', all), [gate.id]);
      expect(rowsUnder(tester, 'not-there', all), [ranch.f2, ranch.f4]);
      expect(rowsUnder(tester, 'deleted', all), [ranch.f3]);
      expect(checked(tester, ranch.f2), isTrue);
      expect(checked(tester, ranch.f4), isFalse);

      await tester.tap(pickerRow(ranch.f2));
      await tester.pump();
      expect(checked(tester, ranch.f2), isFalse);
      expect(rowsUnder(tester, 'not-there', all), [ranch.f2, ranch.f4]);
      await tester.tap(pickerRow(ranch.f3));
      await tester.pump();
      expect(rowsUnder(tester, 'deleted', all), [ranch.f3]);
      await tapDone(tester);
      expect(fieldText('None'), findsOneWidget);
      // Nothing is written before Save (S03-10 AC8).
      expect(await ranch.map.linked(entry.id), {ranch.f2, ranch.f3});
    });

    testWidgets('QA S05-7 AC1 (round 7): the day before a move opens a visit '
        'to that day at the old place; the day of the move opens as today at '
        'the new place', (tester) async {
      final ranch = await YearRanch.make();
      final before = await entryNaming(ranch, DateTime.utc(2024, 6, 13), [
        ranch.f1,
      ]);
      final on = await entryNaming(ranch, DateTime.utc(2024, 6, 14), [
        ranch.f1,
      ]);
      await ranch.open(tester);
      await tapEntryLocation(tester, before);
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Jun 13, 2024'),
        ),
        findsOneWidget,
      );
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(feeder1Before, pointZoom),
      );
      expect(sheetName(tester), 'Feeder 1');
      await closeFeatureSheet(tester);

      await tapEntryLocation(tester, on);
      expect(visitCard, findsNothing);
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(feeder1After, pointZoom),
      );
      expect(sheetName(tester), 'Feeder 1');
      expect(notThereLine, findsNothing);
    });
  });

  // S05-27 AC2 (2026-12-07; QA observation 40, the second triage's
  // decision 7): replaces QA's "QA S05-7 AC1 (round 7, as built, observation
  // 40)" test (T3), which pinned the sheet over today's map without
  // Feeder 2, with the same arrangement: an entry dated Nov 30, 2026 naming
  // Feeder 2 (taken down on Mar 1, 2024), then the same entry dated Nov 28.
  group('S05-27 AC2: an entry dated after this phone\'s today', () {
    testWidgets('S05-27 AC2: an entry dated after this phone\'s today '
        '(synced or restored from a phone ahead of it) naming a feature '
        'taken down earlier opens a visit to the last day of its last place, '
        'with the card and its sheet, and no "It wasn\'t on the map" line '
        'and no "Show"; dated today, the same entry opens case (c) with the '
        'line', (tester) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2026, 11, 28), [
        ranch.f2,
      ]);
      // The clock is Nov 28, 2026, 15:00 UTC, which is Nov 28 or Nov 29
      // on the phone, by its zone: Nov 30 is after today in every zone
      // (QA observation 41).
      await ranch.map.db.customStatement(
        "UPDATE log_entries SET start_date = '2026-11-30', "
        "end_date = '2026-11-30' WHERE id = ?",
        [entry.id],
      );
      await ranch.open(tester);
      expect(ranch.drawn.contains(ranch.f2), isFalse);
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(
        find.text(notThereAdvice('Feeder 2', 'Nov 30, 2026')),
        findsOneWidget,
      );
      await tapVisible(tester, entryLocation);

      expect(sheetName(tester), 'Feeder 2');
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Feb 29, 2024'),
        ),
        findsOneWidget,
      );
      expect(ranch.drawn, contains(ranch.f2));
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(ranch.pointOf(ranch.f2)!, pointZoom),
      );
      expect(notThereLine, findsNothing);
      expect(inFeatureSheet(find.text('Show')), findsNothing);
      // Dated Nov 28 (today or yesterday), the same entry opens case (c):
      // a visit to the last day Feeder 2 stood, with the line.
      await closeFeatureSheet(tester);
      await ranch.map.db.customStatement(
        "UPDATE log_entries SET start_date = '2026-11-28', "
        "end_date = '2026-11-28' WHERE id = ?",
        [entry.id],
      );
      await tapEntryLocation(tester, entry);
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Feb 29, 2024'),
        ),
        findsOneWidget,
      );
      expect(
        inFeatureSheet(find.text("It wasn't on the map on Nov 28, 2026.")),
        findsOneWidget,
      );
    });

    testWidgets('S05-27 AC2: the same entry, dated after this phone\'s '
        'today, naming a feature on today\'s map opens today\'s map, as '
        'today: no visit, its sheet, the camera on it, no line', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      final entry = await entryNaming(ranch, DateTime.utc(2026, 11, 28), [
        ranch.f1,
      ]);
      // After today in every zone, as above (QA observation 41).
      await ranch.map.db.customStatement(
        "UPDATE log_entries SET start_date = '2026-11-30', "
        "end_date = '2026-11-30' WHERE id = ?",
        [entry.id],
      );
      await ranch.open(tester);
      await tapEntryLocation(tester, entry);

      expect(sheetName(tester), 'Feeder 1');
      expect(visitCard, findsNothing);
      expect(yearCard, findsNothing);
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(feeder1After, pointZoom),
      );
      expect(notThereLine, findsNothing);
    });
  });
}
