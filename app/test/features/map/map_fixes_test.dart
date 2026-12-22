// S05-10: fixing a past year's map with "Move" and "Edit shape" (AC1 to
// AC10, AC12; design 6.1 "On a past year's map" and "On a date", 6.10,
// 6.11). With the fake surface; today is Nov 28, 2026, and every feature
// was added on May 1, 2026, so no change is today's plain case.
//
// QA round 11 (2026-12-06): the past year's boxes closed by "Cancel", Back,
// a tap outside and a reminder (D05-6), other years' boxes, "Change date"
// on the place's last day, the visit card during a "Move", and the box at
// 2.0x text on a small phone (AC11's support; AC11 stays a phone check).
// 2026-12-21 (S09-2, M2): "Remove" is inside the feature sheet's "Edit";
// removeFromSheet taps "Edit", then the form's "Remove".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/change_box.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placement_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/placements.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';
import 'package:wildlife_plan_tracker/features/map/place_change_box.dart';

import '../../support/discard_helpers.dart'
    show answerToolQuestion, toolDiscardTitled, toolGuardsOf;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/place_write_fakes.dart';
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart' show TestApp, appBarText, practiceFields;
import '../../support/test_dates.dart';

// Feeder 4: from the beginning at [f4a], from Jun 14, 2022 at [f4b], from
// Mar 3, 2024 at [f4c] (today's). The 2023 map shows [f4b].
final f4a = gp(30.700, -98.700);
final f4b = gp(30.710, -98.700);
final f4c = gp(30.720, -98.700);

/// Where a point is dragged.
final dragged = gp(30.750, -98.750);

/// A square area with its corner at [lat], -98.
AreaGeometry square(double lat) => AreaGeometry.ring([
  gp(lat, -98.00),
  gp(lat, -97.99),
  gp(lat + 0.01, -97.99),
  gp(lat + 0.01, -98.00),
]);

// Food plot 2: [plot2a] from Jun 14, 2022, [plot2b] from Mar 3, 2024.
final plot2a = square(30.00);
final plot2b = square(30.05);

/// Where an area's third point is dragged.
GeoPoint thirdPointMoved(AreaGeometry area) {
  final corner = area.parts.first.outer[2];
  return gp(corner.latitude + 0.01, corner.longitude + 0.01);
}

/// [area] with its third point dragged.
AreaGeometry withThirdMoved(AreaGeometry area) =>
    AreaGeometry.ring([...area.parts.first.outer]..[2] = thirdPointMoved(area));

/// Home Ranch, current, beside Creek Place, with a plan from 2021 and:
/// - Feeder 4 (above), with entries on Jul 1, 2023 and Feb 1, 2024;
/// - Feeder 5: from Jun 14, 2022 until today, its only place;
/// - Feeder 6: from the beginning, moved on Mar 3, 2024;
/// - Feeder 7: one place, from the beginning, in every year;
/// - Feeder 8: from the beginning, taken down on Jun 2, 2023;
/// - Feeder 9: from the beginning, moved on Jun 14, 2023;
/// - Feeder 10: from the beginning, moved on Jan 1, 2024 (AC12);
/// - Food plot 2 (above);
/// - Food plot 3: from the beginning, changed on Jan 1, 2024 (AC12).
class FixRanch {
  FixRanch._(this.map, this.home, this.creek, this.ids);

  final FeatureTestApp map;
  final Property home;
  final Property creek;
  final Map<String, String> ids;

  String id(String name) => ids[name]!;
  String get feeder4 => id('Feeder 4');
  String get plot2 => id('Food plot 2');

  AppDatabase get db => map.db;
  TestApp get app => map.app;

  static Future<FixRanch> make() async {
    final map = FeatureTestApp(now: DateTime.utc(2026, 5, 1, 15));
    final home = await map.property('Home Ranch');
    final creek = await map.app.addProperty('Creek Place');
    await map.feeder(creek.id, 'Creek feeder', at: gp(30.2, -97.7));
    final (_, practices) = await map.app.addPlan(
      home.id,
      startYear: 2021,
      practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
    );
    final ids = <String, String>{};
    var n = 0;
    Future<void> add(
      String name,
      List<(String?, Geometry?)> places, {
      DateTime? since,
    }) async {
      final first = places.first.$2!;
      final stored = await map.features.addPlaced(
        home.id,
        MapFeatureFields(
          type: first is PointGeometry
              ? MapFeatureType.feeder
              : MapFeatureType.foodPlot,
          name: name,
          geometry: toGeoJson(first),
          activity: Activity.supplementalFood,
        ),
        since: places.first.$1 == null
            ? null
            : DateTime.parse('${places.first.$1}T00:00:00Z'),
      );
      for (final (from, shape) in places.skip(1)) {
        await map.rawPlacement(
          'row-${n++}',
          home.id,
          stored.id,
          from: from,
          shape: shape == null ? null : toGeoJson(shape),
        );
      }
      await map.features.deriveGeometry(stored.id);
      ids[name] = stored.id;
    }

    await add('Feeder 4', [
      (null, PointGeometry(f4a)),
      ('2022-06-14', PointGeometry(f4b)),
      ('2024-03-03', PointGeometry(f4c)),
    ]);
    await add('Feeder 5', [('2022-06-14', PointGeometry(gp(30.73, -98.71)))]);
    await add('Feeder 6', [
      (null, PointGeometry(gp(30.74, -98.71))),
      ('2024-03-03', PointGeometry(gp(30.74, -98.72))),
    ]);
    await add('Feeder 7', [(null, PointGeometry(gp(30.76, -98.71)))]);
    await add('Feeder 8', [
      (null, PointGeometry(gp(30.77, -98.71))),
      ('2023-06-02', null),
    ]);
    await add('Feeder 9', [
      (null, PointGeometry(gp(30.78, -98.71))),
      ('2023-06-14', PointGeometry(gp(30.78, -98.72))),
    ]);
    await add('Feeder 10', [
      (null, PointGeometry(gp(30.79, -98.71))),
      ('2024-01-01', PointGeometry(gp(30.79, -98.72))),
    ]);
    await add('Food plot 2', [('2022-06-14', plot2a), ('2024-03-03', plot2b)]);
    await add('Food plot 3', [
      (null, square(30.10)),
      ('2024-01-01', square(30.15)),
    ]);
    map.app.now = DateTime.utc(2026, 11, 28, 15);
    for (final date in [DateTime.utc(2023, 7, 1), DateTime.utc(2024, 2, 1)]) {
      final entry = await map.app.logWork(
        propertyId: home.id,
        practice: practices.first,
        date: date,
      );
      await map.links.setFeatures(entry.id, [ids['Feeder 4']!]);
    }
    return FixRanch._(map, home, creek, ids);
  }

  /// Saves [year]'s map for the ranch (every feature shown), or "Any
  /// year" for null.
  Future<void> show(int? year) =>
      MapFilterStore(map.app.settings)
          .save(home.id, MapFilter(year: year, onlyWithWork: false));

