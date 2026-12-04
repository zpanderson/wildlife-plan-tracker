// S04-14: "All properties", entering and leaving the Map tab's overview
// (MAP-14, D25, D28; overview design 4.1). The row in the Map tab's
// "Switch property" (AC2), the overview itself (AC3), every way it ends
// (AC4), a feature's link from the overview (AC5), a restart (AC6), no
// property (AC7), the title while a tool runs (AC8) and a position fix that
// comes after the overview was entered (AC9). With the fake surface. The
// one writer of `lastPropertyId` (AC1) and the stored side of AC6 are in
// test/core/app/current_property_selector_test.dart.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/overview.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_switcher_sheet.dart';
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/map/overview_data.dart';
import 'package:wildlife_plan_tracker/features/map/overview_map.dart';

import '../../core/app/current_property_selector_test.dart' show snapshot;
import '../../support/fake_map_surface.dart' show FakeCameraView;
import '../../support/feature_helpers.dart';
import '../../support/property_helpers.dart' show saveForm, typeIn;
import '../../support/test_app.dart';
import 'add_point_test.dart' show PointTestApp, pointAtMyLocation;
import 'property_picker_test.dart'
    show
        Tool,
        chooseProperty,
        lastPropertyId,
        openHomeTab,
        placedB,
        sheetRow,
        startTool,
        switcherHeading,
        title,
        titleEnabled,
        twoRanches;

Finder get overview => find.byType(OverviewMap);

Finder get allRow => find.byKey(const ValueKey('switcher-all-properties'));

Finder get sheetRows => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byType(ListTile),
);

Finder get sheetChecks => find.descendant(
  of: find.byType(BottomSheet),
  matching: find.byIcon(Icons.check),
);

Finder get filtersButton => find.widgetWithIcon(IconButton, Icons.filter_list);
Finder get legendButton => find.widgetWithIcon(IconButton, Icons.legend_toggle);

bool overviewFlag(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(NavigationBar)))
        .read(mapOverviewProvider);

/// The titles of the open sheet's rows, in order.
List<String> rowTitles(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(sheetRows))
    (tile.title! as Text).data!,
];

Future<void> openSwitcher(WidgetTester tester) async {
  await tester.tap(title);
  await tester.pumpAndSettle();
  expect(switcherHeading, findsOneWidget);
}

Future<void> closeSwitcher(WidgetTester tester) async {
  Navigator.of(tester.element(switcherHeading)).pop();
  await tester.pumpAndSettle();
  expect(switcherHeading, findsNothing);
}

/// Chooses "All properties" from the Map tab's title.
Future<void> enterOverview(WidgetTester tester) async {
  await openSwitcher(tester);
  await tester.tap(allRow);
  await tester.pumpAndSettle();
  expect(switcherHeading, findsNothing);
  expect(overview, findsOneWidget);
}

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// The Map tab shows [name]'s map, with a camera of its own (as when the
/// tab first opens, not the overview's) that went where mapStart says,
/// [start].
void expectPropertyMap(
  WidgetTester tester,
  FeatureTestApp f, {
  required String name,
  required CameraMove start,
  FakeCameraView? overviewCamera,
}) {
  expect(overview, findsNothing);
  expect(overviewFlag(tester), isFalse);
  expect(find.byType(MapScreen), findsOneWidget);
  expect(appBarText(name), findsOneWidget);
  expect(appBarText(allPropertiesLabel), findsNothing);
  expect(filtersButton, findsOneWidget);
  expect(legendButton, findsOneWidget);
  final camera = f.surface.camera!;
  if (overviewCamera != null) expect(camera, isNot(same(overviewCamera)));
  expect(camera.moves, [start]);
  expect(tester.takeException(), isNull);
}

final startA = FitToBounds(boundsOf(rectangle));
final startB = CenterOn(placedB, propertyZoom);

