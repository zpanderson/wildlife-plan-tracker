// S05-6: "Where it's been" (AC1 to AC8; design 6.1 "Where it's been", 6.3,
// 6.10, 6.11): the list a feature's sheet opens, its rows' "Show", "Fix
// position", "Change date" and "Remove this change", and "Add an earlier
// place". With the fake surface and S05-14's ranch (`RemoveRanch.make(past:
// true)`): today is Dec 5, 2026 in CI's zones (read in the local zone
// where a test names today), and:
// - Feeder 1: one place, from the beginning;
// - Feeder 2: from the beginning, moved on Mar 3, 2024;
// - Feeder 6: from the beginning, taken down on Jun 2, 2023;
// - Feeder 9: from Mar 1, 2025, taken down on Jun 2, 2026;
// - Food plot 1 (added here, today): from the beginning, changed on Mar
//   3, 2024.
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/ids.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart'
    show addDays, workDateText;
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/widgets/change_date.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';
import 'package:wildlife_plan_tracker/features/map/places_sheet.dart';

import '../../support/feature_helpers.dart';
import '../../support/remove_ranch.dart';
import '../../support/system_bar_surfaces.dart' show barSurfaces;

/// Where a point is dragged.
final dragged = gp(30.780, -98.780);

/// A square area with its corner at [lat], -98.
AreaGeometry square(double lat) => AreaGeometry.ring([
  gp(lat, -98.00),
  gp(lat, -97.99),
  gp(lat + 0.01, -97.99),
  gp(lat + 0.01, -98.00),
]);

final plotA = square(30.00);
final plotB = square(30.05);

/// Where an area's third point is dragged.
GeoPoint thirdMoved(AreaGeometry area) {
  final corner = area.parts.first.outer[2];
  return gp(corner.latitude + 0.01, corner.longitude + 0.01);
}

AreaGeometry withThirdMoved(AreaGeometry area) =>
    AreaGeometry.ring([...area.parts.first.outer]..[2] = thirdMoved(area));

/// The ranch's row ids.
String first(String featureId) => firstPlacementId(featureId);
const feeder2Moved = 'p-Feeder 2-2024-03-03';
const feeder6Gone = 'p-Feeder 6-2023-06-02';

/// Today, as the app reads it: the clock's local calendar date.
DateTime todayOf(RemoveRanch r) {
  final local = r.map.app.now.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

/// Adds Food plot 1 (today): [plotA] from the beginning, [plotB] from Mar
/// 3, 2024.
Future<String> addFoodPlot(RemoveRanch r) async {
  final stored = await r.map.features.addPlaced(
    r.home.id,
    MapFeatureFields(
      type: MapFeatureType.foodPlot,
      name: 'Food plot 1',
      geometry: toGeoJson(plotA),
      activity: Activity.supplementalFood,
    ),
  );
  await r.map.rawPlacement(
    'plot-moved',
    r.home.id,
    stored.id,
    from: '2024-03-03',
    shape: toGeoJson(plotB),
    createdAt: '2026-05-02T15:00:00.000Z',
  );
  await r.map.features.deriveGeometry(stored.id);
  return stored.id;
}

Finder get sheet => find.byType(FeatureSheet);
Finder get list => find.byType(PlacesSheet);
Finder get box => find.byType(AlertDialog);
Finder inBox(String text) =>
    find.descendant(of: box, matching: find.text(text));
Finder get visitCard => find.byKey(const ValueKey('map-visit-card'));
Finder get yearCard => find.byKey(const ValueKey('map-year-card'));
Finder get editBar => find.byKey(const ValueKey('shape-edit-bar'));
Finder get whereItsBeen =>
    find.byKey(const ValueKey('feature-sheet-where-its-been'));
Finder get addEarlier => find.byKey(const ValueKey('places-add-earlier'));
Finder rowLine(String id) => find.byKey(ValueKey('place-line-$id'));
Finder showButton(String id) => find.byKey(ValueKey('place-show-$id'));
Finder fixButton(String id) => find.byKey(ValueKey('place-fix-$id'));
Finder changeDate(String id) => find.byKey(ValueKey('place-change-date-$id'));
Finder removeChange(String id) => find.byKey(ValueKey('place-remove-$id'));

/// The list's rows' lines, top to bottom.
List<String> lines(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: list,
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Text &&
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('place-line-'),
            ),
          )
          .evaluate())
    (element.widget as Text).data!,
];

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

/// A message in the Map tab's own Scaffold.
Finder mapTabSnack(String text) => find.descendant(
  of: find.descendant(
    of: find.byType(MapScreen),
    matching: find.byType(SnackBar),
  ),
  matching: find.text(text),
);

/// A message over the list (S04-34 AC7).
Finder listSnack(String text) => find.descendant(
  of: find.descendant(of: list, matching: find.byType(SnackBar)),
  matching: find.text(text),
);

/// Every snack bar's text showing.
List<String> snacks(WidgetTester tester) => [
  for (final bar in tester.widgetList<SnackBar>(find.byType(SnackBar)))
    (bar.content as Text).data!,
];

/// Opens feature [id]'s sheet, then "Where it's been".
Future<void> openPlaces(WidgetTester tester, RemoveRanch r, String id) async {
  r.map.surface.tapFeature(id);
  await tester.pumpAndSettle();
  expect(sheet, findsOneWidget);
  await showWhereItsBeen(tester);
  await tester.tap(whereItsBeen);
  await tester.pumpAndSettle();
  expect(list, findsOneWidget);
  await expandList(tester);
}

/// Scrolls the open feature sheet's "Where it's been" into view.
Future<void> showWhereItsBeen(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    whereItsBeen,
    100,
    scrollable: find
        .descendant(of: sheet, matching: find.byType(Scrollable))
        .first,
  );
  await tester.ensureVisible(whereItsBeen);
  await tester.pumpAndSettle();
}