  /// Pumps the app on [year]'s map, with [features] as the feature
  /// repository if given, and opens the Map tab.
  Future<void> open(
    WidgetTester tester, {
    int? year = 2023,
    MapFeatureRepository? features,
  }) async {
    await show(year);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...map.app.overrides,
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
          if (features != null)
            mapFeatureRepositoryProvider.overrideWithValue(features),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openMapTab(tester);
  }

  /// Feature [id]'s live placements as stored, as (date, shape) in date
  /// order.
  Future<List<(String?, String?)>> rows(String id) async {
    final rows = [
      for (final row in await (db.select(
        db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(id))).get())
        if (row.deletedAt == null) row,
    ];
    rows.sort(
      (a, b) => (a.effectiveFrom ?? '').compareTo(b.effectiveFrom ?? ''),
    );
    return [for (final row in rows) (row.effectiveFrom, row.geometry)];
  }

  /// Feature [id]'s history as stored.
  Future<PlaceHistory> history(String id) async =>
      PlaceHistory(await map.features.places.liveRows(id));

  /// Where the map draws point [id], or null.
  GeoPoint? pointOf(String id) {
    for (final point in map.surface.scene.points) {
      if (point.featureId == id) return point.point;
    }
    return null;
  }

  /// The outline the map draws for area [id], or null.
  List<GeoPoint>? outlineOf(String id) {
    for (final area in map.surface.scene.areas) {
      if (area.featureId == id) return area.parts.first.outer;
    }
    return null;
  }

  /// The camera's moves so far.
  int get cameraMoves => map.surface.camera!.moves.length;
}

String point(GeoPoint p) => toGeoJson(PointGeometry(p));

Finder get box => find.byType(AlertDialog);
Finder get movedLaterButton => find.byKey(const ValueKey('change-moved-later'));
Finder get fixButton => find.byKey(const ValueKey('change-fix'));
Finder get changeDateButton => find.byKey(const ValueKey('change-date'));
Finder get boxCancel =>
    find.descendant(of: box, matching: find.text(ChangeBoxTexts.cancel));
Finder get editBar => find.byKey(const ValueKey('shape-edit-bar'));
Finder get moveBar => find.byKey(const ValueKey('crosshair-bar'));
Finder get yearCard => find.byKey(const ValueKey('map-year-card'));
Finder get yearCardShowToday =>
    find.byKey(const ValueKey('map-year-card-show-today'));
Finder get visitCard => find.byKey(const ValueKey('map-visit-card'));
Finder get visitCardEnd => find.byKey(const ValueKey('map-visit-card-end'));

/// [text] in the box.
Finder inBox(String text) =>
    find.descendant(of: box, matching: find.text(text));

/// The text of the Text keyed [key].
String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

/// The texts keyed [key], or null when none shows.
String? textOrNull(WidgetTester tester, String key) {
  final finder = find.byKey(ValueKey(key));
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder).data;
}

/// The lines that say why an answer isn't offered, in order.
List<String> whyNotLines(WidgetTester tester) {
  final lines = <String>[];
  for (var i = 0; ; i++) {
    final line = textOrNull(tester, 'change-why-not-$i');
    if (line == null) return lines;
    lines.add(line);
  }
}