/// The overview's start with no markers: Texas (S04-12 AC4).
final texasFit = FitToBounds(
  texasBounds,
  padding: overviewFitPadding,
  maxZoom: propertyZoom,
);

void main() {
  group('S04-14 AC2: "All properties" in the Map tab\'s sheet', () {
    testWidgets('S04-14 AC2: with two properties, "All properties" is the '
        "first row of the Map tab's sheet; Home's sheet doesn't have it", (
      tester,
    ) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);

      // Home's sheet first.
      await openSwitcher(tester);
      expect(allRow, findsNothing);
      expect(find.text(allPropertiesLabel), findsNothing);
      expect(rowTitles(tester), ['Bar B', 'Home Ranch', 'Add property']);
      await closeSwitcher(tester);

      await openMapTab(tester);
      await openSwitcher(tester);
      expect(rowTitles(tester), [
        allPropertiesLabel,
        'Bar B',
        'Home Ranch',
        'Add property',
      ]);
      expect(
        tester.widgetList<ListTile>(sheetRows).first.key,
        const ValueKey('switcher-all-properties'),
      );
      // Not chosen yet: the check is on the current property.
      expect(sheetChecks, findsOneWidget);
      expect(
        find.descendant(
          of: sheetRow('Home Ranch'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
      await closeSwitcher(tester);

      // Home's sheet still doesn't have it, with the Map tab opened.
      await openHomeTab(tester);
      await openSwitcher(tester);
      expect(allRow, findsNothing);
      await closeSwitcher(tester);
    });

    testWidgets('S04-14 AC2: with three properties it is first too; its row '
        'is at least 48 dp high', (tester) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.app.addProperty('Creek Place');
      await f.pump(tester);
      await openMapTab(tester);
      await openSwitcher(tester);
      expect(rowTitles(tester), [
        allPropertiesLabel,
        'Bar B',
        'Creek Place',
        'Home Ranch',
        'Add property',
      ]);
      expect(tester.getSize(allRow).height, greaterThanOrEqualTo(48));
    });

    testWidgets("S04-14 AC2: with one property, the Map tab's sheet has no "
        '"All properties"', (tester) async {
      final f = FeatureTestApp();
      await f.property('Home Ranch');
      await f.pump(tester);
      await openMapTab(tester);
      await openSwitcher(tester);
      expect(allRow, findsNothing);
      expect(find.text(allPropertiesLabel), findsNothing);
      expect(rowTitles(tester), ['Home Ranch', 'Add property']);
    });

    testWidgets("S04-14 AC2: Home's sheet never has it, even while the Map "
        'tab shows the overview', (tester) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await openHomeTab(tester);
      await openSwitcher(tester);
      expect(allRow, findsNothing);
      // Home shows the current property, so its check stays on it.
      expect(sheetChecks, findsOneWidget);
      expect(
        find.descendant(
          of: sheetRow('Home Ranch'),
          matching: find.byIcon(Icons.check),
        ),
        findsOneWidget,
      );
    });
  });

  group('S04-14 AC3: the overview', () {
    testWidgets('S04-14 AC3: choosing "All properties" on the Map tab of A '
        'shows the overview: the title "All properties" with the arrow, '
        'always enabled; the sheet\'s one check on "All properties"; no '
        '"Filters" or legend. Home still shows A, lastPropertyId is '
        'unchanged, and Home and back keeps the overview', (tester) async {
      final (f, a, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      expect(filtersButton, findsOneWidget);
      expect(legendButton, findsOneWidget);
      final mapCamera = f.surface.camera;

      await enterOverview(tester);
      expect(overviewFlag(tester), isTrue);
      expect(
        find.descendant(of: title, matching: find.text(allPropertiesLabel)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: title,
          matching: find.byIcon(Icons.arrow_drop_down),
        ),
        findsOneWidget,
      );
      expect(titleEnabled(tester), isTrue);
      expect(tester.widget<PropertyTitle>(title).offerAllProperties, isTrue);
      expect(tester.getSize(title).height, greaterThanOrEqualTo(48));
      expect(appBarText('Home Ranch'), findsNothing);
      expect(filtersButton, findsNothing);
      expect(legendButton, findsNothing);
      expect(find.byTooltip('Filters'), findsNothing);
      // S04-14 built an empty scene on Texas here; S04-15 fills it: a
      // camera of its own, fitted to the placed properties by
      // overviewStart, a marker for each, and marker taps.
      expect(f.surface.camera, isNot(same(mapCamera)));
      final placed = OverviewData.of(await f.app.properties.getAll()).placed;
      expect(f.surface.camera!.moves, [
        overviewCameraMove(overviewStart([for (final p in placed) p.point])),
      ]);
      final scene = f.surface.scene;
      expect(
        [for (final p in scene.properties) p.label],
        ['Bar B', 'Home Ranch'],
      );
      expect(scene.boundary, isEmpty);
      expect(scene.areas, isEmpty);
      expect(scene.lines, isEmpty);
      expect(scene.points, isEmpty);
      expect(f.surface.surface.onPropertyTap, isNotNull);
      expect(f.surface.surface.onLongPress, isNull);

      // Opened again: one check, on "All properties".
      await openSwitcher(tester);
      expect(sheetChecks, findsOneWidget);
      expect(
        find.descendant(of: allRow, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
      // A screen reader hears which is shown, and no current property.
      expect(find.bySemanticsLabel(RegExp('Shown on the map')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Current property')), findsNothing);
      await closeSwitcher(tester);
      expect(overview, findsOneWidget);

      await openHomeTab(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await lastPropertyId(f.app), a.id);

      await openMapTab(tester);
      expect(overview, findsOneWidget);
      expect(appBarText(allPropertiesLabel), findsOneWidget);
      expect(await lastPropertyId(f.app), a.id);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-14 AC3: "All properties" chosen again while it shows '
        'keeps the overview', (tester) async {
      final (f, a, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await enterOverview(tester);
      expect(overviewFlag(tester), isTrue);
      expect(await lastPropertyId(f.app), a.id);
    });
  });

  group('S04-14 AC4: what ends the overview', () {
    for (final (name, start) in [('Bar B', startB), ('Home Ranch', startA)]) {
      testWidgets("S04-14 AC4: choosing $name in the Map tab's sheet ends "
          'the overview and shows its map where mapStart says', (tester) async {
        final (f, _, _, _, _) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        await enterOverview(tester);
        final overviewCamera = f.surface.camera;
        final built = f.surface.built.length;

        await chooseProperty(tester, name);
        // On the way, the Map tab draws only the chosen property's map
        // (Bar B has no boundary or features; Home Ranch has both).
        final drawn = f.surface.built.skip(built).map((s) => s.scene);
        expect(drawn, isNotEmpty);
        for (final scene in drawn) {
          expect(scene.boundary.isEmpty, name == 'Bar B');
          expect(scene.points.isEmpty, name == 'Bar B');
        }
        expectPropertyMap(
          tester,
          f,
          name: name,
          start: start,
          overviewCamera: overviewCamera,
        );
        await openHomeTab(tester);
        expect(appBarText(name), findsOneWidget);
      });

      testWidgets("S04-14 AC4: choosing $name in Home's sheet ends the "
          'overview: back on the Map tab, its map where mapStart says', (
        tester,
      ) async {
        final (f, _, _, _, _) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        await enterOverview(tester);
        final overviewCamera = f.surface.camera;

        await openHomeTab(tester);
        await chooseProperty(tester, name);
        expect(appBarText(name), findsOneWidget);
        await openMapTab(tester);
        expectPropertyMap(
          tester,
          f,
          name: name,
          start: start,
          overviewCamera: overviewCamera,
        );
      });

      testWidgets('S04-14 AC4: tapping $name on the Properties tab ends the '
          'overview', (tester) async {
        final (f, _, _, _, _) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        await enterOverview(tester);
        final overviewCamera = f.surface.camera;

        await tester.tap(navTab('Properties'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.ancestor(of: find.text(name), matching: find.byType(ListTile)),
        );
        await tester.pumpAndSettle();
        // The Properties tab opens Home for it.
        expect(appBarText(name), findsOneWidget);
        await openMapTab(tester);
        expectPropertyMap(
          tester,
          f,
          name: name,
          start: start,
          overviewCamera: overviewCamera,
        );
      });

      testWidgets('S04-14 AC4: a /home?propertyId= route for $name ends the '
          'overview', (tester) async {
        final (f, a, b, _, _) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        await enterOverview(tester);
        final overviewCamera = f.surface.camera;

        final id = name == 'Bar B' ? b.id : a.id;
        await goTo(tester, '/home?propertyId=$id');
        expect(appBarText(name), findsOneWidget);
        expect(await lastPropertyId(f.app), id);
        await openMapTab(tester);
        expectPropertyMap(
          tester,
          f,
          name: name,
          start: start,
          overviewCamera: overviewCamera,
        );
      });

      testWidgets("S04-14 AC4: a tapped reminder whose route is $name's Home "
          'ends the overview (the notification route of S04-19)', (
        tester,
      ) async {
        final (f, a, b, _, _) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        await enterOverview(tester);
        final overviewCamera = f.surface.camera;

        final id = name == 'Bar B' ? b.id : a.id;
        f.app.notifications.tap(
          notificationPayload(
            route: '/home?propertyId=$id',
            fireAt: DateTime.utc(2026, 12, 10, 8),
          ),
        );
        await tester.pumpAndSettle();
        expect(appBarText(name), findsOneWidget);
        expect(await lastPropertyId(f.app), id);
        await openMapTab(tester);
        expectPropertyMap(
          tester,
          f,
          name: name,
          start: start,
          overviewCamera: overviewCamera,
        );
      });
    }

    testWidgets('S04-14 AC4: saving a new property ends the overview: the '
        'Map tab shows the new property where mapStart says (Texas, with '
        'nothing placed)', (tester) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      final overviewCamera = f.surface.camera;

      await openSwitcher(tester);
      await tester.tap(sheetRow('Add property'));
      await tester.pumpAndSettle();
      await typeIn(tester, 'Name', 'Creek Place');
      await saveForm(tester);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);

      await openMapTab(tester);
      expectPropertyMap(
        tester,
        f,
        name: 'Creek Place',
        start: CenterOn(texasCenter, texasZoom),
        overviewCamera: overviewCamera,
      );
      expect(find.text(emptyMapTitle), findsOneWidget);
    });

    testWidgets('S04-14 AC4: system back on the Map tab ends the overview and '
        "stays on the Map tab, with the current property's map where "
        'mapStart says; lastPropertyId is unchanged', (tester) async {
      final (f, a, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      final overviewCamera = f.surface.camera;

      await systemBack(tester);
      expectPropertyMap(
        tester,
        f,
        name: 'Home Ranch',
        start: startA,
        overviewCamera: overviewCamera,
      );
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        2,
      );
      expect(await lastPropertyId(f.app), a.id);

      // And it can be entered again.
      await enterOverview(tester);
      expect(overviewFlag(tester), isTrue);
    });

    testWidgets('S04-14 AC4: system back on another tab leaves the '
        "overview alone: it is the Map tab's back", (tester) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();

      await systemBack(tester);
      expect(overviewFlag(tester), isTrue);
      await openMapTab(tester);
      expect(overview, findsOneWidget);
    });

    testWidgets('S04-14 AC4: system back with the sheet open over the '
        'overview closes the sheet only', (tester) async {
      final (f, _, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);
      await openSwitcher(tester);

      await systemBack(tester);
      expect(switcherHeading, findsNothing);
      expect(overview, findsOneWidget);
      expect(overviewFlag(tester), isTrue);
    });
  });

  group('S04-14 AC5: "Location on map" from the overview', () {
    Future<(FeatureTestApp, LogEntry)> ranchesWithEntry() async {
      final (f, a, _, feeder, _) = await twoRanches();
      final entry = await f.app.logWork(
        propertyId: a.id,
        activity: Activity.supplementalFood,
        description: 'Filled the feeder',
        date: DateTime.utc(2026, 7, 1),
      );
      await f.links.setFeatures(entry.id, [feeder.id]);
      return (f, entry);
    }

    Future<void> openFromEntry(WidgetTester tester, LogEntry entry) async {
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.text('Location on map: Feeder 4'));
      await tester.pumpAndSettle();
    }

    void expectFeederSheet(WidgetTester tester, FeatureTestApp f) {
      expect(overview, findsNothing);
      expect(overviewFlag(tester), isFalse);
      expect(find.byType(FeatureSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(FeatureSheet),
          matching: find.text('Feeder 4'),
        ),
        findsOneWidget,
      );
      expect(f.surface.camera!.moves.last, CenterOn(gp(30.005, -97.995), 17));
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    Future<void> closeFeatureSheet(WidgetTester tester) async {
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
    }

    testWidgets("S04-14 AC5: from the overview, an entry's \"Location on "
        "map\" opens the feature's sheet on its property's map", (
      tester,
    ) async {
      final (f, entry) = await ranchesWithEntry();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);

      await openFromEntry(tester, entry);
      expectFeederSheet(tester, f);

      // The link is done with: the overview can be entered again, and
      // stays.
      await closeFeatureSheet(tester);
      await enterOverview(tester);
      await openHomeTab(tester);
      await openMapTab(tester);
      expect(overview, findsOneWidget);
    });

    testWidgets('S04-14 AC5: it holds when the Map branch has opened a link '
        "before (R6.4's trace: OpensForProperty doesn't select again)", (
      tester,
    ) async {
      final (f, entry) = await ranchesWithEntry();
      await f.pump(tester);

      // The Map branch opens a link first, so its OpensForProperty is
      // already open.
      await openFromEntry(tester, entry);
      expectFeederSheet(tester, f);
      await closeFeatureSheet(tester);

      await enterOverview(tester);
      await openFromEntry(tester, entry);
      expectFeederSheet(tester, f);

      // Once more, after leaving and entering again.
      await closeFeatureSheet(tester);
      await enterOverview(tester);
      await openFromEntry(tester, entry);
      expectFeederSheet(tester, f);
    });
  });

  group('S04-14 AC6: a restart', () {
    testWidgets('S04-14 AC6: with the overview showing, the app restarts and '
        'the Map tab shows the last-used property; nothing in '
        'local_settings or the database changed', (tester) async {
      final (f, a, _, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      final before = await tester.runAsync(() => snapshot(f.db));
      expect(before!['local_settings'], isNotEmpty);

      await enterOverview(tester);
      await openHomeTab(tester);
      await openMapTab(tester);
      expect(overview, findsOneWidget);
      expect(await tester.runAsync(() => snapshot(f.db)), before);

      // Restarted.
      await tester.pumpWidget(const SizedBox());
      await f.pump(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await openMapTab(tester);
      expectPropertyMap(tester, f, name: 'Home Ranch', start: startA);
      expect(await lastPropertyId(f.app), a.id);
      expect(await tester.runAsync(() => snapshot(f.db)), before);
    });
  });

  group('S04-14 AC7: no property', () {
    testWidgets('S04-14 AC7: with no property, the Map tab shows "Add a '
        'property to get started" with the flag on', (tester) async {
      final f = FeatureTestApp();
      await f.pump(tester);
      await openMapTab(tester);
      expect(find.text('Add a property to get started'), findsOneWidget);

      ProviderScope.containerOf(tester.element(find.byType(NavigationBar)))
          .read(mapOverviewProvider.notifier)
          .show();
      await tester.pumpAndSettle();
      expect(overviewFlag(tester), isTrue);
      expect(find.text('Add a property to get started'), findsOneWidget);
      expect(overview, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-14 AC7: the overview showing when the last properties '
        'go (say by sync): "Add a property to get started"', (tester) async {
      final (f, a, b, _, _) = await twoRanches();
      await f.pump(tester);
      await openMapTab(tester);
      await enterOverview(tester);

      for (final id in [a.id, b.id]) {
        await (f.db.update(
          f.db.properties,
        )..where((row) => row.id.equals(id))).write(
          PropertiesCompanion(deletedAt: Value(DateTime.utc(2026, 12, 4))),
        );
      }
      await tester.pumpAndSettle();
      expect(find.text('Add a property to get started'), findsOneWidget);
      expect(overview, findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('S04-14 AC8: not while a tool runs', () {
    for (final tool in [
      Tool.drawing,
      Tool.shapeEdit,
      Tool.move,
      Tool.crosshair,
    ]) {
      testWidgets('S04-14 AC8: ${tool.name}: the title opens no sheet, so '
          '"All properties" can\'t be chosen', (tester) async {
        final (f, _, _, feeder, fence) = await twoRanches();
        await f.pump(tester);
        await openMapTab(tester);
        await startTool(tester, f, tool, feeder: feeder, fence: fence);

        expect(titleEnabled(tester), isFalse);
        await tester.tap(title, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(switcherHeading, findsNothing);
        expect(allRow, findsNothing);
        expect(overview, findsNothing);
        expect(overviewFlag(tester), isFalse);
        expect(appBarText('Home Ranch'), findsOneWidget);
      });
    }
  });

  group('S04-14 AC9: "Point at my location" and the overview', () {
    const fix = LocationFound(
      latitude: 30.751024,
      longitude: -98.675413,
      accuracyMeters: 8,
    );

    Future<PointTestApp> waitingForFix(WidgetTester tester) async {
      final map = PointTestApp();
      await map.app.addProperty('Bar B');
      await map.property('Rocking R');
      await map.pump(tester);
      await openMapTab(tester);
      await pointAtMyLocation(tester);
      expect(find.text(findingPositionText), findsOneWidget);
      expect(titleEnabled(tester), isTrue);

      // "Finding your position…" spins, so the frames are pumped by time.
      await tester.tap(title);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(switcherHeading, findsOneWidget);
      await tester.tap(allRow);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      return map;
    }

    void expectNothingShown() {
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text(findingPositionText), findsNothing);
      expect(find.text(locationOffMessage), findsNothing);
    }

    testWidgets('S04-14 AC9: the fix comes on the overview: no form, nothing '
        'saved, no message, on the overview or after leaving it', (
      tester,
    ) async {
      final map = await waitingForFix(tester);
      map.location.answer(fix);
      await tester.pump();
      await tester.pumpAndSettle();
      expectNothingShown();
      expect(overview, findsOneWidget);

      await systemBack(tester);
      expect(overview, findsNothing);
      expect(appBarText('Rocking R'), findsOneWidget);
      expectNothingShown();
      expect(await map.stored(), isEmpty);
    });

    testWidgets('S04-14 AC9: the fix comes after leaving the overview: no '
        'form, nothing saved, no message', (tester) async {
      final map = await waitingForFix(tester);
      await systemBack(tester);
      expect(overview, findsNothing);

      map.location.answer(fix);
      await tester.pump();
      await tester.pumpAndSettle();
      expectNothingShown();
      expect(await map.stored(), isEmpty);
    });

    testWidgets('S04-14 AC9: a failed request (location off) on the overview '
        'shows no message', (tester) async {
      final map = await waitingForFix(tester);
      map.location.answer(const LocationOff());
      await tester.pumpAndSettle();
      expectNothingShown();
      await systemBack(tester);
      expectNothingShown();
    });
  });
}