/// Pulls the list up to its full height, so each row is built.
Future<void> expandList(WidgetTester tester) async {
  await tester.fling(
    find.byKey(const ValueKey('places-title')),
    const Offset(0, -500),
    2000,
  );
  await tester.pumpAndSettle();
}

/// Taps [finder] in the list, scrolled into view.
Future<void> tapInList(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    100,
    scrollable: find
        .descendant(of: list, matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The open date picker's first and last days.
(DateTime, DateTime) pickerLimits(WidgetTester tester) {
  final picker = tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));
  return (picker.firstDate, picker.lastDate);
}

/// Drags point [id] to [to] and lets go.
Future<void> dragAndLetGo(
  WidgetTester tester,
  RemoveRanch r,
  String id, [
  GeoPoint? to,
]) async {
  r.map.surface.dragMarker(id, to ?? dragged);
  await tester.pump();
  r.map.surface.endMarkerDrag(id);
  await tester.pumpAndSettle();
}

/// Drags area [id]'s third point (drawn as [area]) and taps Save.
Future<void> dragThirdAndSave(
  WidgetTester tester,
  RemoveRanch r,
  String id,
  AreaGeometry area,
) async {
  r.map.surface.dragVertex(id, 2, [thirdMoved(area)]);
  await tester.pump();
  await tester.tap(
    find.descendant(of: editBar, matching: find.text(DrawingTexts.save)),
  );
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view in the box, and taps it.
Future<void> tapInBox(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Where the map draws point [id], or null.
GeoPoint? pointOf(RemoveRanch r, String id) {
  for (final point in r.map.surface.scene.points) {
    if (point.featureId == id) return point.point;
  }
  return null;
}

CameraMove? lastMove(RemoveRanch r) => r.map.surface.camera!.moves.last;

String sheetName(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('feature-sheet-name'))).data!;

/// The height of [finder]'s button.
double heightOf(WidgetTester tester, Finder finder) =>
    tester.getSize(finder).height;

void main() {
  group('S05-6 AC1: the list, its dates and "Show"', () {
    testWidgets('S05-6 AC1: the sheet\'s "Where it\'s been" lists Feeder 2\'s '
        'places, newest first, each with its dates and "Show"', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);

      expect(
        find.descendant(of: list, matching: find.text("Where it's been")),
        findsOneWidget,
      );
      expect(lines(tester), ['Since Mar 3, 2024', 'Until Mar 2, 2024']);
      for (final id in [feeder2Moved, first(r.feeder2)]) {
        expect(showButton(id), findsOneWidget);
        expect(fixButton(id), findsOneWidget);
        expect(changeDate(id), findsOneWidget);
        expect(removeChange(id), findsOneWidget);
      }
      expect(
        find.descendant(
          of: fixButton(feeder2Moved),
          matching: find.text('Fix position'),
        ),
        findsOneWidget,
      );
      expect(addEarlier, findsOneWidget);
    });

    testWidgets('S05-6 AC1: "In every year" for the only place, and "Removed '
        'Jun 2, 2026" for Feeder 9, opened with 2026 chosen', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder1);
      expect(lines(tester), ['In every year']);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();

      await r.chooseYear(2026);
      await tester.pumpAndSettle();
      await openPlaces(tester, r, r.feeder9);
      expect(lines(tester), [
        'Removed Jun 2, 2026',
        'Mar 1, 2025 to Jun 1, 2026',
      ]);
    });

    testWidgets('S05-6 AC1 (Q211): "Show" on the current place: the list and '
        "the sheet close, today's map shows it with no visit, the camera goes "
        'to it and its sheet opens over it', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, showButton(feeder2Moved));

      expect(list, findsNothing);
      expect(sheet, findsOneWidget);
      expect(sheetName(tester), 'Feeder 2');
      expect(visitCard, findsNothing);
      expect(yearCard, findsNothing);
      expect(lastMove(r), CenterOn(movedAt['Feeder 2']!, pointZoom));
      expect(await r.storedYear(), isNull);
    });

    testWidgets('S05-6 AC1: "Show" on the earlier place: a visit to its last '
        'day, Mar 2, 2024, with the feature drawn there, the camera on it '
        'and its sheet open; the saved filter is unchanged', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, showButton(first(r.feeder2)));

      expect(list, findsNothing);
      expect(visitCard, findsOneWidget);
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Mar 2, 2024'),
        ),
        findsOneWidget,
      );
      expect(pointOf(r, r.feeder2), pastAt['Feeder 2']);
      expect(lastMove(r), CenterOn(pastAt['Feeder 2']!, pointZoom));
      expect(sheetName(tester), 'Feeder 2');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('feature-sheet-place-line')),
          matching: find.text('Here until Mar 2, 2024'),
        ),
        findsOneWidget,
      );
      expect(await r.storedYear(), isNull);
    });

    testWidgets('S05-6 AC1: with 2023 chosen, "Show" on the place the 2023 map '
        'shows keeps the year, with no visit', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, showButton(first(r.feeder2)));

      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      expect(sheetName(tester), 'Feeder 2');
      expect(await r.storedYear(), 2023);
      expect(lastMove(r), CenterOn(pastAt['Feeder 2']!, pointZoom));
    });
  });

  group('S05-6 AC2: "Add an earlier place"', () {
    testWidgets('S05-6 AC2: the day it moved from there (up to the day before '
        'the next move), then the point is placed: the box offers "It moved '
        'later" alone, and saving writes the new place from the beginning '
        'and the earliest from the day chosen', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, addEarlier);
      expect(pickerLimits(tester), (changeDateEarliest, DateTime(2024, 3, 2)));
      await enterPickerDate(tester, DateTime(2022, 6, 14));

      // The list and the sheet close; the earliest place shows, on a visit
      // to its last day, and "Move" runs from it.
      expect(list, findsNothing);
      expect(sheet, findsNothing);
      expect(visitCard, findsOneWidget);
      expect(find.text(MoveTexts.prompt('Feeder 2')), findsOneWidget);
      expect(pointOf(r, r.feeder2), pastAt['Feeder 2']);

      await dragAndLetGo(tester, r, r.feeder2);
      expect(inBox('Move Feeder 2 here?'), findsOneWidget);
      expect(inBox('It moved later'), findsOneWidget);
      expect(inBox('Fix position'), findsNothing);
      expect(inBox('Change date'), findsNothing);
      expect(
        textOf(tester, 'change-moved-later-line'),
        'It was here until it moved on Jun 14, 2022.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 2 was up to Jun 13, 2022. From Jun 14, '
        '2022 nothing changes.',
      );
      expect(
        textOf(tester, 'change-moved-later-maps'),
        'Maps that change: 2021 and earlier.',
      );
      expect(
        heightOf(tester, find.byKey(const ValueKey('change-moved-later'))),
        greaterThanOrEqualTo(48),
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));

      expect(await r.rows(r.feeder2), [
        (null, point(dragged)),
        ('2022-06-14', point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
      expect(mapTabSnack('Feeder 2 was here until Jun 13, 2022.'), findsOne);
      // The visit stays: Mar 2, 2024 still shows the earliest place.
      expect(visitCard, findsOneWidget);
      expect(pointOf(r, r.feeder2), pastAt['Feeder 2']);
    });

    testWidgets('S05-6 AC2: on the 2023 map, which has the earliest place: '
        'the year stays, and the box keeps the tool\'s own title, since the '
        'maps that change are earlier ones', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, addEarlier);
      await enterPickerDate(tester, DateTime(2021, 4, 1));
      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      await dragAndLetGo(tester, r, r.feeder2);
      expect(inBox('Move Feeder 2 here?'), findsOneWidget);
      expect(inBox('Change the 2023 map?'), findsNothing);
      expect(
        textOf(tester, 'change-moved-later-maps'),
        'Maps that change: 2020 and earlier.',
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(await r.rows(r.feeder2), [
        (null, point(dragged)),
        ('2021-04-01', point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
      expect(await r.storedYear(), 2023);
    });

    testWidgets('S05-6 AC2: a point added today (the plain case, which "Move" '
        'asks nothing in) still asks "It moved later"', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final added = await r.map.features.addPlaced(
        r.home.id,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          name: 'Feeder 7',
          geometry: point(feederAt),
          activity: Activity.supplementalFood,
        ),
      );
      await r.open(tester);
      await openPlaces(tester, r, added.id);
      await tapInList(tester, addEarlier);
      await enterPickerDate(tester, DateTime(2020, 1, 1));
      await dragAndLetGo(tester, r, added.id);
      expect(inBox('Move Feeder 7 here?'), findsOneWidget);
      expect(inBox('It moved later'), findsOneWidget);
      expect(inBox('Move'), findsNothing);
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(await r.rows(added.id), [
        (null, point(dragged)),
        ('2020-01-01', point(feederAt)),
      ]);
    });

    testWidgets("S05-6 AC2: the only place, on today's map: any day up to "
        "today; the box asks even on today's map, and today's map keeps it", (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder1);
      await tapInList(tester, addEarlier);
      final today = todayOf(r);
      expect(pickerLimits(tester), (
        changeDateEarliest,
        DateTime(today.year, today.month, today.day),
      ));
      await enterPickerDate(tester, DateTime(2020, 1, 1));
      expect(visitCard, findsNothing);
      await dragAndLetGo(tester, r, r.feeder1);
      expect(inBox('Move Feeder 1 here?'), findsOneWidget);
      expect(
        textOf(tester, 'change-moved-later-maps'),
        'Maps that change: 2019 and earlier.',
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(await r.rows(r.feeder1), [
        (null, point(dragged)),
        ('2020-01-01', point(pastAt['Feeder 1']!)),
      ]);
      expect(pointOf(r, r.feeder1), pastAt['Feeder 1']);
    });

    testWidgets('S05-6 AC2: an area starts from the earliest shape; Save asks '
        '"It changed later" alone, the plain case of a feature added today '
        'included', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final plot = await addFoodPlot(r);
      await r.open(tester);
      await openPlaces(tester, r, plot);
      await tapInList(tester, addEarlier);
      await enterPickerDate(tester, DateTime(2022, 6, 14));
      expect(editBar, findsOneWidget);

      await dragThirdAndSave(tester, r, plot, plotA);
      expect(inBox('Save the new shape of Food plot 1?'), findsOneWidget);
      expect(inBox('It changed later'), findsOneWidget);
      expect(inBox('Fix the outline'), findsNothing);
      expect(
        textOf(tester, 'change-moved-later-line'),
        'It had this shape until it changed on Jun 14, 2022.',
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(await r.rows(plot), [
        (null, toGeoJson(withThirdMoved(plotA))),
        ('2022-06-14', toGeoJson(plotA)),
        ('2024-03-03', toGeoJson(plotB)),
      ]);
      expect(
        mapTabSnack('Food plot 1 had this shape until Jun 13, 2022.'),
        findsOne,
      );
    });

    testWidgets('S05-6 AC2: "Cancel" on the date picker leaves the list open; '
        'the box\'s "Cancel" puts the point back and "Move" goes on, nothing '
        'written', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, addEarlier);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(list, findsOneWidget);

      await tapInList(tester, addEarlier);
      await enterPickerDate(tester, DateTime(2022, 6, 14));
      await dragAndLetGo(tester, r, r.feeder2);
      await tapInBox(
        tester,
        find.descendant(of: box, matching: find.text('Cancel')),
      );
      expect(box, findsNothing);
      expect(find.text(MoveTexts.prompt('Feeder 2')), findsOneWidget);
      expect(await r.rows(r.feeder2), [
        (null, point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
    });
  });

  group('S05-6 AC3: "Change date" and "Remove this change"', () {
    testWidgets('S05-6 AC3: "Change date" takes any day up to today; past '
        'the removal, the advice says so, it saves, and the list shows the '
        'new order with no message', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2026);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder9);
      await tapInList(tester, changeDate(first(r.feeder9)));
      final today = todayOf(r);
      expect(pickerLimits(tester), (
        changeDateEarliest,
        DateTime(today.year, today.month, today.day),
      ));
      await enterPickerDate(tester, DateTime(2026, 7, 1));

      expect(list, findsOneWidget);
      expect(
        textOf(tester, 'places-advice'),
        'That is after the removal on Jun 2, 2026, so the order of places '
        'changes.',
      );
      expect(lines(tester), ['Since Jul 1, 2026', 'Removed Jun 2, 2026']);
      expect(await r.rows(r.feeder9), [
        ('2026-06-02', null),
        ('2026-07-01', point(feeder9At)),
      ]);
      expect(snacks(tester), isEmpty);
    });

    testWidgets('S05-6 AC3: a date equal to another place\'s: "Another place '
        'has the same date. One of the two will show as replaced." and the '
        'replaced row shows', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, changeDate(first(r.feeder2)));
      await enterPickerDate(tester, DateTime(2024, 3, 3));

      expect(
        textOf(tester, 'places-advice'),
        'Another place has the same date. One of the two will show as '
        'replaced.',
      );
      expect(lines(tester), [
        'Since Mar 3, 2024',
        'Replaced: another place has the same date.',
      ]);
      expect(snacks(tester), isEmpty);
    });

    testWidgets('S05-6 AC3: a date that keeps the order saves with no '
        'advice', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, changeDate(feeder2Moved));
      await enterPickerDate(tester, DateTime(2023, 5, 1));
      expect(find.byKey(const ValueKey('places-advice')), findsNothing);
      expect(lines(tester), ['Since May 1, 2023', 'Until Apr 30, 2023']);
    });

    testWidgets('S05-6 AC3: "Remove this change" soft-deletes the row; the '
        'list shows the result, with no message, and the only place left has '
        'no "Remove this change"', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, removeChange(feeder2Moved));

      expect(list, findsOneWidget);
      expect(lines(tester), ['In every year']);
      expect(removeChange(first(r.feeder2)), findsNothing);
      expect(await r.rows(r.feeder2), [(null, point(pastAt['Feeder 2']!))]);
      final deleted = await r.db
          .customSelect(
            'SELECT deleted_at FROM map_feature_placements WHERE id = ?',
            variables: [Variable.withString(feeder2Moved)],
          )
          .getSingle();
      expect(deleted.read<String?>('deleted_at'), isNotNull);
      expect(snacks(tester), isEmpty);
      expect(pointOf(r, r.feeder2), pastAt['Feeder 2']);
    });
  });

  group('S05-6 AC4: "Fix position" and "Fix the outline"', () {
    testWidgets("S05-6 AC4: on the current place, today's map with \"Fix "
        'position" alone, not "It moved"; saving changes that row\'s shape '
        'only, with "Fixed where Feeder 2 was …"', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, fixButton(feeder2Moved));
      expect(list, findsNothing);
      expect(visitCard, findsNothing);
      expect(find.text(MoveTexts.prompt('Feeder 2')), findsOneWidget);

      await dragAndLetGo(tester, r, r.feeder2);
      expect(inBox('Move Feeder 2 here?'), findsOneWidget);
      expect(inBox('Fix position'), findsOneWidget);
      expect(inBox('It moved'), findsNothing);
      expect(inBox('Change date'), findsNothing);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 2 was from Mar 3, 2024 until today. '
        "Today's map changes too.",
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        "Maps that change: 2024 to 2026, and today's.",
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-fix')));
      expect(await r.rows(r.feeder2), [
        (null, point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(dragged)),
      ]);
      expect(
        mapTabSnack('Fixed where Feeder 2 was from Mar 3, 2024 until today.'),
        findsOne,
      );
    });

    testWidgets('S05-6 AC4: on the earlier place: a visit to Mar 2, 2024 with '
        '"Fix position" alone and the row\'s dates; saved, only that row '
        'changes and the visit stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, fixButton(first(r.feeder2)));
      expect(visitCard, findsOneWidget);
      expect(lastMove(r), CenterOn(pastAt['Feeder 2']!, pointZoom));

      await dragAndLetGo(tester, r, r.feeder2);
      expect(inBox('Move Feeder 2 here?'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 2 was up to Mar 2, 2024.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2023 and earlier.',
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-fix')));
      expect(await r.rows(r.feeder2), [
        (null, point(dragged)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
      expect(
        mapTabSnack('Fixed where Feeder 2 was up to Mar 2, 2024.'),
        findsOne,
      );
      expect(visitCard, findsOneWidget);
    });

    testWidgets('S05-6 AC4: on the 2023 map: "Change the 2023 map?" with '
        '"Fix position" alone; the year stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, fixButton(first(r.feeder2)));
      expect(visitCard, findsNothing);
      expect(yearCard, findsOneWidget);
      await dragAndLetGo(tester, r, r.feeder2);
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('Fix position'), findsOneWidget);
      expect(inBox('It moved later'), findsNothing);
      await tapInBox(tester, find.byKey(const ValueKey('change-fix')));
      expect(await r.rows(r.feeder2), [
        (null, point(dragged)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
      expect(await r.storedYear(), 2023);
    });

    testWidgets('S05-6 AC4: "Fix the outline" on an area added today (the '
        'plain case): Save asks "Fix the outline" alone, and only that row '
        'changes', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final plot = await addFoodPlot(r);
      await r.open(tester);
      await openPlaces(tester, r, plot);
      expect(
        find.descendant(
          of: fixButton('plot-moved'),
          matching: find.text('Fix the outline'),
        ),
        findsOneWidget,
      );
      await tapInList(tester, fixButton('plot-moved'));
      expect(editBar, findsOneWidget);
      await dragThirdAndSave(tester, r, plot, plotB);
      expect(inBox('Save the new shape of Food plot 1?'), findsOneWidget);
      expect(inBox('Fix the outline'), findsOneWidget);
      expect(inBox('It changed'), findsNothing);
      await tapInBox(tester, find.byKey(const ValueKey('change-fix')));
      expect(await r.rows(plot), [
        (null, toGeoJson(plotA)),
        ('2024-03-03', toGeoJson(withThirdMoved(plotB))),
      ]);
      expect(
        mapTabSnack(
          'Fixed the shape of Food plot 1 from Mar 3, 2024 until today.',
        ),
        findsOne,
      );
    });
  });

  group('S05-6 AC5: a "Removed" row, and a shape this version can\'t read', () {
    testWidgets('S05-6 AC5: Feeder 6\'s "Removed" row has "Change date" and '
        '"Remove this change" only; its only place has no "Remove this '
        'change"; removing the removal puts it back from that date, at the '
        'place before', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder6);
      expect(lines(tester), ['Removed Jun 2, 2023', 'Until Jun 1, 2023']);
      expect(showButton(feeder6Gone), findsNothing);
      expect(fixButton(feeder6Gone), findsNothing);
      expect(changeDate(feeder6Gone), findsOneWidget);
      expect(removeChange(feeder6Gone), findsOneWidget);
      expect(removeChange(first(r.feeder6)), findsNothing);

      await tapInList(tester, removeChange(feeder6Gone));
      expect(lines(tester), ['In every year']);
      expect(await r.rows(r.feeder6), [(null, point(pastAt['Feeder 6']!))]);
      // On today's map again, at the place before.
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(pointOf(r, r.feeder6), pastAt['Feeder 6']);
    });

    testWidgets("S05-6 AC5: a place whose shape this version can't read: its "
        "dates and \"Shape can't be shown in this version\", with \"Change "
        'date" and "Remove this change", no "Show" and no "Fix position"', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      await r.map.rawPlacement(
        'odd',
        r.home.id,
        r.feeder2,
        from: '2023-01-05',
        shape: '{"type":"Circle","radius":3}',
        createdAt: '2026-05-03T15:00:00.000Z',
      );
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      expect(lines(tester), [
        'Since Mar 3, 2024',
        'Jan 5, 2023 to Mar 2, 2024',
        'Until Jan 4, 2023',
      ]);
      expect(
        textOf(tester, 'place-unreadable-odd'),
        "Shape can't be shown in this version",
      );
      expect(showButton('odd'), findsNothing);
      expect(fixButton('odd'), findsNothing);
      expect(changeDate('odd'), findsOneWidget);
      expect(removeChange('odd'), findsOneWidget);
    });
  });

  group('S05-6 AC3, AC5 (QA observation 61): undoing today\'s change', () {
    testWidgets('S05-6 AC5: Feeder 1 removed today has no "It\'s back" '
        '(S05-5\'s reading 3); "Remove this change" on its "Removed" row puts '
        'it back on today\'s map at once', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final today = todayOf(r);
      await r.map.rawPlacement(
        'gone-today',
        r.home.id,
        r.feeder1,
        from: workDateText(today),
        createdAt: r.map.app.now.toIso8601String(),
      );
      await r.map.features.deriveGeometry(r.feeder1);
      await r.chooseYear(today.year);
      await r.open(tester);
      r.map.surface.tapFeature(r.feeder1);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('feature-sheet-its-back')),
        findsNothing,
      );
      await showWhereItsBeen(tester);
      await tester.tap(whereItsBeen);
      await tester.pumpAndSettle();
      await expandList(tester);
      expect(lines(tester), [
        'Removed ${formatDate(today)}',
        'Until ${formatDate(addDays(today, -1))}',
      ]);
      await tapInList(tester, removeChange('gone-today'));
      expect(lines(tester), ['In every year']);
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(pointOf(r, r.feeder1), pastAt['Feeder 1']);
    });

    testWidgets('S05-6 AC3: Feeder 1 moved today: "Remove this change" on the '
        'move takes it back to the place before', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final today = todayOf(r);
      await r.map.rawPlacement(
        'moved-today',
        r.home.id,
        r.feeder1,
        from: workDateText(today),
        shape: point(dragged),
        createdAt: r.map.app.now.toIso8601String(),
      );
      await r.map.features.deriveGeometry(r.feeder1);
      await r.open(tester);
      expect(pointOf(r, r.feeder1), dragged);
      await openPlaces(tester, r, r.feeder1);
      expect(lines(tester).first, 'Since ${formatDate(today)}');
      await tapInList(tester, removeChange('moved-today'));
      expect(lines(tester), ['In every year']);
      expect(pointOf(r, r.feeder1), pastAt['Feeder 1']);
    });
  });

  group('S05-6 AC6: two places with one date', () {
    testWidgets('S05-6 AC6: the one that doesn\'t count reads "Replaced: '
        'another place has the same date." with "Remove this change" only; '
        'removing it changes no place', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.map.rawPlacement(
        'earlier-same-day',
        r.home.id,
        r.feeder2,
        from: '2024-03-03',
        shape: point(dragged),
        createdAt: '2026-05-01T15:00:00.000Z',
      );
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      expect(lines(tester), [
        'Since Mar 3, 2024',
        'Replaced: another place has the same date.',
        'Until Mar 2, 2024',
      ]);
      const id = 'earlier-same-day';
      expect(showButton(id), findsNothing);
      expect(fixButton(id), findsNothing);
      expect(changeDate(id), findsNothing);
      expect(removeChange(id), findsOneWidget);

      await tapInList(tester, removeChange(id));
      expect(lines(tester), ['Since Mar 3, 2024', 'Until Mar 2, 2024']);
      expect(pointOf(r, r.feeder2), movedAt['Feeder 2']);
    });
  });

  group('S05-6 AC7: a failed or refused write', () {
    for (final (name, error) in [
      ('failed', Exception('disk full')),
      ('refused', const WriteRefused(WriteRefusalReason.changed, 'test')),
    ]) {
      testWidgets('S05-6 AC7: "Change date" $name: "The change couldn\'t be '
          'saved." over the list, which stays; nothing is written', (
        tester,
      ) async {
        final r = await RemoveRanch.make(past: true);
        final features = r.gated();
        await r.open(tester, features: features);
        await openPlaces(tester, r, r.feeder2);
        features.places.error = error;
        await tapInList(tester, changeDate(feeder2Moved));
        await enterPickerDate(tester, DateTime(2023, 5, 1));
        expect(listSnack("The change couldn't be saved."), findsOneWidget);
        expect(list, findsOneWidget);
        expect(lines(tester), ['Since Mar 3, 2024', 'Until Mar 2, 2024']);
        expect(find.byKey(const ValueKey('places-advice')), findsNothing);
        expect(await r.rows(r.feeder2), [
          (null, point(pastAt['Feeder 2']!)),
          ('2024-03-03', point(movedAt['Feeder 2']!)),
        ]);
        // The list still works.
        features.places.error = null;
        await tapInList(tester, removeChange(feeder2Moved));
        expect(lines(tester), ['In every year']);
      });

      testWidgets('S05-6 AC7: "Remove this change" $name: "The change '
          'couldn\'t be saved." over the list; nothing is written', (
        tester,
      ) async {
        final r = await RemoveRanch.make(past: true);
        final features = r.gated();
        await r.open(tester, features: features);
        await openPlaces(tester, r, r.feeder2);
        features.places.error = error;
        await tapInList(tester, removeChange(feeder2Moved));
        expect(listSnack("The change couldn't be saved."), findsOneWidget);
        expect(lines(tester), ['Since Mar 3, 2024', 'Until Mar 2, 2024']);
        expect(features.places.writes, 1);
      });
    }

    testWidgets('S05-6 AC7: "Add an earlier place" refused: "The point '
        'couldn\'t be moved." and "Move" goes on', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final features = r.gated();
      await r.open(tester, features: features);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, addEarlier);
      await enterPickerDate(tester, DateTime(2022, 6, 14));
      features.places.error = const WriteRefused(
        WriteRefusalReason.invalid,
        'test',
      );
      await dragAndLetGo(tester, r, r.feeder2);
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(mapTabSnack(MoveTexts.saveFailed), findsOneWidget);
      expect(find.text(MoveTexts.prompt('Feeder 2')), findsOneWidget);
      expect(await r.rows(r.feeder2), [
        (null, point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
    });

    testWidgets('S05-6 AC7: "Fix position" failed: "The point couldn\'t be '
        'moved." and "Move" goes on', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final features = r.gated();
      await r.open(tester, features: features);
      features.places.error = Exception('disk full');
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, fixButton(feeder2Moved));
      await dragAndLetGo(tester, r, r.feeder2);
      await tapInBox(tester, find.byKey(const ValueKey('change-fix')));
      expect(mapTabSnack(MoveTexts.saveFailed), findsOneWidget);
      // "Move" goes on.
      expect(find.text(MoveTexts.prompt('Feeder 2')), findsOneWidget);
      expect(await r.rows(r.feeder2), [
        (null, point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
    });

    testWidgets('S05-6 AC7: "Fix the outline" failed: "The shape couldn\'t be '
        'saved." and "Edit shape" goes on', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final plot = await addFoodPlot(r);
      final features = r.gated();
      await r.open(tester, features: features);
      features.places.error = Exception('disk full');
      await openPlaces(tester, r, plot);
      await tapInList(tester, fixButton('plot-moved'));
      await dragThirdAndSave(tester, r, plot, plotB);
      await tapInBox(tester, find.byKey(const ValueKey('change-fix')));
      expect(mapTabSnack(DrawingTexts.saveFailed), findsOneWidget);
      expect(editBar, findsOneWidget);
      expect(await r.rows(plot), [
        (null, toGeoJson(plotA)),
        ('2024-03-03', toGeoJson(plotB)),
      ]);
    });

    testWidgets('S05-6 AC7 (D44): a date picked after another property became '
        'current is dropped: nothing is written', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final features = r.gated();
      await r.open(tester, features: features);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, changeDate(feeder2Moved));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      // Another property becomes current while the picker shows, by any
      // route: the Map tab closes what was the last one's.
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(list, findsNothing);
      // The picker, over the whole app, is answered after the list has
      // gone: its day is dropped.
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await enterPickerDate(tester, DateTime(2023, 5, 1));
      expect(features.places.writes, 0);
      expect(await r.rows(r.feeder2), [
        (null, point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
    });
  });

  group('S05-6 AC8: the guard list and 48 dp', () {
    test('S05-6 AC8: the list and the boxes from it are on S04-43\'s guard '
        'list', () {
      final rows = {for (final s in barSurfaces) s.name: s.scanKey};
      expect(
        rows["A map feature's \"Where it's been\", scrolled to its end"],
        'sheet features/map/places_sheet.dart showPlacesSheet',
      );
      const move =
          'dialog features/map/map_screen.dart _PropertyMapState._confirmMove';
      const save =
          'dialog features/map/map_screen.dart _PropertyMapState._saveEdit';
      expect(
        rows['"Move Feeder 4 here?" with "Fix position" alone, started from '
            '"Where it\'s been" (S05-6 AC4)'],
        move,
      );
      expect(
        rows['"Save the new shape of Food plot 2?" with "Fix the outline" '
            'alone, started from "Where it\'s been" (S05-6 AC4)'],
        save,
      );
      expect(
        rows['"Move Feeder 4 here?" with "It moved later" alone, for "Add an '
            'earlier place" (S05-6 AC2)'],
        move,
      );
      expect(
        rows['"Save the new shape of Food plot 2?" with "It changed later" '
            'alone, for "Add an earlier place" (S05-6 AC2)'],
        save,
      );
    });

    testWidgets(
      'S05-6 AC8: the sheet\'s "Where it\'s been" and every button of '
      'the list are at least 48 dp',
      (tester) async {
        final r = await RemoveRanch.make(past: true);
        await r.map.rawPlacement(
          'gone-later',
          r.home.id,
          r.feeder2,
          from: '2025-06-02',
          createdAt: '2026-05-03T15:00:00.000Z',
        );
        await r.chooseYear(2025);
        await r.open(tester);
        r.map.surface.tapFeature(r.feeder2);
        await tester.pumpAndSettle();
        await showWhereItsBeen(tester);
        expect(heightOf(tester, whereItsBeen), greaterThanOrEqualTo(48));
        await tester.tap(whereItsBeen);
        await tester.pumpAndSettle();
        await expandList(tester);
        final buttons = find.descendant(
          of: list,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        expect(buttons.evaluate().length, greaterThanOrEqualTo(9));
        for (final element in buttons.evaluate()) {
          final size = (element.renderObject! as RenderBox).size;
          expect(size.height, greaterThanOrEqualTo(48));
          expect(size.width, greaterThanOrEqualTo(48));
        }
      },
    );
  });

  // QA Sprint 5 round 15 (2026-12-07): "Show"'s view with a past year
  // saved and on a visit, the year boundary, "Add an earlier place" on a
  // removed feature and at its last day, an area's failure, a late answer
  // to its picker, a "Removed" row moved before the place, and a long name
  // at 2.0x text.
  group('QA S05-6 (round 15)', () {
    final visitCardEnd = find.byKey(const ValueKey('map-visit-card-end'));

    /// Closes the open feature sheet.
    Future<void> closeSheet(WidgetTester tester) async {
      Navigator.of(tester.element(sheet)).pop();
      await tester.pumpAndSettle();
    }

    testWidgets('QA S05-6 AC1 (round 15, reading 1): with 2023 saved, "Show" '
        'on the current place, which 2023\'s map hasn\'t, visits today with '
        '"Show 2023"; the saved filter never changes, and "Show 2023" goes '
        'back to the 2023 map', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, showButton(feeder2Moved));

      expect(list, findsNothing);
      expect(sheetName(tester), 'Feeder 2');
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on ${formatDate(todayOf(r))}'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: visitCardEnd, matching: find.text('Show 2023')),
        findsOneWidget,
      );
      expect(pointOf(r, r.feeder2), movedAt['Feeder 2']);
      expect(lastMove(r), CenterOn(movedAt['Feeder 2']!, pointZoom));
      expect(await r.storedYear(), 2023);

      await closeSheet(tester);
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(visitCard, findsNothing);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(pointOf(r, r.feeder2), pastAt['Feeder 2']);
      expect(await r.storedYear(), 2023);
    });

    testWidgets('QA S05-6 AC1 (round 15, reading 1): on a visit from an '
        'entry\'s link, "Show" on the place the visit has keeps the visit; '
        '"Show" on the current place ends it for today\'s map, the saved '
        'view, with no card', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.open(tester);
      await goTo(
        tester,
        AppRoutes.mapFeature(r.home.id, r.feeder2, on: DateTime.utc(2023, 5)),
      );
      expect(find.text('Showing the map on May 1, 2023'), findsOneWidget);
      await showWhereItsBeen(tester);
      await tester.tap(whereItsBeen);
      await tester.pumpAndSettle();
      await expandList(tester);
      await tapInList(tester, showButton(first(r.feeder2)));
      expect(find.text('Showing the map on May 1, 2023'), findsOneWidget);
      expect(sheetName(tester), 'Feeder 2');

      await showWhereItsBeen(tester);
      await tester.tap(whereItsBeen);
      await tester.pumpAndSettle();
      await expandList(tester);
      await tapInList(tester, showButton(feeder2Moved));
      expect(visitCard, findsNothing);
      expect(yearCard, findsNothing);
      expect(sheetName(tester), 'Feeder 2');
      expect(pointOf(r, r.feeder2), movedAt['Feeder 2']);
      expect(lastMove(r), CenterOn(movedAt['Feeder 2']!, pointZoom));
      expect(await r.storedYear(), isNull);
    });

    testWidgets('QA S05-6 AC1 (round 15, the year boundary): Feeder 3 moved '
        'on Jan 1, 2024. "Show" on its first place ("Until Dec 31, 2023") '
        'keeps 2023 when 2023 is saved, and visits Dec 31, 2023 when 2024 is '
        'saved', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder3);
      expect(lines(tester), ['Since Jan 1, 2024', 'Until Dec 31, 2023']);
      await tapInList(tester, showButton(first(r.feeder3)));
      expect(visitCard, findsNothing);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(pointOf(r, r.feeder3), pastAt['Feeder 3']);
      await closeSheet(tester);

      await r.chooseYear(2024);
      await tester.pumpAndSettle();
      expect(pointOf(r, r.feeder3), movedAt['Feeder 3']);
      await openPlaces(tester, r, r.feeder3);
      await tapInList(tester, showButton(first(r.feeder3)));
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Dec 31, 2023'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: visitCardEnd, matching: find.text('Show 2024')),
        findsOneWidget,
      );
      expect(pointOf(r, r.feeder3), pastAt['Feeder 3']);
      expect(await r.storedYear(), 2024);
    });

    testWidgets('QA S05-6 AC2 (round 15): a removed feature, at the last day '
        'allowed: Feeder 6 (taken down on Jun 2, 2023) offers "Add an '
        'earlier place" up to Jun 1, 2023; on that day the earliest place '
        'keeps one day, and the removal stays', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2023);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder6);
      await tapInList(tester, addEarlier);
      expect(pickerLimits(tester), (changeDateEarliest, DateTime(2023, 6, 1)));
      await enterPickerDate(tester, DateTime(2023, 6, 1));

      // 2023's map has the place (marked "Removed"), so the year stays.
      expect(visitCard, findsNothing);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(find.text(MoveTexts.prompt('Feeder 6')), findsOneWidget);
      await dragAndLetGo(tester, r, r.feeder6);
      expect(inBox('Move Feeder 6 here?'), findsOneWidget);
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 6 was up to May 31, 2023. From Jun 1, 2023 '
        'nothing changes.',
      );
      expect(
        textOf(tester, 'change-moved-later-maps'),
        'Maps that change: 2022 and earlier.',
      );
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(await r.rows(r.feeder6), [
        (null, point(dragged)),
        ('2023-06-01', point(pastAt['Feeder 6']!)),
        ('2023-06-02', null),
      ]);
      expect(mapTabSnack('Feeder 6 was here until May 31, 2023.'), findsOne);
      expect(await r.storedYear(), 2023);
    });

    testWidgets('QA S05-6 AC7 (round 15): "Add an earlier place" for an area '
        'failed: "The shape couldn\'t be saved." in the Map tab, "Edit shape" '
        'goes on, and nothing is written', (tester) async {
      final r = await RemoveRanch.make(past: true);
      final plot = await addFoodPlot(r);
      final features = r.gated();
      await r.open(tester, features: features);
      await openPlaces(tester, r, plot);
      await tapInList(tester, addEarlier);
      await enterPickerDate(tester, DateTime(2022, 6, 14));
      features.places.error = Exception('disk full');
      await dragThirdAndSave(tester, r, plot, plotA);
      await tapInBox(tester, find.byKey(const ValueKey('change-moved-later')));
      expect(mapTabSnack(DrawingTexts.saveFailed), findsOneWidget);
      expect(editBar, findsOneWidget);
      expect(await r.rows(plot), [
        (null, toGeoJson(plotA)),
        ('2024-03-03', toGeoJson(plotB)),
      ]);
    });

    testWidgets('QA S05-6 AC2 (round 15, D44): "Add an earlier place"\'s day '
        'picked after another property became current starts nothing', (
      tester,
    ) async {
      final r = await RemoveRanch.make(past: true);
      final features = r.gated();
      await r.open(tester, features: features);
      await openPlaces(tester, r, r.feeder2);
      await tapInList(tester, addEarlier);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(list, findsNothing);
      await enterPickerDate(tester, DateTime(2022, 6, 14));
      expect(find.text(MoveTexts.prompt('Feeder 2')), findsNothing);
      expect(visitCard, findsNothing);
      expect(features.places.writes, 0);
      expect(await r.rows(r.feeder2), [
        (null, point(pastAt['Feeder 2']!)),
        ('2024-03-03', point(movedAt['Feeder 2']!)),
      ]);
    });

    testWidgets('QA S05-6 AC3 (round 15): "Change date" is free on a '
        '"Removed" row too: Feeder 9\'s removal moved before its place says '
        '"That is before the place from Mar 1, 2025, …", saves, and Feeder 9 '
        'is on today\'s map again', (tester) async {
      final r = await RemoveRanch.make(past: true);
      await r.chooseYear(2026);
      await r.open(tester);
      await openPlaces(tester, r, r.feeder9);
      await tapInList(tester, changeDate('p9-gone'));
      await enterPickerDate(tester, DateTime(2024));
      expect(
        textOf(tester, 'places-advice'),
        'That is before the place from Mar 1, 2025, so the order of places '
        'changes.',
      );
      expect(lines(tester), ['Since Mar 1, 2025', 'Removed Jan 1, 2024']);
      expect(snacks(tester), isEmpty);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await closeSheet(tester);
      await r.chooseYear(null);
      await tester.pumpAndSettle();
      expect(pointOf(r, r.feeder9), feeder9At);
    });

    testWidgets('QA S05-6 AC1, AC8 (round 15): on a 360 x 640 dp phone at '
        '2.0x text with a 60-character name, the list overflows nothing, '
        'names the feature in full, and each button can be scrolled to and '
        'hit', (tester) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const name =
          'Feeder 2 by the big live oaks at the north end of the creeks';
      final r = await RemoveRanch.make(past: true);
      await r.db.customStatement(
        'UPDATE map_features SET name = ? WHERE id = ?',
        [name, r.feeder2],
      );
      await r.open(tester);
      await openPlaces(tester, r, r.feeder2);
      expect(tester.takeException(), isNull);
      // The fling has scrolled the list's top away: back to its subtitle.
      final subtitle = find.descendant(of: list, matching: find.text(name));
      await tester.scrollUntilVisible(
        subtitle,
        -100,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first,
      );
      await tester.pumpAndSettle();
      expect(subtitle, findsOne);
      expect(tester.takeException(), isNull);
      for (final finder in [
        showButton(feeder2Moved),
        fixButton(feeder2Moved),
        changeDate(feeder2Moved),
        removeChange(feeder2Moved),
        showButton(first(r.feeder2)),
        fixButton(first(r.feeder2)),
        changeDate(first(r.feeder2)),
        removeChange(first(r.feeder2)),
        addEarlier,
      ]) {
        await tester.scrollUntilVisible(
          finder,
          100,
          scrollable: find
              .descendant(of: list, matching: find.byType(Scrollable))
              .first,
        );
        await tester.pumpAndSettle();
        final target = finder.evaluate().single.renderObject!;
        final path = tester.hitTestOnBinding(tester.getCenter(finder)).path;
        expect(
          path.any((entry) => identical(entry.target, target)),
          isTrue,
          reason: '$finder',
        );
      }
      expect(tester.takeException(), isNull);
    });
  });
}
