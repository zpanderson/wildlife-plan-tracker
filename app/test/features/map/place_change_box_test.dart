// S05-4: "It moved" or "Fix position" on today's map (AC1 to AC9; design
// 6.1, "On today's map", 6.10 and 6.11). With the fake surface; the
// features were added on May 1, 2026 and today is Nov 28, 2026, so a
// change asks, except for Feeder 1, added today (the plain case, AC4).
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
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/write_refusal.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../support/discard_helpers.dart'
    show answerToolQuestion, toolDiscardTitled, toolGuardsOf;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/place_write_fakes.dart';
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart' show appBarText, practiceFields;
import '../../support/test_dates.dart';

final feederAt = gp(30.751, -98.675);
final movedTo = gp(30.761, -98.665);

/// Food plot 2 after its third point is dragged.
final plotMovedPoint = gp(30.02, -97.98);
AreaGeometry get plotChanged =>
    AreaGeometry.ring([...rectangle.parts.first.outer]..[2] = plotMovedPoint);

/// Home Ranch, current, beside Creek Place, with:
/// - Feeder 4 (from Mar 1, 2025) and Food plot 2 (from Mar 1, 2025), added
///   on May 1, 2026; entries naming Feeder 4 on Jun 1, 2025, Jun 1, 2026
///   and Nov 25, 2026;
/// - Feeder 9, from Mar 1, 2025, taken down on Apr 1, 2026, added on May
///   1, 2026;
/// - Feeder 1 and Food plot 1, added today, Nov 28, 2026.
///
/// The clock is 15:00 local time on each day, the same date in every zone
/// (changed on 2026-12-07 by S05-28 AC2, QA observation 46; it was 15:00
/// UTC, the next day east of UTC+9).
class Ranch {
  Ranch._(this.map, this.home, this.creek, this.ids);

  final FeatureTestApp map;
  final Property home;
  final Property creek;
  final Map<String, String> ids;

  String get feeder4 => ids['Feeder 4']!;
  String get plot2 => ids['Food plot 2']!;
  String get feeder9 => ids['Feeder 9']!;
  String get feeder1 => ids['Feeder 1']!;
  String get plot1 => ids['Food plot 1']!;

  AppDatabase get db => map.db;

  static Future<Ranch> make() async {
    final map = FeatureTestApp(now: localMoment(2026, 5, 1));
    final home = await map.property('Home Ranch');
    final creek = await map.app.addProperty('Creek Place');
    await map.feeder(creek.id, 'Creek feeder', at: gp(30.2, -97.7));
    final (_, practices) = await map.app.addPlan(
      home.id,
      startYear: 2023,
      practices: [practiceFields('Fill feeders', Activity.supplementalFood)],
    );
    final ids = <String, String>{};
    Future<void> add(
      String name,
      Geometry shape, {
      DateTime? since,
      DateTime? takenDown,
    }) async {
      final stored = await map.features.addPlaced(
        home.id,
        MapFeatureFields(
          type: shape is PointGeometry
              ? MapFeatureType.feeder
              : MapFeatureType.foodPlot,
          name: name,
          geometry: toGeoJson(shape),
          activity: Activity.supplementalFood,
        ),
        since: since,
        takenDown: takenDown,
      );
      ids[name] = stored.id;
    }

    final march2025 = DateTime.utc(2025, 3, 1);
    await add('Feeder 4', PointGeometry(feederAt), since: march2025);
    await add('Food plot 2', rectangle, since: march2025);
    await add(
      'Feeder 9',
      PointGeometry(gp(30.741, -98.665)),
      since: march2025,
      takenDown: DateTime.utc(2026, 4, 1),
    );
    map.app.now = localMoment(2026, 11, 28);
    await add('Feeder 1', PointGeometry(gp(30.731, -98.655)));
    await add('Food plot 1', AreaGeometry.ring(_square(30.03)));
    for (final date in [
      DateTime.utc(2025, 6, 1),
      DateTime.utc(2026, 6, 1),
      DateTime.utc(2026, 11, 25),
    ]) {
      final entry = await map.app.logWork(
        propertyId: home.id,
        practice: practices.first,
        date: date,
      );
      await map.links.setFeatures(entry.id, [ids['Feeder 4']!]);
    }
    return Ranch._(map, home, creek, ids);
  }