/// The bar's button [label] (the shape edit's).
Finder barButton(String label) => find.ancestor(
  of: find.descendant(of: editBar, matching: find.text(label)),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

bool enabled(WidgetTester tester, Finder button) =>
    tester.widget<ButtonStyleButton>(button).onPressed != null;

/// Scrolls [finder] into view in the box, and taps it.
Future<void> tapInBox(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Taps the open feature sheet's [button].
Future<void> tapSheetButton(WidgetTester tester, String button) async {
  final target = find.descendant(
    of: find.byType(FeatureSheet),
    matching: find.text(button),
  );
  await tester.scrollUntilVisible(
    target,
    100,
    scrollable: find
        .descendant(
          of: find.byType(FeatureSheet),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

/// Opens feature [id]'s sheet and taps its [button].
Future<void> sheetButton(
  WidgetTester tester,
  FixRanch r,
  String id,
  String button,
) async {
  r.map.surface.tapFeature(id);
  await tester.pumpAndSettle();
  await tapSheetButton(tester, button);
}

/// Drags point [id] to [to] and lets go: the box opens.
Future<void> dragAndLetGo(
  WidgetTester tester,
  FixRanch r,
  String id, [
  GeoPoint? to,
]) async {
  r.map.surface.dragMarker(id, to ?? dragged);
  await tester.pump();
  r.map.surface.endMarkerDrag(id);
  await tester.pumpAndSettle();
}

/// "Move" on point [id], dragged to [to] and let go: the box opens.
Future<void> moveTo(
  WidgetTester tester,
  FixRanch r,
  String id, [
  GeoPoint? to,
]) async {
  await sheetButton(tester, r, id, 'Move');
  await dragAndLetGo(tester, r, id, to);
}

/// "Edit shape" on area [id] (drawn as [area] in the view), its third
/// point dragged, then Save.
Future<void> saveChangedShape(
  WidgetTester tester,
  FixRanch r,
  String id,
  AreaGeometry area,
) async {
  await sheetButton(tester, r, id, 'Edit shape');
  await dragThirdPoint(tester, r, id, area);
  await tester.tap(barButton(DrawingTexts.save));
  await tester.pumpAndSettle();
}

Future<void> dragThirdPoint(
  WidgetTester tester,
  FixRanch r,
  String id,
  AreaGeometry area,
) async {
  r.map.surface.dragVertex(id, 2, [thirdPointMoved(area)]);
  await tester.pump();
}

/// The height of the button whose label is [label] in the box.
double buttonHeight(WidgetTester tester, String label) => tester
    .getSize(
      find.ancestor(
        of: inBox(label),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    )
    .height;

/// Taps a reminder whose route is [property]'s Home.
void tapReminder(FixRanch r, Property property) => r.app.notifications.tap(
  notificationPayload(
    route: '/home?propertyId=${property.id}',
    fireAt: DateTime.utc(2026, 12, 10, 8),
  ),
);

/// The Map route for [featureId] of the ranch on [date].
String link(FixRanch r, String featureId, DateTime date) =>
    AppRoutes.mapFeature(r.home.id, featureId, on: date);

/// The message showing.
String? snackText(WidgetTester tester) {
  final bars = find.byType(SnackBar);
  if (bars.evaluate().isEmpty) return null;
  return (tester.widget<SnackBar>(bars.last).content as Text).data;
}

void main() {
  group('S05-10 AC1: "Change the 2023 map?" after "Move"', () {
    testWidgets('S05-10 AC1: the drag ends on the 2023 map: the box is titled '
        '"Change the 2023 map?" and offers "Fix position" with the dates of '
        'the place shown and the maps that change; the point\'s coordinates '
        'show, and today\'s "It moved" doesn\'t', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      expect(r.pointOf(r.feeder4), f4b);
      await moveTo(tester, r, r.feeder4);

      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('Move Feeder 4 here?'), findsNothing);
      expect(find.byKey(const ValueKey('move-coordinates')), findsOneWidget);
      expect(inBox('Fix position'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2022 to 2023.',
      );
      expect(inBox('It moved'), findsNothing);
      expect(inBox('It was always here.'), findsNothing);
      // Both entries are inside the place's dates.
      expect(
        textOf(tester, 'change-fix-advice'),
        '2 entries from these dates will show Feeder 4 here.',
      );
      expect(await r.rows(r.feeder4), hasLength(3), reason: 'nothing yet');
    });

    for (final (name, sentence, maps) in [
      (
        'Feeder 5',
        'This changes where Feeder 5 was from Jun 14, 2022 until today. '
            "Today's map changes too.",
        "Maps that change: 2022 to 2026, and today's.",
      ),
      (
        'Feeder 6',
        'This changes where Feeder 6 was up to Mar 2, 2024.',
        'Maps that change: 2023 and earlier.',
      ),
      (
        'Feeder 7',
        "This changes where Feeder 7 was in every year, today's map "
            'included.',
        "Maps that change: every year, and today's.",
      ),
    ]) {
      testWidgets('S05-10 AC1: $name: "$sentence" and "$maps"', (tester) async {
        final r = await FixRanch.make();
        await r.open(tester);
        await moveTo(tester, r, r.id(name));
        expect(inBox('Change the 2023 map?'), findsOneWidget);
        expect(textOf(tester, 'change-fix-sentence'), sentence);
        expect(textOf(tester, 'change-fix-maps'), maps);
      });
    }
  });

  group('S05-10 AC2: "It moved later"', () {
    testWidgets('S05-10 AC2: the place runs past 2023: "It moved later" is '
        'offered first, with its line, the dates it changes, that later dates '
        'don\'t change, the maps that change and "Change date"', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      expect(inBox('It moved later'), findsOneWidget);
      expect(
        tester.getTopLeft(movedLaterButton).dy,
        lessThan(tester.getTopLeft(fixButton).dy),
      );
      expect(
        textOf(tester, 'change-moved-later-line'),
        'It was here until it moved on Jan 1, 2024.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 4 was from Jun 14, 2022 to Dec 31, 2023. '
        'From Jan 1, 2024 nothing changes.',
      );
      expect(
        textOf(tester, 'change-moved-later-maps'),
        'Maps that change: 2022 to 2023.',
      );
      expect(
        textOf(tester, 'change-moved-later-advice'),
        '1 entry from these dates will show Feeder 4 here.',
      );
      expect(inBox('Change date'), findsOneWidget);
      expect(whyNotLines(tester), isEmpty);
    });

    testWidgets('S05-10 AC2: "Change date" offers Jan 1, 2024 to the place\'s '
        'last day, with the helper; the lines follow the date chosen and "It '
        'moved later" writes from it', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, changeDateButton);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2024));
      expect(picker.lastDate, DateTime(2024, 3, 2));
      expect(picker.initialDate, DateTime(2024));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(
        textOf(tester, 'change-moved-later-line'),
        'It was here until it moved on Jan 15, 2024.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 4 was from Jun 14, 2022 to Jan 14, 2024. '
        'From Jan 15, 2024 nothing changes.',
      );
      await tapInBox(tester, movedLaterButton);
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(dragged)),
        ('2024-01-15', point(f4b)),
        ('2024-03-03', point(f4c)),
      ]);
    });

    // Changed on 2026-12-07 by S05-28 AC3: today, the picker's last day, is
    // read from the ranch's clock in the zone the test runs in (D2), where
    // it was Nov 28, 2026, which is Nov 29 east of UTC+9. The clock and the
    // assertions are as they were.
    testWidgets('S05-10 AC2: for a place until today, "Change date" runs to '
        'today', (tester) async {
      final r = await FixRanch.make();
      final today = localDate(r.map.app.now);
      await r.open(tester);
      await moveTo(tester, r, r.id('Feeder 5'));
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 5 was from Jun 14, 2022 to Dec 31, 2023. '
        'From Jan 1, 2024 nothing changes.',
      );
      await tapInBox(tester, changeDateButton);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2024));
      expect(picker.lastDate, DateTime(today.year, today.month, today.day));
    });

    testWidgets('S05-10 AC2: a place that ended inside 2023 (removed on Jun '
        '2, 2023): no "It moved later", and the line that says why, then "To '
        'change that, use "Where it\'s been"."', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.id('Feeder 8'));
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('It moved later'), findsNothing);
      expect(inBox('Change date'), findsNothing);
      expect(inBox('Fix position'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 8 was up to Jun 1, 2023.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2023 and earlier.',
      );
      expect(whyNotLines(tester), [
        "Feeder 8 was removed on Jun 2, 2023, so it didn't move after that.",
        'To change that, use "Where it\'s been".',
      ]);
    });
  });

  group('S05-10 AC3: after "It moved later"', () {
    testWidgets('S05-10 AC3: 2023 and 2022 show the new place; 2024, today\'s '
        'map and the derived column are unchanged; on a date before the move '
        'the new place, after it the old one', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      final derived = (await r.map.row(r.feeder4)).geometry;
      expect(derived, point(f4c));
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, movedLaterButton);

      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(dragged)),
        ('2024-01-01', point(f4b)),
        ('2024-03-03', point(f4c)),
      ]);
      expect(r.pointOf(r.feeder4), dragged);
      expect((await r.map.row(r.feeder4)).geometry, derived);
      for (final (year, at) in [
        (2022, dragged),
        (2024, f4c),
        (null, f4c),
        (2021, f4a),
      ]) {
        await r.show(year);
        await tester.pumpAndSettle();
        expect(r.pointOf(r.feeder4), at, reason: '$year');
      }
      await r.show(2023);
      await tester.pumpAndSettle();
      // Before the move: the new place, which the 2023 map has too.
      await goTo(tester, link(r, r.feeder4, DateTime.utc(2023, 12, 31)));
      expect(r.pointOf(r.feeder4), dragged);
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      // After it: the old place, on a visit.
      await goTo(tester, link(r, r.feeder4, DateTime.utc(2024, 1, 1)));
      expect(visitCard, findsOneWidget);
      expect(r.pointOf(r.feeder4), f4b);
    });
  });

  group('S05-10 AC4: after "Fix position"', () {
    testWidgets('S05-10 AC4: every date the box named shows the new place and '
        'no other date does; the year maps follow', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, fixButton);

      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(dragged)),
        ('2024-03-03', point(f4c)),
      ]);
      // Day by day, from 2020 to today: the named dates, and only they.
      final h = await r.history(r.feeder4);
      final first = DateTime.utc(2022, 6, 14);
      final last = DateTime.utc(2024, 3, 2);
      for (
        var day = DateTime.utc(2020);
        !day.isAfter(DateTime.utc(2026, 11, 28));
        day = addDays(day, 1)
      ) {
        final named = !day.isBefore(first) && !day.isAfter(last);
        final shape = h.onDate(day)!.shape;
        expect(shape == PointGeometry(dragged), named, reason: '$day');
      }
      expect(r.pointOf(r.feeder4), dragged);
      for (final (year, at) in [
        (2021, f4a),
        (2022, dragged),
        (2024, f4c),
        (null, f4c),
      ]) {
        await r.show(year);
        await tester.pumpAndSettle();
        expect(r.pointOf(r.feeder4), at, reason: '$year');
      }
    });
  });

  group('S05-10 AC5: a feature that moved within the year', () {
    testWidgets('S05-10 AC5: "Move" changes the later place, and the box '
        'names its dates "from Jun 14, 2023 …"', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      final feeder9 = r.id('Feeder 9');
      expect(r.pointOf(feeder9), gp(30.78, -98.72));
      await moveTo(tester, r, feeder9);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 9 was from Jun 14, 2023 until today. '
        "Today's map changes too.",
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 9 was from Jun 14, 2023 to Dec 31, 2023. '
        'From Jan 1, 2024 nothing changes.',
      );
      await tapInBox(tester, fixButton);
      expect(await r.rows(feeder9), [
        (null, point(gp(30.78, -98.71))),
        ('2023-06-14', point(dragged)),
      ]);
    });
  });

  group('S05-10 AC6: "Edit shape" on a past year', () {
    testWidgets('S05-10 AC6: Save with the shape changed asks "Change the '
        '2023 map?" with "It changed later" or "Fix the outline", "the shape '
        'of Food plot 2" in each sentence; nothing is written while it '
        'shows', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      expect(r.outlineOf(r.plot2), plot2a.parts.first.outer);
      await saveChangedShape(tester, r, r.plot2, plot2a);

      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('Save the new shape of Food plot 2?'), findsNothing);
      expect(inBox('It changed later'), findsOneWidget);
      expect(inBox('Fix the outline'), findsOneWidget);
      expect(
        textOf(tester, 'change-moved-later-line'),
        'It had this shape until it changed on Jan 1, 2024.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes the shape of Food plot 2 from Jun 14, 2022 to Dec 31, '
        '2023. From Jan 1, 2024 nothing changes.',
      );
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes the shape of Food plot 2 from Jun 14, 2022 to Mar 2, '
        '2024.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2022 to 2023.',
      );
      expect(editBar, findsOneWidget);
      expect(await r.rows(r.plot2), [
        ('2022-06-14', toGeoJson(plot2a)),
        ('2024-03-03', toGeoJson(plot2b)),
      ]);
    });

    testWidgets('S05-10 AC6: "It changed later" writes the shape up to Dec '
        '31, 2023; today\'s shape and 2024\'s stay', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2, plot2a);
      await tapInBox(tester, movedLaterButton);
      expect(await r.rows(r.plot2), [
        ('2022-06-14', toGeoJson(withThirdMoved(plot2a))),
        ('2024-01-01', toGeoJson(plot2a)),
        ('2024-03-03', toGeoJson(plot2b)),
      ]);
      expect(editBar, findsNothing);
      expect((await r.map.row(r.plot2)).geometry, toGeoJson(plot2b));
    });

    testWidgets('S05-10 AC6: an unchanged shape saves as today: no box, '
        'nothing written', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await sheetButton(tester, r, r.plot2, 'Edit shape');
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(editBar, findsNothing);
      expect(await r.rows(r.plot2), hasLength(2));
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('S05-10 AC7: the view stays, and a message repeats the dates', () {
    testWidgets('S05-10 AC7: "It moved later": "Feeder 4 was here until Dec '
        '31, 2023."; the map stays on 2023 and the camera doesn\'t move', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      final moves = r.cameraMoves;
      await tapInBox(tester, movedLaterButton);
      expect(snackText(tester), 'Feeder 4 was here until Dec 31, 2023.');
      expect(yearCard, findsOneWidget);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(r.cameraMoves, moves);
      expect(moveBar, findsNothing);
      expect((await MapFilterStore(r.app.settings).load(r.home.id)).year, 2023);
    });

    testWidgets('S05-10 AC7: "Fix position": "Fixed where Feeder 4 was from '
        'Jun 14, 2022 to Mar 2, 2024."', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      final moves = r.cameraMoves;
      await tapInBox(tester, fixButton);
      expect(
        snackText(tester),
        'Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(r.cameraMoves, moves);
    });

    testWidgets('S05-10 AC7: "It changed later": "Food plot 2 had this shape '
        'until Dec 31, 2023."; "Fix the outline": "Fixed the shape of Food '
        'plot 2 from Jun 14, 2022 to Mar 2, 2024."', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2, plot2a);
      final moves = r.cameraMoves;
      await tapInBox(tester, movedLaterButton);
      expect(
        snackText(tester),
        'Food plot 2 had this shape until Dec 31, 2023.',
      );
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(r.cameraMoves, moves);

      // The shape 2023 now shows, edited again and fixed.
      final now2023 = withThirdMoved(plot2a);
      await saveChangedShape(tester, r, r.plot2, now2023);
      await tapInBox(tester, fixButton);
      expect(
        snackText(tester),
        'Fixed the shape of Food plot 2 from Jun 14, 2022 to Dec 31, 2023.',
      );
      expect(r.cameraMoves, moves);
    });

    testWidgets('S05-10 AC7: today\'s map says nothing more than today after '
        '"It moved" and "Fix position" (S05-4)', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester, year: null);
      await moveTo(tester, r, r.feeder4);
      expect(inBox('Move Feeder 4 here?'), findsOneWidget);
      await tapInBox(tester, fixButton);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('S05-10 AC8: the map on a date', () {
    testWidgets('S05-10 AC8: "Move" on a visit to Feb 3, 2023: "Move Feeder 4 '
        'here?" with "Fix position" alone, the dates of the place shown and '
        'the maps that change; saved, the visit stays and the message names '
        'the dates', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester, year: null);
      await goTo(tester, link(r, r.feeder4, DateTime.utc(2023, 2, 3)));
      expect(visitCard, findsOneWidget);
      expect(r.pointOf(r.feeder4), f4b);
      await tapSheetButton(tester, 'Move');
      await dragAndLetGo(tester, r, r.feeder4);

      expect(inBox('Move Feeder 4 here?'), findsOneWidget);
      expect(inBox('Change the 2023 map?'), findsNothing);
      expect(inBox('Fix position'), findsOneWidget);
      expect(inBox('It moved'), findsNothing);
      expect(inBox('It moved later'), findsNothing);
      expect(inBox('Change date'), findsNothing);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2022 to 2023.',
      );
      expect(buttonHeight(tester, 'Fix position'), greaterThanOrEqualTo(48));
      final moves = r.cameraMoves;
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(dragged)),
        ('2024-03-03', point(f4c)),
      ]);
      expect(visitCard, findsOneWidget);
      expect(r.pointOf(r.feeder4), dragged);
      expect(r.cameraMoves, moves);
      expect(
        snackText(tester),
        'Fixed where Feeder 4 was from Jun 14, 2022 to Mar 2, 2024.',
      );
    });

    testWidgets('S05-10 AC8: "Edit shape" on a visit: "Save the new shape of '
        'Food plot 2?" with "Fix the outline" alone', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester, year: null);
      await goTo(tester, link(r, r.plot2, DateTime.utc(2023, 2, 3)));
      expect(visitCard, findsOneWidget);
      await tapSheetButton(tester, 'Edit shape');
      await dragThirdPoint(tester, r, r.plot2, plot2a);
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();

      expect(inBox('Save the new shape of Food plot 2?'), findsOneWidget);
      expect(inBox('Fix the outline'), findsOneWidget);
      expect(inBox('It changed'), findsNothing);
      expect(inBox('It changed later'), findsNothing);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes the shape of Food plot 2 from Jun 14, 2022 to Mar 2, '
        '2024.',
      );
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.plot2), [
        ('2022-06-14', toGeoJson(withThirdMoved(plot2a))),
        ('2024-03-03', toGeoJson(plot2b)),
      ]);
      expect(
        snackText(tester),
        'Fixed the shape of Food plot 2 from Jun 14, 2022 to Mar 2, 2024.',
      );
      expect(visitCard, findsOneWidget);
    });

    // S05-6 builds "Where it's been"; these pin the boxes it opens.
    for (final (name, view, title) in [
      ("today's map", MapShown.today, 'Move Feeder 4 here?'),
      ('the 2023 map', const MapShown.year(2023), 'Change the 2023 map?'),
      ('a date', MapShown.on(DateTime.utc(2023, 2, 3)), 'Move Feeder 4 here?'),
    ]) {
      testWidgets('S05-10 AC8: started from "Where it\'s been" on $name: '
          '"$title" with "Fix position" alone', (tester) async {
        final r = await FixRanch.make();
        final h = await r.history(r.feeder4);
        final question = PlaceQuestion(
          shown: h.shownIn(view) ?? h.inYear(2023)!,
          view: view,
          today: DateTime.utc(2026, 11, 28),
          addedOn: DateTime.utc(2026, 5, 1),
        );
        await _pumpBox(
          tester,
          r,
          MovePointDialog(
            name: 'Feeder 4',
            to: dragged,
            featureId: r.feeder4,
            question: question,
            fixOnly: true,
          ),
        );
        expect(inBox(title), findsOneWidget);
        expect(inBox('Fix position'), findsOneWidget);
        expect(inBox('It moved'), findsNothing);
        expect(inBox('It moved later'), findsNothing);
        expect(inBox('Change date'), findsNothing);
        expect(whyNotLines(tester), isEmpty);
        expect(find.byKey(const ValueKey('change-fix-sentence')), findsOne);
        expect(find.byKey(const ValueKey('change-fix-maps')), findsOne);
      });
    }

    testWidgets('S05-10 AC8: "Edit shape" started from "Where it\'s been" on '
        'a past year: "Change the 2023 map?" with "Fix the outline" alone', (
      tester,
    ) async {
      final r = await FixRanch.make();
      final h = await r.history(r.plot2);
      await _pumpBox(
        tester,
        r,
        ShapeChangeDialog(
          name: 'Food plot 2',
          featureId: r.plot2,
          kind: GeometryKind.area,
          question: PlaceQuestion(
            shown: h.inYear(2023)!,
            view: const MapShown.year(2023),
            today: DateTime.utc(2026, 11, 28),
          ),
          fixOnly: true,
        ),
      );
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('Fix the outline'), findsOneWidget);
      expect(inBox('It changed later'), findsNothing);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes the shape of Food plot 2 from Jun 14, 2022 to Mar 2, '
        '2024.',
      );
    });
  });

  group('S05-10 AC9: the boxes follow S05-4 AC6 and AC7, S04-43 and S05-20 '
      'AC9', () {
    test('S05-10 AC9: each new box has a row on S04-43\'s guard list', () {
      final rows = {for (final s in barSurfaces) s.name: s.scanKey};
      const move =
          'dialog features/map/map_screen.dart _PropertyMapState._confirmMove';
      const save =
          'dialog features/map/map_screen.dart _PropertyMapState._saveEdit';
      expect(
        rows['"Change the 2023 map?" after "Move" on a past year (S05-10 '
            'AC1)'],
        move,
      );
      expect(
        rows['"Change the 2023 map?" after "Edit shape"\'s Save on a past '
            'year (S05-10 AC6)'],
        save,
      );
      expect(
        rows['"Move Feeder 4 here?" with "Fix position" alone, on a date '
            '(S05-10 AC8)'],
        move,
      );
      expect(
        rows['"Save the new shape of Food plot 2?" with "Fix the outline" '
            'alone, on a date (S05-10 AC8)'],
        save,
      );
    });

    testWidgets('S05-10 AC9: every button of the past year\'s boxes is at '
        'least 48 dp', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      for (final label in [
        'It moved later',
        'Fix position',
        'Change date',
        'Cancel',
      ]) {
        expect(
          buttonHeight(tester, label),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
      await tapInBox(tester, boxCancel);
      await r.show(2023);
      await tester.pumpAndSettle();
      // The move is still running; end it, then the shape's box.
      await tester.tap(
        find.descendant(of: moveBar, matching: find.text(MoveTexts.cancel)),
      );
      await tester.pumpAndSettle();
      await saveChangedShape(tester, r, r.plot2, plot2a);
      for (final label in [
        'It changed later',
        'Fix the outline',
        'Change date',
        'Cancel',
      ]) {
        expect(
          buttonHeight(tester, label),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });

    testWidgets('S05-10 AC9 (S05-4 AC6): another property becomes current '
        'under the open box: its answer writes nothing', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await r.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      await tapInBox(tester, movedLaterButton);
      expect(box, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(await r.rows(r.feeder4), hasLength(3));
    });

    testWidgets('S05-10 AC9 (S05-4 AC6): another property becomes current '
        'under "Change date"\'s picker: the date and the answer are dropped', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, changeDateButton);
      await r.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapInBox(tester, movedLaterButton);
      expect(await r.rows(r.feeder4), hasLength(3));
    });

    testWidgets('S05-10 AC9 (D44): the view changes under the open box (the '
        'saved year, by another way): its answer writes nothing', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await r.show(2022);
      await tester.pumpAndSettle();
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(f4b)),
        ('2024-03-03', point(f4c)),
      ]);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final shape in [false, true]) {
      testWidgets('S05-10 AC9 (S05-4 AC6, S05-20 AC3): a reminder for Creek '
          'Place over the ${shape ? "Save" : "Move"} box asks S05-20\'s '
          'question; "Discard" closes both, Creek Place is current and '
          'nothing is written', (tester) async {
        final r = await FixRanch.make();
        await r.open(tester);
        if (shape) {
          await saveChangedShape(tester, r, r.plot2, plot2a);
        } else {
          await moveTo(tester, r, r.feeder4);
        }
        tapReminder(r, r.creek);
        await tester.pumpAndSettle();
        expect(
          toolDiscardTitled(
            shape
                ? 'Discard changes to the shape of Food plot 2 on Home Ranch?'
                : 'Discard the move of Feeder 4 on Home Ranch?',
          ),
          findsOneWidget,
        );
        expect(inBox('Change the 2023 map?'), findsOneWidget);
        await answerToolQuestion(tester, discard: true);
        expect(box, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(await r.rows(r.feeder4), hasLength(3));
        expect(await r.rows(r.plot2), hasLength(2));
      });
    }

    testWidgets('S05-10 AC9 (S05-4 AC7): "Cancel" on the Save box goes back to '
        'the edit with its moves, still changed; Save is off only while the '
        'write runs', (tester) async {
      final r = await FixRanch.make();
      final features = GatedPlacesFeatures(r.db, clock: r.app.clock);
      await r.open(tester, features: features);
      await saveChangedShape(tester, r, r.plot2, plot2a);
      expect(enabled(tester, barButton(DrawingTexts.save)), isTrue);
      await tapInBox(tester, boxCancel);
      expect(box, findsNothing);
      expect(editBar, findsOneWidget);
      expect(
        r.map.surface.scene.handles.map((h) => h.point),
        contains(thirdPointMoved(plot2a)),
      );
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isTrue);

      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      features.places.hold();
      await tester.ensureVisible(movedLaterButton);
      await tester.pumpAndSettle();
      await tester.tap(movedLaterButton);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(enabled(tester, barButton(DrawingTexts.save)), isFalse);
      // While "It changed later" writes, the edit holds nothing unsaved
      // (S05-20 AC5): another property would ask nothing.
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isFalse);
      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      expect(await r.rows(r.plot2), hasLength(3));
    });

    testWidgets('S05-10 AC9 (S05-20 AC5): while "It moved later" writes, the '
        'move holds nothing unsaved', (tester) async {
      final r = await FixRanch.make();
      final features = GatedPlacesFeatures(r.db, clock: r.app.clock);
      await r.open(tester, features: features);
      await moveTo(tester, r, r.feeder4);
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isTrue);
      features.places.hold();
      await tester.ensureVisible(movedLaterButton);
      await tester.pumpAndSettle();
      await tester.tap(movedLaterButton);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isFalse);
      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(await r.rows(r.feeder4), hasLength(4));
    });

    for (final keep in [true, false]) {
      testWidgets('S05-10 AC9 (S05-20 AC9): the year card\'s "Show today" '
          'while a dragged "Move" holds unsaved work asks first; '
          '"${keep ? "Keep editing" : "Discard"}"', (tester) async {
        final r = await FixRanch.make();
        await r.open(tester);
        await sheetButton(tester, r, r.feeder4, 'Move');
        r.map.surface.dragMarker(r.feeder4, dragged);
        await tester.pump();
        await tester.tap(yearCardShowToday);
        await tester.pumpAndSettle();
        expect(
          toolDiscardTitled('Discard the move of Feeder 4 on Home Ranch?'),
          findsOneWidget,
        );
        await answerToolQuestion(tester, discard: !keep);
        if (keep) {
          expect(find.text('Showing the 2023 map'), findsOneWidget);
          expect(moveBar, findsOneWidget);
          expect(r.pointOf(r.feeder4), dragged);
          expect(
            (await MapFilterStore(r.app.settings).load(r.home.id)).year,
            2023,
          );
        } else {
          expect(yearCard, findsNothing);
          expect(moveBar, findsNothing);
          expect(r.pointOf(r.feeder4), f4c);
          expect(
            (await MapFilterStore(r.app.settings).load(r.home.id)).year,
            isNull,
          );
        }
        expect(await r.rows(r.feeder4), hasLength(3));
      });
    }

    testWidgets('S05-10 AC9 (S05-20 AC9): the year card\'s "Show today" while '
        'a changed "Edit shape" runs asks first', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await sheetButton(tester, r, r.plot2, 'Edit shape');
      await dragThirdPoint(tester, r, r.plot2, plot2a);
      await tester.tap(yearCardShowToday);
      await tester.pumpAndSettle();
      expect(
        toolDiscardTitled(
          'Discard changes to the shape of Food plot 2 on Home Ranch?',
        ),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: false);
      expect(editBar, findsOneWidget);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
    });

    for (final keep in [true, false]) {
      testWidgets('S05-10 AC9 (S05-20 AC9): the visit card\'s button while a '
          'tool holds unsaved work asks first; '
          '"${keep ? "Keep editing" : "Discard"}"', (tester) async {
        final r = await FixRanch.make();
        await r.open(tester, year: null);
        await goTo(tester, link(r, r.plot2, DateTime.utc(2023, 2, 3)));
        await tapSheetButton(tester, 'Edit shape');
        await dragThirdPoint(tester, r, r.plot2, plot2a);
        await tester.tap(visitCardEnd);
        await tester.pumpAndSettle();
        expect(
          toolDiscardTitled(
            'Discard changes to the shape of Food plot 2 on Home Ranch?',
          ),
          findsOneWidget,
        );
        await answerToolQuestion(tester, discard: !keep);
        expect(visitCard, keep ? findsOneWidget : findsNothing);
        expect(editBar, keep ? findsOneWidget : findsNothing);
        expect(await r.rows(r.plot2), [
          ('2022-06-14', toGeoJson(plot2a)),
          ('2024-03-03', toGeoJson(plot2b)),
        ]);
      });
    }
  });

  group('S05-10 AC10: the dates changed while the box was open (D40)', () {
    testWidgets('S05-10 AC10: "It moved later" is refused: "The point '
        'couldn\'t be moved.", nothing changes, the move goes on with the '
        'drag kept, and the next box names the dates as stored now', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      // Another phone's change, as sync could bring it (design 6.10).
      await r.db.customStatement(
        "UPDATE map_feature_placements SET effective_from = '2022-07-01' "
        "WHERE map_feature_id = ? AND effective_from = '2022-06-14'",
        [r.feeder4],
      );
      r.db.markTablesUpdated([r.db.mapFeaturePlacements]);
      await tester.pumpAndSettle();
      await tapInBox(tester, movedLaterButton);

      expect(snackText(tester), "The point couldn't be moved.");
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-07-01', point(f4b)),
        ('2024-03-03', point(f4c)),
      ]);
      expect(moveBar, findsOneWidget);
      expect(r.pointOf(r.feeder4), dragged);
      expect(find.text('Showing the 2023 map'), findsOneWidget);

      await dragAndLetGo(tester, r, r.feeder4);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 4 was from Jul 1, 2022 to Mar 2, 2024.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 4 was from Jul 1, 2022 to Dec 31, 2023. '
        'From Jan 1, 2024 nothing changes.',
      );
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-07-01', point(dragged)),
        ('2024-03-03', point(f4c)),
      ]);
    });

    testWidgets('S05-10 AC10: "Fix the outline" is refused: "The shape '
        'couldn\'t be saved.", nothing changes, the edit goes on with its '
        'moves, and the next box names the dates as stored now', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2, plot2a);
      await r.db.customStatement(
        "UPDATE map_feature_placements SET effective_from = '2024-04-04' "
        "WHERE map_feature_id = ? AND effective_from = '2024-03-03'",
        [r.plot2],
      );
      r.db.markTablesUpdated([r.db.mapFeaturePlacements]);
      await tester.pumpAndSettle();
      await tapInBox(tester, fixButton);

      expect(snackText(tester), "The shape couldn't be saved.");
      expect(await r.rows(r.plot2), [
        ('2022-06-14', toGeoJson(plot2a)),
        ('2024-04-04', toGeoJson(plot2b)),
      ]);
      expect(editBar, findsOneWidget);
      expect(enabled(tester, barButton(DrawingTexts.save)), isTrue);
      expect(
        r.map.surface.scene.handles.map((h) => h.point),
        contains(thirdPointMoved(plot2a)),
      );
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes the shape of Food plot 2 from Jun 14, 2022 to Apr 3, '
        '2024.',
      );
    });

    for (final (name, error) in <(String, Object)>[
      ('an Exception', Exception('disk full')),
      ('a WriteRefused', const WriteRefused(WriteRefusalReason.changed)),
    ]) {
      testWidgets('S05-10 AC10 (S05-4 AC6): "Fix position" on a date refused '
          'with $name: the tool\'s message, the visit and the drag kept', (
        tester,
      ) async {
        final r = await FixRanch.make();
        final features = GatedPlacesFeatures(r.db, clock: r.app.clock);
        features.places.error = error;
        await r.open(tester, year: null, features: features);
        await goTo(tester, link(r, r.feeder4, DateTime.utc(2023, 2, 3)));
        await tapSheetButton(tester, 'Move');
        await dragAndLetGo(tester, r, r.feeder4);
        await tapInBox(tester, fixButton);
        expect(features.places.writes, 1);
        expect(snackText(tester), "The point couldn't be moved.");
        expect(visitCard, findsOneWidget);
        expect(moveBar, findsOneWidget);
        expect(r.pointOf(r.feeder4), dragged);
        expect(await r.rows(r.feeder4), hasLength(3));
      });
    }
  });

  group('S05-10 AC12: a place shown that ends on Dec 31 before a move on '
      'Jan 1', () {
    testWidgets('S05-10 AC12: a point: "Fix position" with "Feeder 10 moved '
        'on Jan 1, 2024, so 2023 was its last year here.", then the closing '
        'line once', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      final feeder10 = r.id('Feeder 10');
      expect(r.pointOf(feeder10), gp(30.79, -98.71));
      await moveTo(tester, r, feeder10);
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('It moved later'), findsNothing);
      expect(inBox('Fix position'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 10 was up to Dec 31, 2023.',
      );
      expect(whyNotLines(tester), [
        'Feeder 10 moved on Jan 1, 2024, so 2023 was its last year here.',
        'To change that, use "Where it\'s been".',
      ]);
      expect(
        find.descendant(
          of: box,
          matching: find.text('To change that, use "Where it\'s been".'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S05-10 AC12: an area: "Food plot 3 changed on Jan 1, 2024, '
        'so 2023 was its last year with this shape."', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.id('Food plot 3'), square(30.10));
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(inBox('It changed later'), findsNothing);
      expect(whyNotLines(tester), [
        'Food plot 3 changed on Jan 1, 2024, so 2023 was its last year with '
            'this shape.',
        'To change that, use "Where it\'s been".',
      ]);
    });
  });

  group('S05-10: the sheet on a past year and on a date', () {
    // S05-5 (2026-12-06): the sheet's "Delete" is now "Remove", still off
    // here until S05-14.
    // Changed on 2026-12-07 by S05-14, which turns "Remove" on on a past
    // year, so no feature's sheet there has every tool off and "This map
    // can't be changed yet." is gone. Was "S05-10: "Move" and "Edit shape"
    // are on and "Remove" is off; a feature with neither keeps "This map
    // can't be changed yet."", expecting "Remove" off for both features
    // and the line for the area of two parts.
    testWidgets('S05-10, S05-14: "Move", "Edit shape" and "Remove" are on; a '
        'feature with neither "Move" nor "Edit shape" has "Remove" on, and '
        'no sheet says "This map can\'t be changed yet."', (tester) async {
      final r = await FixRanch.make();
      final twoParts = await r.map.add(
        r.home.id,
        'Food plot 9',
        AreaGeometry([square(30.3).parts.first, square(30.4).parts.first]),
      );
      await r.open(tester);
      Finder button(String label) => find.descendant(
        of: find.byType(FeatureSheet),
        matching: find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      r.map.surface.tapFeature(r.feeder4);
      await tester.pumpAndSettle();
      expect(enabled(tester, button('Move')), isTrue);
      expect(enabled(tester, button('Edit')), isTrue);
      expect(find.text("This map can't be changed yet."), findsNothing);
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      r.map.surface.tapFeature(twoParts.info.id);
      await tester.pumpAndSettle();
      expect(button('Move'), findsNothing);
      expect(button('Edit shape'), findsNothing);
      expect(enabled(tester, button('Edit')), isTrue);
      expect(find.text("This map can't be changed yet."), findsNothing);
    });
  });

  group('QA S05-10 (round 11)', () {
    testWidgets('QA S05-10 AC9 (round 11, D05-6): on the 2023 map, "Cancel", '
        'Back and a tap outside "Change the 2023 map?" put the point back and '
        'keep moving, with nothing left to ask about', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await sheetButton(tester, r, r.feeder4, 'Move');
      for (final close in ['Cancel', 'back', 'outside']) {
        await dragAndLetGo(tester, r, r.feeder4);
        expect(inBox('Change the 2023 map?'), findsOneWidget, reason: close);
        switch (close) {
          case 'Cancel':
            await tapInBox(tester, boxCancel);
          case 'back':
            await tester.binding.handlePopRoute();
          default:
            await tester.tapAt(const Offset(5, 5));
        }
        await tester.pumpAndSettle();
        expect(box, findsNothing, reason: close);
        expect(moveBar, findsOneWidget, reason: close);
        expect(r.pointOf(r.feeder4), f4b, reason: close);
        expect(toolGuardsOf(tester).asksFor(r.creek.id), isFalse);
      }
      expect(await r.rows(r.feeder4), hasLength(3));
    });

    testWidgets('QA S05-10 AC9 (round 11, D05-6, S05-20 AC4): a reminder for '
        'Home Ranch itself over "Change the 2023 map?" asks nothing and Home '
        'shows; back on the Map tab the 2023 map shows "Move" with the drag, '
        'still unsaved, and letting go asks the same box again', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      tapReminder(r, r.home);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await openMapTab(tester);
      expect(find.text('Showing the 2023 map'), findsOneWidget);
      expect(moveBar, findsOneWidget);
      expect(r.pointOf(r.feeder4), dragged);
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isTrue);
      expect(await r.rows(r.feeder4), hasLength(3));
      r.map.surface.endMarkerDrag(r.feeder4);
      await tester.pumpAndSettle();
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      await tapInBox(tester, movedLaterButton);
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(dragged)),
        ('2024-01-01', point(f4b)),
        ('2024-03-03', point(f4c)),
      ]);
    });

    testWidgets('QA S05-10 AC9 (round 11, S05-4 AC7, S05-20 AC4): a reminder '
        'for Home Ranch itself over the 2023 Save box asks nothing; back on '
        'the Map tab the edit is there with its moves, and Save asks again', (
      tester,
    ) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2, plot2a);
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      tapReminder(r, r.home);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      await openMapTab(tester);
      expect(editBar, findsOneWidget);
      expect(
        r.map.surface.scene.handles.map((h) => h.point),
        contains(thirdPointMoved(plot2a)),
      );
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      expect(inBox('Change the 2023 map?'), findsOneWidget);
      expect(await r.rows(r.plot2), hasLength(2));
    });

    testWidgets('QA S05-10 AC1, AC2, AC3, AC7 (round 11): on the 2024 map, '
        'whose place runs from Mar 3, 2024 until today, the box names a '
        'first day until today and "Today\'s map changes too."; "It moved '
        'later" from Jan 1, 2025 changes only 2024; written, today\'s map, '
        '2025 and the derived column are unchanged', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester, year: 2024);
      expect(r.pointOf(r.feeder4), f4c);
      await moveTo(tester, r, r.feeder4);
      expect(inBox('Change the 2024 map?'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 4 was from Mar 3, 2024 until today. '
        "Today's map changes too.",
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        "Maps that change: 2024 to 2026, and today's.",
      );
      expect(
        textOf(tester, 'change-moved-later-line'),
        'It was here until it moved on Jan 1, 2025.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 4 was from Mar 3, 2024 to Dec 31, 2024. '
        'From Jan 1, 2025 nothing changes.',
      );
      expect(
        textOf(tester, 'change-moved-later-maps'),
        'Maps that change: 2024.',
      );
      await tapInBox(tester, movedLaterButton);
      expect(snackText(tester), 'Feeder 4 was here until Dec 31, 2024.');
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(f4b)),
        ('2024-03-03', point(dragged)),
        ('2025-01-01', point(f4c)),
      ]);
      expect((await r.map.row(r.feeder4)).geometry, point(f4c));
      expect(r.pointOf(r.feeder4), dragged);
      for (final (year, at) in [(2025, f4c), (null, f4c), (2023, f4b)]) {
        await r.show(year);
        await tester.pumpAndSettle();
        expect(r.pointOf(r.feeder4), at, reason: '$year');
      }
    });

    testWidgets('QA S05-10 AC1, AC2 (round 11): on the 2021 map, the first '
        'place (from the beginning to Jun 13, 2022): "up to Jun 13, 2022", '
        '"2021 and earlier", and "Change date" from Jan 1, 2022 to Jun 13, '
        '2022', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester, year: 2021);
      expect(r.pointOf(r.feeder4), f4a);
      await moveTo(tester, r, r.feeder4);
      expect(inBox('Change the 2021 map?'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 4 was up to Jun 13, 2022.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2021 and earlier.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 4 was up to Dec 31, 2021. From Jan 1, 2022 '
        'nothing changes.',
      );
      await tapInBox(tester, changeDateButton);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2022));
      expect(picker.lastDate, DateTime(2022, 6, 13));
    });

    testWidgets('QA S05-10 AC2, AC7 (round 11): "Change date" to the place\'s '
        'last day, Mar 2, 2024: "It moved later" leaves the old place for '
        'that one day; the message says "until Mar 1, 2024", and the 2024 '
        'map and today\'s are unchanged', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, changeDateButton);
      await tester.tap(find.byTooltip('Switch to input'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(DatePickerDialog),
          matching: find.byType(TextField),
        ),
        '03/02/2024',
      );
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(
        textOf(tester, 'change-moved-later-line'),
        'It was here until it moved on Mar 2, 2024.',
      );
      expect(
        textOf(tester, 'change-moved-later-sentence'),
        'This changes where Feeder 4 was from Jun 14, 2022 to Mar 1, 2024. '
        'From Mar 2, 2024 nothing changes.',
      );
      await tapInBox(tester, movedLaterButton);
      expect(snackText(tester), 'Feeder 4 was here until Mar 1, 2024.');
      expect(await r.rows(r.feeder4), [
        (null, point(f4a)),
        ('2022-06-14', point(dragged)),
        ('2024-03-02', point(f4b)),
        ('2024-03-03', point(f4c)),
      ]);
      final h = await r.history(r.feeder4);
      expect(h.onDate(DateTime.utc(2024, 3, 1))!.shape, PointGeometry(dragged));
      expect(h.onDate(DateTime.utc(2024, 3, 2))!.shape, PointGeometry(f4b));
      expect(h.inYear(2024)!.shape, PointGeometry(f4c));
      expect(h.today!.shape, PointGeometry(f4c));
    });

    testWidgets('QA S05-10 AC9 (round 11, S05-20 AC9): the visit card\'s '
        'button while a dragged "Move" holds unsaved work asks first; "Keep '
        'editing" keeps the visit and the drag', (tester) async {
      final r = await FixRanch.make();
      await r.open(tester, year: null);
      await goTo(tester, link(r, r.feeder4, DateTime.utc(2023, 2, 3)));
      await tapSheetButton(tester, 'Move');
      r.map.surface.dragMarker(r.feeder4, dragged);
      await tester.pump();
      await tester.tap(visitCardEnd);
      await tester.pumpAndSettle();
      expect(
        toolDiscardTitled('Discard the move of Feeder 4 on Home Ranch?'),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: false);
      expect(visitCard, findsOneWidget);
      expect(moveBar, findsOneWidget);
      expect(r.pointOf(r.feeder4), dragged);
      expect(await r.rows(r.feeder4), hasLength(3));
    });

    testWidgets('QA S05-10 AC11 support (round 11): on a 360 x 640 dp phone '
        'at 2.0x text, with a 60-character name, "Change the 2023 map?" '
        'scrolls, nothing overflows, and "Change date", "Fix position", '
        '"Cancel" and "It moved later" can each be scrolled to and hit', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final r = await FixRanch.make();
      const name =
          'Feeder 4 by the big live oaks at the north end of the creeks';
      expect(name.length, 60);
      await r.db.customStatement(
        'UPDATE map_features SET name = ? WHERE id = ?',
        [name, r.feeder4],
      );
      await r.open(tester);

      /// Scrolls [finder] into view and checks a tap at its center reaches
      /// it.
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

      for (final target in ['Change date', 'Fix', 'Cancel', 'It moved later']) {
        await moveTo(tester, r, r.feeder4);
        expect(inBox('Change the 2023 map?'), findsOneWidget, reason: target);
        expect(textOf(tester, 'change-fix-sentence'), contains(name));
        expect(tester.takeException(), isNull, reason: target);
        switch (target) {
          case 'Change date':
            await reach(changeDateButton, target);
            await tester.tap(changeDateButton);
            await tester.pumpAndSettle();
            expect(find.byType(DatePickerDialog), findsOneWidget);
            await tester.tap(find.text('Cancel').last);
            await tester.pumpAndSettle();
            await reach(boxCancel, target);
            await tester.tap(boxCancel);
          case 'Fix':
            // Reached only: "It moved later" below writes.
            await reach(fixButton, target);
            await reach(boxCancel, target);
            await tester.tap(boxCancel);
          case 'Cancel':
            await reach(boxCancel, target);
            await tester.tap(boxCancel);
          default:
            await reach(movedLaterButton, target);
            await tester.tap(movedLaterButton);
        }
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: target);
        expect(box, findsNothing, reason: target);
        if (target != 'It moved later') {
          await tester.tap(
            find.descendant(of: moveBar, matching: find.text(MoveTexts.cancel)),
          );
          await tester.pumpAndSettle();
        }
      }
      expect(await r.rows(r.feeder4), hasLength(4));
    });
  });
}

/// Pumps the app's providers with [dialog] shown over a page.
Future<void> _pumpBox(WidgetTester tester, FixRanch r, Widget dialog) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: r.app.overrides,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showDialog<Object?>(
                  context: context,
                  builder: (_) => dialog,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}