  /// Pumps the app with [features] as the feature repository, if given,
  /// and opens the Map tab.
  Future<void> open(
    WidgetTester tester, {
    MapFeatureRepository? features,
  }) async {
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

  /// Where the map draws point [id], or null.
  GeoPoint? pointOf(String id) {
    for (final point in map.surface.scene.points) {
      if (point.featureId == id) return point.point;
    }
    return null;
  }

  Future<void> saveFilter(MapFilter filter) =>
      MapFilterStore(map.app.settings).save(home.id, filter);
}

List<GeoPoint> _square(double lat) => [
  gp(lat, -98.00),
  gp(lat, -97.99),
  gp(lat + 0.01, -97.99),
  gp(lat + 0.01, -98.00),
];

String point(GeoPoint p) => toGeoJson(PointGeometry(p));

Finder get box => find.byType(AlertDialog);
Finder get movedButton => find.byKey(const ValueKey('change-moved'));
Finder get fixButton => find.byKey(const ValueKey('change-fix'));
Finder get changeDateButton => find.byKey(const ValueKey('change-date'));
Finder get boxCancel =>
    find.descendant(of: box, matching: find.text(ChangeBoxTexts.cancel));
Finder get editBar => find.byKey(const ValueKey('shape-edit-bar'));
Finder get moveBar => find.byKey(const ValueKey('crosshair-bar'));

/// [text] in the box.
Finder inBox(String text) =>
    find.descendant(of: box, matching: find.text(text));

/// The text of the Text keyed [key].
String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

/// The advice under an answer ([key] `change-moved-advice` or
/// `change-fix-advice`), or null.
String? adviceOf(WidgetTester tester, String key) {
  final finder = find.byKey(ValueKey(key));
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder).data;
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

/// Opens feature [id]'s sheet and taps its [button].
Future<void> sheetButton(
  WidgetTester tester,
  Ranch r,
  String id,
  String button,
) async {
  r.map.surface.tapFeature(id);
  await tester.pumpAndSettle();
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

/// "Move" on point [id], dragged to [to] and let go: the box opens.
Future<void> moveTo(
  WidgetTester tester,
  Ranch r,
  String id, [
  GeoPoint? to,
]) async {
  await sheetButton(tester, r, id, 'Move');
  r.map.surface.dragMarker(id, to ?? movedTo);
  await tester.pump();
  r.map.surface.endMarkerDrag(id);
  await tester.pumpAndSettle();
}

/// "Edit shape" on area [id], its third point dragged, then Save.
Future<void> saveChangedShape(
  WidgetTester tester,
  Ranch r,
  String id, [
  GeoPoint? to,
]) async {
  await sheetButton(tester, r, id, 'Edit shape');
  r.map.surface.dragVertex(id, 2, [to ?? plotMovedPoint]);
  await tester.pump();
  await tester.tap(barButton(DrawingTexts.save));
  await tester.pumpAndSettle();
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
void tapReminder(Ranch r, Property property) => r.map.app.notifications.tap(
  notificationPayload(
    route: '/home?propertyId=${property.id}',
    fireAt: DateTime.utc(2026, 12, 10, 8),
  ),
);

void main() {
  group('S05-4 AC1: "Move Feeder 4 here?" on today\'s map', () {
    testWidgets('S05-4 AC1: the drag ends; the box offers "It moved" and '
        '"Fix position", each at least 48 dp, with their lines, "Change '
        'date" and "Cancel", and no "Move"', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);

      expect(inBox('Move Feeder 4 here?'), findsOneWidget);
      expect(inBox('It moved'), findsOneWidget);
      expect(inBox('Fix position'), findsOneWidget);
      expect(
        textOf(tester, 'change-moved-line'),
        'From today. Earlier dates keep the old place.',
      );
      expect(textOf(tester, 'change-fix-line'), 'It was always here.');
      expect(inBox('Change date'), findsOneWidget);
      expect(inBox(MoveTexts.move), findsNothing);
      for (final label in ['It moved', 'Fix position', 'Change date']) {
        expect(
          buttonHeight(tester, label),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
      expect(buttonHeight(tester, 'Cancel'), greaterThanOrEqualTo(48));
      // Today's lines: no maps that change on today's plain boxes (6.11).
      expect(find.textContaining('Maps that change'), findsNothing);
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 46): the ranch's
    // clock is 15:00 local time on Nov 28, 2026 (`Ranch.make`), so today is
    // Nov 28 in every zone; at 15:00 UTC it was Nov 29 east of UTC+9. The
    // assertions are as they were.
    testWidgets('S05-4 AC1: "It moved" adds a place from today; the earlier '
        'one keeps its shape; the move ends with no message', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, movedButton);

      expect(box, findsNothing);
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-11-28', point(movedTo)),
      ]);
      expect((await r.map.row(r.feeder4)).geometry, point(movedTo));
      expect(moveBar, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(r.pointOf(r.feeder4), movedTo);
    });

    testWidgets('S05-4 AC1: "Fix position" changes the shape of the place '
        'shown, every day of it; no place is added', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, fixButton);

      expect(await r.rows(r.feeder4), [('2025-03-01', point(movedTo))]);
      expect(moveBar, findsNothing);
      expect(r.pointOf(r.feeder4), movedTo);
    });

    testWidgets('S05-4 AC1: "Cancel" writes nothing, puts the point back and '
        'keeps moving', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, boxCancel);

      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
      expect(moveBar, findsOneWidget);
      expect(r.pointOf(r.feeder4), feederAt);
    });
  });

  group('S05-4 AC2: "Change date"', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 46): the ranch's
    // clock is 15:00 local time on Nov 28, 2026 (`Ranch.make`), so today is
    // Nov 28 in every zone; at 15:00 UTC it was Nov 29 east of UTC+9. The
    // assertions are as they were.
    testWidgets('S05-4 AC2: the picker offers the days after the place '
        'began up to today, with the helper; the line names the date chosen, '
        'the advice counts the entries from it, and "It moved" adds the '
        'place from it', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      // No entry from today on; three from the place's whole time.
      expect(adviceOf(tester, 'change-moved-advice'), isNull);
      expect(
        adviceOf(tester, 'change-fix-advice'),
        '3 entries from these dates will show Feeder 4 here.',
      );

      await tapInBox(tester, changeDateButton);
      final picker = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(picker.firstDate, DateTime(2025, 3, 2));
      expect(picker.lastDate, DateTime(2026, 11, 28));
      expect(picker.initialDate, DateTime(2026, 11, 28));
      expect(
        find.text('Not sure of the day? Use Jan 1 of that year.'),
        findsOneWidget,
      );
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(box, findsOneWidget);
      expect(
        textOf(tester, 'change-moved-line'),
        'From Nov 20, 2026. Earlier dates keep the old place.',
      );
      expect(
        adviceOf(tester, 'change-moved-advice'),
        '1 entry from these dates will show Feeder 4 here.',
      );
      await tapInBox(tester, movedButton);
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-11-20', point(movedTo)),
      ]);
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 46): the ranch's
    // clock is 15:00 local time on Nov 28, 2026 (`Ranch.make`), so today is
    // Nov 28 in every zone; at 15:00 UTC it was Nov 29 east of UTC+9. The
    // assertions are as they were.
    testWidgets('S05-4 AC2: the picker canceled keeps today', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, changeDateButton);
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      expect(
        textOf(tester, 'change-moved-line'),
        'From today. Earlier dates keep the old place.',
      );
      await tapInBox(tester, movedButton);
      expect((await r.rows(r.feeder4)).last.$1, '2026-11-28');
    });
  });

  group('S05-4 AC3: "Edit shape"\'s Save', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 46): the ranch's
    // clock is 15:00 local time on Nov 28, 2026 (`Ranch.make`), so today is
    // Nov 28 in every zone; at 15:00 UTC it was Nov 29 east of UTC+9. The
    // assertions are as they were.
    testWidgets('S05-4 AC3: a changed shape asks "Save the new shape of Food '
        'plot 2?" with "It changed" and "Fix the outline" and their lines; '
        '"It changed" adds the shape from today', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);

      expect(inBox('Save the new shape of Food plot 2?'), findsOneWidget);
      expect(inBox('It changed'), findsOneWidget);
      expect(inBox('Fix the outline'), findsOneWidget);
      expect(
        textOf(tester, 'change-moved-line'),
        'From today. Earlier dates keep the old shape.',
      );
      expect(textOf(tester, 'change-fix-line'), 'It was always this shape.');
      expect(inBox('Change date'), findsOneWidget);
      // Nothing is written while the box shows, and the edit goes on.
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
      expect(editBar, findsOneWidget);

      await tapInBox(tester, movedButton);
      expect(await r.rows(r.plot2), [
        ('2025-03-01', toGeoJson(rectangle)),
        ('2026-11-28', toGeoJson(plotChanged)),
      ]);
      expect(editBar, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('S05-4 AC3: "Fix the outline" changes the place shown\'s '
        'shape', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(plotChanged))]);
      expect(editBar, findsNothing);
    });

    testWidgets('S05-4 AC3: an unchanged shape saves as today, with no box '
        'and nothing written', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      final before = await (r.db.select(
        r.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(r.plot2))).get();
      await sheetButton(tester, r, r.plot2, 'Edit shape');
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(editBar, findsNothing);
      final after = await (r.db.select(
        r.db.mapFeaturePlacements,
      )..where((p) => p.mapFeatureId.equals(r.plot2))).get();
      expect(after, before);
    });

    testWidgets('S05-4 AC3: the full shape check runs first: a shape whose '
        'edges cross shows its message and no box', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await sheetButton(tester, r, r.plot2, 'Edit shape');
      final outer = rectangle.parts.first.outer;
      // Points 2 and 3 swap places: a bow tie.
      r.map.surface.dragVertex(r.plot2, 1, [outer[2]]);
      r.map.surface.dragVertex(r.plot2, 2, [outer[1]]);
      await tester.pump();
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(editBar, findsOneWidget);
      expect(
        find.text("The area's edges cross. Move a point so they don't."),
        findsOneWidget,
      );
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
    });
  });

  group('S05-4 AC4: the plain case', () {
    testWidgets('S05-4 AC4: a feature added today gets today\'s "Cancel" and '
        '"Move", and "Move" is a fix', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder1);
      expect(inBox('Move Feeder 1 here?'), findsOneWidget);
      expect(inBox('It moved'), findsNothing);
      expect(inBox('Fix position'), findsNothing);
      expect(find.widgetWithText(TextButton, MoveTexts.cancel), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
      await tester.pumpAndSettle();
      expect(await r.rows(r.feeder1), [(null, point(movedTo))]);
    });

    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 46): the ranch's
    // clock is 15:00 local time on Nov 28, 2026 (`Ranch.make`), so today is
    // Nov 28 in every zone; at 15:00 UTC it was Nov 29 east of UTC+9. The
    // assertions are as they were.
    testWidgets('S05-4 AC4: on the day of its latest move, another move is '
        'today\'s "Move", a fix of the new place', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, movedButton);
      final again = gp(30.771, -98.655);
      await moveTo(tester, r, r.feeder4, again);
      expect(inBox('It moved'), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
      await tester.pumpAndSettle();
      expect(await r.rows(r.feeder4), [
        ('2025-03-01', point(feederAt)),
        ('2026-11-28', point(again)),
      ]);
    });

    testWidgets('S05-4 AC4: a shape added today saves as a fix, with no '
        'box', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      final to = gp(30.05, -97.98);
      await saveChangedShape(tester, r, r.plot1, to);
      expect(box, findsNothing);
      expect(editBar, findsNothing);
      final rows = await r.rows(r.plot1);
      expect(rows, hasLength(1));
      expect(rows.single.$1, isNull);
      expect(
        rows.single.$2,
        toGeoJson(AreaGeometry.ring(_square(30.03)..[2] = to)),
      );
    });
  });

  group('S05-4 AC5: after "It moved"', () {
    testWidgets('S05-4 AC5: today\'s map shows the new place, last year\'s '
        'map the old one, and the map on a date before the move the old '
        'one', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, movedButton);
      expect(r.pointOf(r.feeder4), movedTo);

      await r.saveFilter(MapFilter(year: 2025));
      await tester.pumpAndSettle();
      expect(r.pointOf(r.feeder4), feederAt);

      await r.saveFilter(MapFilter.none());
      await tester.pumpAndSettle();
      expect(r.pointOf(r.feeder4), movedTo);
      await goTo(
        tester,
        AppRoutes.mapFeature(
          r.home.id,
          r.feeder4,
          on: DateTime.utc(2026, 6, 1),
        ),
      );
      expect(find.text('Showing the map on Jun 1, 2026'), findsOneWidget);
      expect(r.pointOf(r.feeder4), feederAt);
    });
  });

  group('S05-4 AC6: only while current; a refused write', () {
    testWidgets('S05-4 AC6: another property becomes current under the open '
        'box: its answer is dropped and nothing is written', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      expect(box, findsOneWidget);
      // Nothing on one phone can do this under a modal box but a reminder,
      // which closes it (below); the token is the net (D44).
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      await tapInBox(tester, movedButton);
      expect(box, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
    });

    testWidgets('S05-4 AC6: another property becomes current under the date '
        'picker: the date and the answer after it are dropped and nothing is '
        'written', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      await tapInBox(tester, changeDateButton);
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tapInBox(tester, movedButton);
      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
    });

    for (final picker in [false, true]) {
      // Changed on 2026-12-06 by S05-20 (D43, AC1, AC3): the reminder for
      // another property now asks "Discard the move of Feeder 4 on Home
      // Ranch?" first, over the box (and the picker); "Discard" then goes
      // on as before. Was: no question, the box closed at once.
      testWidgets('S05-4 AC6, S05-20 AC3: a reminder for Creek Place tapped '
          'while the box ${picker ? 'and its date picker are' : 'is'} open '
          'asks S05-20\'s question; on "Discard" '
          '${picker ? 'both close' : 'it closes'}, Creek Place becomes '
          'current, and nothing is written', (tester) async {
        final r = await Ranch.make();
        await r.open(tester);
        await moveTo(tester, r, r.feeder4);
        if (picker) {
          await tapInBox(tester, changeDateButton);
          expect(find.byType(DatePickerDialog), findsOneWidget);
        }
        tapReminder(r, r.creek);
        await tester.pumpAndSettle();
        expect(
          find.text('Discard the move of Feeder 4 on Home Ranch?'),
          findsOneWidget,
        );
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsNothing);
        expect(box, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
      });
    }

    testWidgets('S05-4 AC6: another property becomes current under Save\'s '
        'box: the edit ends and its answer writes nothing', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      expect(box, findsOneWidget);
      await r.map.app.setLastProperty(r.creek.id);
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      await tapInBox(tester, movedButton);
      expect(box, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
    });

    for (final (name, error) in <(String, Object)>[
      ('an Exception', Exception('disk full')),
      ('a StateError', StateError('gone')),
      ('a WriteRefused', const WriteRefused(WriteRefusalReason.changed)),
    ]) {
      testWidgets('S05-4 AC6: "It moved" refused with $name: "The point '
          'couldn\'t be moved." shows, and moving goes on with the drag '
          'kept', (tester) async {
        final r = await Ranch.make();
        final features = GatedPlacesFeatures(r.db, clock: r.map.app.clock);
        features.places.error = error;
        await r.open(tester, features: features);
        await moveTo(tester, r, r.feeder4);
        await tapInBox(tester, movedButton);

        expect(features.places.writes, 1);
        expect(tester.takeException(), isNull);
        expect(find.text(MoveTexts.saveFailed), findsOneWidget);
        expect(moveBar, findsOneWidget);
        expect(r.pointOf(r.feeder4), movedTo);
        expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
      });

      testWidgets('S05-4 AC6: "It changed" refused with $name: "The shape '
          'couldn\'t be saved." shows, and the edit goes on with its moves '
          'and Save on', (tester) async {
        final r = await Ranch.make();
        final features = GatedPlacesFeatures(r.db, clock: r.map.app.clock);
        features.places.error = error;
        await r.open(tester, features: features);
        await saveChangedShape(tester, r, r.plot2);
        await tapInBox(tester, movedButton);

        expect(features.places.writes, 1);
        expect(find.text(DrawingTexts.saveFailed), findsOneWidget);
        expect(editBar, findsOneWidget);
        expect(enabled(tester, barButton(DrawingTexts.save)), isTrue);
        expect(
          r.map.surface.scene.handles.map((h) => h.point),
          contains(plotMovedPoint),
        );
        expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
      });
    }

    testWidgets('S05-4 AC6 (D40): the place\'s dates changed under the open '
        'box: the write names the dates shown and is refused; nothing is '
        'written and the tool\'s message shows', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      // Another phone's change, as sync could bring it (design 6.10).
      await r.db.customStatement(
        "UPDATE map_feature_placements SET effective_from = '2025-04-01' "
        'WHERE map_feature_id = ?',
        [r.feeder4],
      );
      // The map hears of it, so only the dates kept from before the box
      // opened can tell (D40: the write names what the box showed).
      r.db.markTablesUpdated([r.db.mapFeaturePlacements]);
      await tester.pumpAndSettle();
      await tapInBox(tester, movedButton);
      expect(find.text(MoveTexts.saveFailed), findsOneWidget);
      expect(await r.rows(r.feeder4), [('2025-04-01', point(feederAt))]);
      expect(moveBar, findsOneWidget);
    });
  });

  group('S05-4 AC7: Save\'s question over a shape edit', () {
    // Changed on 2026-12-06 by S05-20 (D43): the edit is S05-20's tool, no
    // longer in the forms' registry; "still changed" is read from the
    // tools' registry (another property would ask). Was
    // `guardsOf(tester).hasChanges`.
    testWidgets('S05-4 AC7: "Cancel" returns to the edit with its moves, '
        'still changed', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      expect(
        toolGuardsOf(tester).asksFor(r.creek.id),
        isTrue,
        reason: 'while it shows',
      );
      await tapInBox(tester, boxCancel);
      expect(box, findsNothing);
      expect(editBar, findsOneWidget);
      expect(
        r.map.surface.scene.handles.map((h) => h.point),
        contains(plotMovedPoint),
      );
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isTrue);
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
    });

    // Changed on 2026-12-06 by S05-20 (D43, AC1, AC3, AC4), as S05-4's
    // notes said: a reminder for another property asks S05-20's question,
    // and one for the same property asks nothing (below). Was "S05-4 AC7:
    // a tapped reminder asks "Discard changes to this shape?"; "Discard"
    // ends the edit, closes the question and writes nothing", with a
    // reminder for Home Ranch itself.
    testWidgets('S05-4 AC7, S05-20 AC3: a reminder for another property asks '
        '"Discard changes to the shape of Food plot 2 on Home Ranch?" over '
        'Save\'s question; "Discard" ends the edit, closes both and writes '
        'nothing', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      tapReminder(r, r.creek);
      await tester.pumpAndSettle();
      expect(
        toolDiscardTitled(
          'Discard changes to the shape of Food plot 2 on Home Ranch?',
        ),
        findsOneWidget,
      );
      expect(inBox('Save the new shape of Food plot 2?'), findsOneWidget);
      expect(find.text(DrawingTexts.discardShapeTitle), findsNothing);
      await answerToolQuestion(tester, discard: true);
      expect(box, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
      await openMapTab(tester);
      expect(editBar, findsNothing);
      expect(box, findsNothing);
    });

    // Added on 2026-12-06 by S05-20 (AC4), with the test above.
    testWidgets('S05-4 AC7, S05-20 AC4: a reminder for the same property '
        'asks nothing: Home shows, Save\'s question closes as a tap outside '
        'would, and the edit is there on return with its moves, unsaved', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      tapReminder(r, r.home);
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await openMapTab(tester);
      expect(editBar, findsOneWidget);
      expect(
        r.map.surface.scene.handles.map((h) => h.point),
        contains(plotMovedPoint),
      );
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(rectangle))]);
      // Save asks again, and the answer writes.
      await tester.tap(barButton(DrawingTexts.save));
      await tester.pumpAndSettle();
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(plotChanged))]);
    });

    // Changed on 2026-12-06 by S05-20 (AC2): the reminder is for another
    // property, whose question is S05-20's. Was a reminder for Home Ranch
    // and "Discard changes to this shape?".
    testWidgets('S05-4 AC7, S05-20 AC2: "Keep editing" on the reminder\'s '
        'question keeps Save\'s question, the edit and the property', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      tapReminder(r, r.creek);
      await tester.pumpAndSettle();
      await answerToolQuestion(tester, discard: false);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(inBox('Save the new shape of Food plot 2?'), findsOneWidget);
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.plot2), [('2025-03-01', toGeoJson(plotChanged))]);
    });

    testWidgets('S05-4 AC7: Save is disabled only while the write runs, not '
        'while the question shows', (tester) async {
      final r = await Ranch.make();
      final features = GatedPlacesFeatures(r.db, clock: r.map.app.clock);
      await r.open(tester, features: features);
      await saveChangedShape(tester, r, r.plot2);
      expect(box, findsOneWidget);
      expect(enabled(tester, barButton(DrawingTexts.save)), isTrue);
      features.places.hold();
      await tester.ensureVisible(movedButton);
      await tester.pumpAndSettle();
      await tester.tap(movedButton);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(box, findsNothing);
      expect(enabled(tester, barButton(DrawingTexts.save)), isFalse);
      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      expect(await r.rows(r.plot2), hasLength(2));
    });
  });

  group('S05-4 AC8: the current year chosen in "Filters"', () {
    // Changed on 2026-12-07 by S05-28 AC2 (QA observation 46): the ranch's
    // clock is 15:00 local time on Nov 28, 2026 (`Ranch.make`), so today is
    // Nov 28 in every zone; at 15:00 UTC it was Nov 29 east of UTC+9. The
    // assertions are as they were.
    testWidgets('S05-4 AC8: a feature on today\'s map gets the two answers', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.saveFilter(MapFilter(year: 2026));
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      expect(inBox('It moved'), findsOneWidget);
      expect(inBox('Fix position'), findsOneWidget);
      await tapInBox(tester, movedButton);
      expect((await r.rows(r.feeder4)).last, ('2026-11-28', point(movedTo)));
    });

    testWidgets('S05-4 AC8: one taken down earlier this year gets "Fix '
        'position" alone, with the dates of the place shown and the maps '
        'that change', (tester) async {
      final r = await Ranch.make();
      await r.saveFilter(MapFilter(year: 2026));
      await r.open(tester);
      await moveTo(tester, r, r.feeder9);
      expect(inBox('Move Feeder 9 here?'), findsOneWidget);
      expect(inBox('It moved'), findsNothing);
      expect(inBox('Change date'), findsNothing);
      expect(inBox('Fix position'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-sentence'),
        'This changes where Feeder 9 was from Mar 1, 2025 to Mar 31, 2026.',
      );
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2025 to 2026.',
      );
      expect(buttonHeight(tester, 'Fix position'), greaterThanOrEqualTo(48));
      await tapInBox(tester, fixButton);
      expect(await r.rows(r.feeder9), [
        ('2025-03-01', point(movedTo)),
        ('2026-04-01', null),
      ]);
    });
  });

  group('S05-4 AC9: the new "Edit shape" box', () {
    test('S05-4 AC9: it is on S04-43\'s guard list', () {
      expect(
        barSurfaces.map((s) => s.scanKey),
        contains(
          'dialog features/map/map_screen.dart _PropertyMapState._saveEdit',
        ),
      );
    });

    testWidgets('S05-4 AC9: its buttons are at least 48 dp', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await saveChangedShape(tester, r, r.plot2);
      for (final label in [
        'It changed',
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
  });

  group('QA S05-4 (round 8)', () {
    /// Home Ranch with one feeder, Feeder L, from Mar 1, 2025, stored at
    /// [addedAt]; the clock is then [now]. Both are moments, so a test
    /// builds them from local times: what counts is this phone's calendar
    /// (D2), whatever the zone the test runs in.
    Future<Ranch> lateRanch({
      required DateTime addedAt,
      required DateTime now,
    }) async {
      final map = FeatureTestApp(now: addedAt.toUtc());
      final home = await map.property('Home Ranch');
      final creek = await map.app.addProperty('Creek Place');
      final stored = await map.features.addPlaced(
        home.id,
        MapFeatureFields(
          type: MapFeatureType.feeder,
          name: 'Feeder L',
          geometry: toGeoJson(PointGeometry(feederAt)),
          activity: Activity.supplementalFood,
        ),
        since: DateTime.utc(2025, 3, 1),
      );
      map.app.now = now.toUtc();
      return Ranch._(map, home, creek, {'Feeder L': stored.id});
    }

    testWidgets('QA S05-4 AC4 (round 8): a feature added at 23:30 local time '
        'counts as added today: "Move" is the plain dialog and a fix', (
      tester,
    ) async {
      final r = await lateRanch(
        addedAt: DateTime(2026, 11, 28, 23, 30),
        now: DateTime(2026, 11, 28, 23, 45),
      );
      final id = r.ids['Feeder L']!;
      await r.open(tester);
      await moveTo(tester, r, id);
      expect(inBox('Move Feeder L here?'), findsOneWidget);
      expect(inBox('It moved'), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, MoveTexts.move));
      await tester.pumpAndSettle();
      expect(await r.rows(id), [('2025-03-01', point(movedTo))]);
    });

    testWidgets('QA S05-4 AC4 (round 8): a feature added at 23:50 local time '
        'yesterday isn\'t added today at 00:10: the box asks', (tester) async {
      final r = await lateRanch(
        addedAt: DateTime(2026, 11, 28, 23, 50),
        now: DateTime(2026, 11, 29, 0, 10),
      );
      final id = r.ids['Feeder L']!;
      await r.open(tester);
      await moveTo(tester, r, id);
      expect(inBox('It moved'), findsOneWidget);
      expect(inBox('Fix position'), findsOneWidget);
      expect(
        textOf(tester, 'change-moved-line'),
        'From today. Earlier dates keep the old place.',
      );
      await tapInBox(tester, movedButton);
      expect(await r.rows(id), [
        ('2025-03-01', point(feederAt)),
        ('2026-11-29', point(movedTo)),
      ]);
    });

    testWidgets('QA S05-4 AC8 (round 8): with the current year chosen, a food '
        'plot taken down earlier this year gets "Fix the outline" alone, and '
        'the fix keeps its removal', (tester) async {
      final r = await Ranch.make();
      r.map.app.now = DateTime.utc(2026, 5, 1, 15);
      final plot = await r.map.features.addPlaced(
        r.home.id,
        MapFeatureFields(
          type: MapFeatureType.foodPlot,
          name: 'Food plot 9',
          geometry: toGeoJson(rectangle),
          activity: Activity.supplementalFood,
        ),
        since: DateTime.utc(2025, 3, 1),
        takenDown: DateTime.utc(2026, 4, 1),
      );
      r.map.app.now = DateTime.utc(2026, 11, 28, 15);
      await r.saveFilter(MapFilter(year: 2026));
      await r.open(tester);
      await saveChangedShape(tester, r, plot.id);
      expect(inBox('Save the new shape of Food plot 9?'), findsOneWidget);
      expect(inBox('It changed'), findsNothing);
      expect(inBox('Change date'), findsNothing);
      expect(inBox('Fix the outline'), findsOneWidget);
      expect(
        textOf(tester, 'change-fix-maps'),
        'Maps that change: 2025 to 2026.',
      );
      await tapInBox(tester, fixButton);
      expect(await r.rows(plot.id), [
        ('2025-03-01', toGeoJson(plotChanged)),
        ('2026-04-01', null),
      ]);
      expect(editBar, findsNothing);
    });

    testWidgets('QA S05-4 AC1 (round 8): a tap outside the box is "Cancel": '
        'nothing is written, the point goes back and moving goes on', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.open(tester);
      await moveTo(tester, r, r.feeder4);
      expect(box, findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(box, findsNothing);
      expect(await r.rows(r.feeder4), [('2025-03-01', point(feederAt))]);
      expect(moveBar, findsOneWidget);
      expect(r.pointOf(r.feeder4), feederAt);
    });

    for (final answer in ['It moved', 'Fix position']) {
      testWidgets('QA S05-4 AC1 (round 8, reading 3): on a 360 x 640 dp phone '
          'at 2.0x text, a 100-character name: the box scrolls, nothing '
          'overflows, and "$answer" is reached and written', (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final r = await Ranch.make();
        final name = 'Feeder ${'by the big live oak ' * 5}'.substring(0, 100);
        // Renamed; the shape and the day it was added are kept.
        await r.map.features.update(
          r.feeder4,
          MapFeatureFields(
            type: MapFeatureType.feeder,
            name: name,
            activity: Activity.supplementalFood,
          ),
        );
        await r.open(tester);
        await moveTo(tester, r, r.feeder4);
        expect(tester.takeException(), isNull);
        expect(inBox('Move $name here?'), findsOneWidget);
        expect(
          find.descendant(of: box, matching: find.byType(Scrollable)),
          findsWidgets,
        );
        await tapInBox(tester, answer == 'It moved' ? movedButton : fixButton);
        expect(tester.takeException(), isNull);
        // This phone's today from the test clock, in any zone
        // (observation 41).
        final today = r.map.app.now.toLocal();
        final from =
            '${today.year}-${'${today.month}'.padLeft(2, '0')}-'
            '${'${today.day}'.padLeft(2, '0')}';
        expect(
          await r.rows(r.feeder4),
          answer == 'It moved'
              ? [('2025-03-01', point(feederAt)), (from, point(movedTo))]
              : [('2025-03-01', point(movedTo))],
        );
      });
    }
  });
}
