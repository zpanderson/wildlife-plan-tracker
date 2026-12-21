// S05-20 (D43): what ends a map tool's unsaved work asks first, at the
// place that ends it. Another property about to become current, by any
// caller, asks "Discard your drawing on Home Ranch?" (or the tool's own
// title) inside D25's one function (AC1 to AC3); the property the tools run
// on, or another tab, asks nothing (AC4); a tool with nothing unsaved asks
// nothing (AC5); the title stays off (AC6); a changed form is asked before
// the tool (AC7); the dialog is on S04-43's list (AC8); a change of the
// view shown asks too (AC9), a filter that keeps it doesn't (AC10).
// S05-27 AC3 and AC4: a Map link that keeps the view asks too, and its
// token is checked after the question. With the fake surface; today is Nov
// 28, 2026.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart'
    show CenterOn, pointZoom;
import 'package:wildlife_plan_tracker/core/map/map_scene.dart' show boundaryId;
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_data.dart'
    show showHiddenFeature;
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/boundary_box_helpers.dart' show GatedBoundaryPlaces;
import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/place_write_fakes.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import '../../support/system_bar_surfaces.dart' show barSurfaces;
import '../../support/test_app.dart' show appBarText;
import '../../support/year_map_helpers.dart';

/// The four tools S05-20 asks about.
enum Tool { drawing, move, shape, boundary }

/// Where a feeder's point is dragged to, and a shape's vertex.
final movedTo = gp(30.007, -97.993);
final vertexTo = gp(30.02, -97.97);

/// Home Ranch (current) with its boundary, Feeder 4 and Food plot 2, and
/// Creek Place beside it.
class Ranch {
  Ranch._(this.map, this.home, this.creek, this.feeder, this.plot);

  final FeatureTestApp map;
  final Property home;
  final Property creek;
  final String feeder;
  final String plot;

  static Future<Ranch> make() async {
    final map = FeatureTestApp();
    final home = await map.property('Home Ranch');
    await map.app.properties.setBoundary(home.id, rectangle);
    final feeder = await map.feeder(
      home.id,
      'Feeder 4',
      at: gp(30.005, -97.995),
    );
    final plot = await map.add(
      home.id,
      'Food plot 2',
      rectangle,
      activity: Activity.supplementalFood,
    );
    final creek = await map.app.addProperty('Creek Place');
    return Ranch._(map, home, creek, feeder.info.id, plot.info.id);
  }

  /// Pumps the app and opens the Map tab.
  Future<void> open(WidgetTester tester) async {
    await map.pump(tester);
    await openMapTab(tester);
  }

  Future<String?> current() =>
      map.app.settings.getValue(SettingKeys.lastPropertyId);

  /// What is stored for the feeder, the plot and the boundary.
  Future<List<String?>> stored() async => [
    (await map.row(feeder)).geometry,
    (await map.row(plot)).geometry,
    (await map.app.properties.getById(home.id))!.boundary,
  ];

  /// Starts [tool] on the Map tab with unsaved work, or with none when
  /// [unsaved] is false (a drawing with no point, a "Move" not dragged, an
  /// edit with no move).
  Future<void> start(
    WidgetTester tester,
    Tool tool, {
    bool unsaved = true,
  }) async {
    switch (tool) {
      case Tool.drawing:
        await tester.tap(find.text(addLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(AddSheetTexts.line));
        await tester.pumpAndSettle();
        if (unsaved) map.surface.tap(gp(30.002, -97.998));
      case Tool.move:
        await sheetButton(tester, feeder, FeatureSheetTexts.move);
        if (unsaved) map.surface.dragMarker(feeder, movedTo);
      case Tool.shape:
        await sheetButton(tester, plot, FeatureSheetTexts.editShape);
        if (unsaved) map.surface.dragVertex(plot, 2, [vertexTo]);
      case Tool.boundary:
        map.surface.tapBoundary();
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byType(BoundarySheet),
            matching: find.text(BoundaryTexts.editShape),
          ),
        );
        await tester.pumpAndSettle();
        if (unsaved) map.surface.dragVertex(boundaryId, 2, [vertexTo]);
    }
    await tester.pumpAndSettle();
    expect(toolBar(tool), findsOneWidget, reason: tool.name);
  }

  /// Opens feature [id]'s sheet and taps [label].
  Future<void> sheetButton(WidgetTester tester, String id, String label) async {
    map.surface.tapFeature(id);
    await tester.pumpAndSettle();
    final button = find.descendant(
      of: find.byType(FeatureSheet),
      matching: find.text(label),
    );
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// The tool is on the Map tab with its unsaved work (AC2, AC4).
  void expectKept(Tool tool) {
    expect(toolBar(tool), findsOneWidget, reason: tool.name);
    final scene = map.surface.scene;
    switch (tool) {
      case Tool.drawing:
        expect(scene.sketch!.points, [gp(30.002, -97.998)]);
      case Tool.move:
        expect(
          scene.points.singleWhere((p) => p.featureId == feeder).point,
          movedTo,
        );
      case Tool.shape || Tool.boundary:
        expect(scene.handles.map((h) => h.point), contains(vertexTo));
    }
  }
}

/// The bar of [tool].
Finder toolBar(Tool tool) => find.byKey(
  ValueKey(switch (tool) {
    Tool.drawing => 'drawing-bar',
    Tool.move => 'crosshair-bar',
    Tool.shape || Tool.boundary => 'shape-edit-bar',
  }),
);

/// No tool's bar shows on the Map tab.
void expectNoTool() {
  for (final tool in Tool.values) {
    expect(toolBar(tool), findsNothing, reason: tool.name);
  }
}

/// S05-20's title for [tool] on Home Ranch ("Texts and labels").
String titleFor(Tool tool) => switch (tool) {
  Tool.drawing => 'Discard your drawing on Home Ranch?',
  Tool.move => 'Discard the move of Feeder 4 on Home Ranch?',
  Tool.shape => 'Discard changes to the shape of Food plot 2 on Home Ranch?',
  Tool.boundary => 'Discard changes to the property boundary on Home Ranch?',
};

/// The property title in the app bar on screen.
Finder get title => find.descendant(
  of: find.byType(AppBar),
  matching: find.byType(PropertyTitle),
);

bool titleEnabled(WidgetTester tester) =>
    tester.widget<PropertyTitle>(title).enabled;

Finder switcherRow(String name) => find.ancestor(
  of: find.descendant(of: find.byType(BottomSheet), matching: find.text(name)),
  matching: find.byType(ListTile),
);

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(navTab(label));
  await tester.pumpAndSettle();
}

/// Home's "Switch property", choosing [name].
Future<void> chooseOnHome(WidgetTester tester, String name) async {
  await openTab(tester, 'Home');
  await tester.tap(title);
  await tester.pumpAndSettle();
  await tester.tap(switcherRow(name));
  await tester.pumpAndSettle();
}

/// Taps a notification whose route is [route].
void tapReminder(Ranch r, String route) => r.map.app.notifications.tap(
  notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8)),
);

/// The callers of AC1 that make Creek Place current from the Home side.
enum Caller { homePicker, propertiesList, reminder }

Future<void> chooseCreek(WidgetTester tester, Ranch r, Caller caller) async {
  switch (caller) {
    case Caller.homePicker:
      await chooseOnHome(tester, 'Creek Place');
    case Caller.propertiesList:
      await openTab(tester, 'Properties');
      await tester.tap(
        find.ancestor(
          of: find.text('Creek Place'),
          matching: find.byType(ListTile),
        ),
      );
      await tester.pumpAndSettle();
    case Caller.reminder:
      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
  }
}

/// The height of S05-20's button [label].
double buttonHeight(WidgetTester tester, String label) => tester
    .getSize(
      find.ancestor(
        of: find.descendant(of: toolDiscardDialog, matching: find.text(label)),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      ),
    )
    .height;

/// A property repository whose `setBoundary` waits for [gate] while it is
/// set (QA S05-20 AC5, round 9).
class _HeldBoundary extends PropertyRepository {
  _HeldBoundary(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  /// Changed on 2026-12-06 by S05-8: the boundary's "Edit shape" saves
  /// through its place writes (`boundaryPlaces.fix`), not `setBoundary`,
  /// so those wait too, for the same gate.
  late final _places = GatedBoundaryPlaces(this);

  @override
  GatedBoundaryPlaces get boundaryPlaces => _places;

  Completer<void>? get gate => _places.gate;
  set gate(Completer<void>? value) => _places.gate = value;

  @override
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    final held = gate;
    if (held != null) await held.future;
    return super.setBoundary(propertyId, area);
  }
}

/// Pumps [r]'s app with [properties] as its property repository, on the
/// Map tab (QA round 9).
Future<void> _openHeld(
  WidgetTester tester,
  Ranch r,
  _HeldBoundary properties,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...r.map.app.overrides,
        ...mapOverrides(
          tiles: r.map.tiles,
          surface: r.map.surface,
          location: r.map.location,
        ),
        propertyRepositoryProvider.overrideWithValue(properties),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
}

/// The shape edit bar's [label] button.
Finder _editBarButton(String label) => find.descendant(
  of: find.byKey(const ValueKey('shape-edit-bar')),
  matching: find.text(label),
);

void main() {
  group(
    'S05-20 AC1: one dialog asks first, naming the tool and the property',
    () {
      for (final tool in Tool.values) {
        testWidgets('S05-20 AC1: ${tool.name} with unsaved work, Creek Place '
            'chosen on Home: "${titleFor(tool)}" with the forms\' sentence, '
            '"Keep editing" and "Discard"; nothing has changed under it', (
          tester,
        ) async {
          final r = await Ranch.make();
          await r.open(tester);
          await r.start(tester, tool);
          await chooseOnHome(tester, 'Creek Place');
          expect(toolDiscardDialog, findsOneWidget);
          expect(
            find.byType(AlertDialog),
            findsOneWidget,
            reason: 'one dialog',
          );
          expect(toolDiscardTitled(titleFor(tool)), findsOneWidget);
          expect(
            find.descendant(
              of: toolDiscardDialog,
              matching: find.text(DiscardTexts.text),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: toolDiscardDialog,
              matching: find.text(DiscardTexts.keepEditing),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: toolDiscardDialog,
              matching: find.text(DiscardTexts.discard),
            ),
            findsOneWidget,
          );
          expect(await r.current(), r.home.id);
        });
      }

      for (final caller in Caller.values) {
        testWidgets('S05-20 AC1: a drawing with a point, Creek Place chosen '
            'from ${caller.name}: the dialog asks first', (tester) async {
          final r = await Ranch.make();
          await r.open(tester);
          await r.start(tester, Tool.drawing);
          await chooseCreek(tester, r, caller);
          expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
          expect(await r.current(), r.home.id);
          await answerToolQuestion(tester, discard: true);
          expect(await r.current(), r.creek.id);
          expect(toolDiscardDialog, findsNothing, reason: 'asked once');
        });
      }

      testWidgets('S05-20 AC1: a reminder\'s pushed route for another property '
          '(the Agenda) asks before it opens; "Keep editing" opens nothing', (
        tester,
      ) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, Tool.drawing);
        final agenda = AppRoutes.agenda(r.creek.id, (year: 2026, month: 12));
        tapReminder(r, agenda);
        await tester.pumpAndSettle();
        expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
        await answerToolQuestion(tester, discard: false);
        expect(find.text('Agenda'), findsNothing);
        expect(await r.current(), r.home.id);
        r.expectKept(Tool.drawing);

        tapReminder(r, agenda);
        await tester.pumpAndSettle();
        await answerToolQuestion(tester, discard: true);
        expect(await r.current(), r.creek.id);
        expect(toolDiscardDialog, findsNothing, reason: 'asked once');
      });

      testWidgets('S05-20 AC1: a route for another property pushed another '
          'way than a reminder (the Agenda) asks when it opens; "Keep '
          'editing" closes it and keeps the property and the drawing', (
        tester,
      ) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, Tool.drawing);
        await pushTo(
          tester,
          AppRoutes.agenda(r.creek.id, (year: 2026, month: 12)),
        );
        expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
        await answerToolQuestion(tester, discard: false);
        expect(find.text('Agenda'), findsNothing);
        expect(await r.current(), r.home.id);
        expect(appBarText('Home Ranch'), findsOneWidget);
        r.expectKept(Tool.drawing);
      });

      testWidgets('S05-20 AC1: the Map tab\'s own route for another property '
          '(a link) asks when it opens; "Keep editing" keeps the property and '
          'the drawing', (tester) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, Tool.drawing);
        await openTab(tester, 'Entries');
        await goTo(tester, AppRoutes.mapOf(r.creek.id));
        expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
        await answerToolQuestion(tester, discard: false);
        expect(await r.current(), r.home.id);
        await openMapTab(tester);
        expect(appBarText('Home Ranch'), findsOneWidget);
        r.expectKept(Tool.drawing);
      });

      testWidgets('S05-20 AC1 (the analyst\'s assumption): Add property\'s '
          'save asks; "Keep editing" keeps the new property saved and the form '
          'closed, Home shows Home Ranch, and the drawing is there', (
        tester,
      ) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, Tool.drawing);
        await openTab(tester, 'Home');
        await tester.tap(title);
        await tester.pumpAndSettle();
        await tester.tap(switcherRow('Add property'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Name'),
          'River Bend',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
        await answerToolQuestion(tester, discard: false);

        final saved = await r.map.app.properties.getAll();
        expect(saved.map((p) => p.name), contains('River Bend'));
        expect(await r.current(), r.home.id);
        expect(appBarText('Add property'), findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        await openMapTab(tester);
        r.expectKept(Tool.drawing);
      });

      testWidgets('S05-20 AC1 (the analyst\'s assumption): Add property\'s '
          'save with "Discard": the new property is saved and current, and the '
          'drawing has ended', (tester) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, Tool.drawing);
        await openTab(tester, 'Home');
        await tester.tap(title);
        await tester.pumpAndSettle();
        await tester.tap(switcherRow('Add property'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Name'),
          'River Bend',
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        await answerToolQuestion(tester, discard: true);
        final river = (await r.map.app.properties.getAll()).singleWhere(
          (p) => p.name == 'River Bend',
        );
        expect(await r.current(), river.id);
        expect(appBarText('River Bend'), findsOneWidget);
        await openMapTab(tester);
        expectNoTool();
      });
    },
  );

  group('S05-20 AC2 and AC3: "Keep editing" and "Discard"', () {
    for (final tool in Tool.values) {
      testWidgets('S05-20 AC2: ${tool.name}: "Keep editing" leaves the '
          'property, the tool and the Map tab as they were, and nothing is '
          'written', (tester) async {
        final r = await Ranch.make();
        final before = await r.stored();
        await r.open(tester);
        await r.start(tester, tool);
        await chooseOnHome(tester, 'Creek Place');
        await answerToolQuestion(tester, discard: false);
        expect(find.byType(AlertDialog), findsNothing);
        expect(await r.current(), r.home.id);
        expect(appBarText('Home Ranch'), findsOneWidget);
        await openMapTab(tester);
        expect(appBarText('Home Ranch'), findsOneWidget);
        r.expectKept(tool);
        expect(await r.stored(), before);
      });

      testWidgets('S05-20 AC3: ${tool.name}: "Discard" ends the tool, writes '
          'nothing, and Creek Place becomes current', (tester) async {
        final r = await Ranch.make();
        final before = await r.stored();
        await r.open(tester);
        await r.start(tester, tool);
        await chooseOnHome(tester, 'Creek Place');
        await answerToolQuestion(tester, discard: true);
        expect(await r.current(), r.creek.id);
        expect(appBarText('Creek Place'), findsOneWidget);
        await openMapTab(tester);
        expect(appBarText('Creek Place'), findsOneWidget);
        expectNoTool();
        expect(await r.stored(), before);
        // Back on Home Ranch, nothing of it is left either.
        await chooseOnHome(tester, 'Home Ranch');
        await openMapTab(tester);
        expectNoTool();
        expect(await r.stored(), before);
      });
    }

    testWidgets('S05-20 AC2: "Keep editing" on the question over "Move '
        'Feeder 4 here?" goes back to the box, whose answer then writes', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.move);
      r.map.surface.endMarkerDrag(r.feeder);
      await tester.pumpAndSettle();
      final box = find.text(moveFeatureTitle('Feeder 4'));
      expect(box, findsOneWidget);
      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      expect(toolDiscardTitled(titleFor(Tool.move)), findsOneWidget);
      await answerToolQuestion(tester, discard: false);
      expect(box, findsOneWidget);
      await tester.tap(find.text('Move'));
      await tester.pumpAndSettle();
      expect(
        (await r.map.row(r.feeder)).geometry,
        toGeoJson(PointGeometry(movedTo)),
      );
      expect(await r.current(), r.home.id);
    });
  });

  group('S05-20 AC3: "Discard" ends the tool itself', () {
    testWidgets('S05-20 AC3: Creek Place chosen ("Discard"), then Home Ranch '
        'again, both on Home: the Map tab, which saw neither change, shows '
        'Home Ranch with no tool', (tester) async {
      final r = await Ranch.make();
      final before = await r.stored();
      await r.open(tester);
      await r.start(tester, Tool.shape);
      await chooseOnHome(tester, 'Creek Place');
      await answerToolQuestion(tester, discard: true);
      await chooseOnHome(tester, 'Home Ranch');
      expect(find.byType(AlertDialog), findsNothing);
      await openMapTab(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expectNoTool();
      expect(await r.stored(), before);
    });
  });

  group('S05-20 AC5: a tool whose write runs holds nothing unsaved', () {
    testWidgets('S05-20 AC5: "Move" answered and its write held: a reminder '
        'for Creek Place asks nothing and goes on, and the write lands', (
      tester,
    ) async {
      final r = await Ranch.make();
      final features = GatedPlacesFeatures(r.map.db, clock: r.map.app.clock);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...r.map.app.overrides,
            ...mapOverrides(
              tiles: r.map.tiles,
              surface: r.map.surface,
              location: r.map.location,
            ),
            mapFeatureRepositoryProvider.overrideWithValue(features),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await r.start(tester, Tool.move);
      r.map.surface.endMarkerDrag(r.feeder);
      await tester.pumpAndSettle();
      features.places.hold();
      await tester.tap(find.text('Move'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      expect(toolDiscardDialog, findsNothing);
      expect(await r.current(), r.creek.id);
      features.places.gate!.complete();
      await tester.pumpAndSettle();
      expect(
        (await r.map.row(r.feeder)).geometry,
        toGeoJson(PointGeometry(movedTo)),
      );
    });
  });

  group('S05-20 AC4: the same property, or another tab, asks nothing', () {
    for (final tool in Tool.values) {
      testWidgets('S05-20 AC4: ${tool.name}: another tab and back, then a '
          'reminder for Home Ranch itself: nothing is asked, and the tool is '
          'there as left each time', (tester) async {
        final r = await Ranch.make();
        final before = await r.stored();
        await r.open(tester);
        await r.start(tester, tool);
        for (final tab in ['Home', 'Entries', 'Properties']) {
          await openTab(tester, tab);
          expect(find.byType(AlertDialog), findsNothing, reason: tab);
          await openMapTab(tester);
          r.expectKept(tool);
        }
        tapReminder(r, '/home?propertyId=${r.home.id}');
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        // Choosing Home Ranch on Home asks nothing either.
        await chooseOnHome(tester, 'Home Ranch');
        expect(find.byType(AlertDialog), findsNothing);
        await openMapTab(tester);
        r.expectKept(tool);
        expect(await r.stored(), before);
      });
    }
  });

  group('S05-20 AC5: a tool with nothing unsaved asks nothing', () {
    for (final tool in Tool.values) {
      testWidgets('S05-20 AC5: ${tool.name} with nothing unsaved: Creek Place '
          'becomes current at once, and the tool has ended', (tester) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, tool, unsaved: false);
        await chooseOnHome(tester, 'Creek Place');
        expect(find.byType(AlertDialog), findsNothing);
        expect(await r.current(), r.creek.id);
        await openMapTab(tester);
        expect(appBarText('Creek Place'), findsOneWidget);
        expectNoTool();
        await chooseOnHome(tester, 'Home Ranch');
        await openMapTab(tester);
        expectNoTool();
      });
    }

    testWidgets('S05-20 AC5: moves that put every point back are no change', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.shape);
      r.map.surface.dragVertex(r.plot, 2, [rectangle.parts.first.outer[2]]);
      await tester.pumpAndSettle();
      await chooseOnHome(tester, 'Creek Place');
      expect(find.byType(AlertDialog), findsNothing);
      expect(await r.current(), r.creek.id);
    });
  });

  group('S05-20 AC6: the Map tab\'s title while a tool runs', () {
    for (final tool in Tool.values) {
      testWidgets('S05-20 AC6: ${tool.name}: the title stays disabled', (
        tester,
      ) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, tool);
        expect(titleEnabled(tester), isFalse);
        await tester.tap(title, warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(find.byType(BottomSheet), findsNothing);
      });
    }
  });

  group('S05-20 AC7: a changed form on the stack, then the tool', () {
    /// A line with two points, "Finish", and its form with a name typed.
    Future<Ranch> formOverDrawing(WidgetTester tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      r.map.surface.tap(gp(30.004, -97.996));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: toolBar(Tool.drawing),
          matching: find.text('Finish'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'),
        'North fence',
      );
      await tester.pump();
      return r;
    }

    testWidgets('S05-20 AC7: the form is asked, then the tool, each once; '
        '"Discard" on both goes on to Home with Creek Place current', (
      tester,
    ) async {
      final r = await formOverDrawing(tester);
      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      expect(toolDiscardDialog, findsNothing, reason: 'the form first');
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
      await answerToolQuestion(tester, discard: true);
      expect(find.byType(AlertDialog), findsNothing, reason: 'each once');
      expect(await r.current(), r.creek.id);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(
        await r.map.db.select(r.map.db.mapFeatures).get(),
        hasLength(2),
        reason: 'nothing added',
      );
    });

    testWidgets('S05-20 AC7: "Keep editing" on the form asks no tool; the '
        'form and the drawing are as they were', (tester) async {
      final r = await formOverDrawing(tester);
      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('North fence'), findsOneWidget);
      expect(await r.current(), r.home.id);
      Navigator.of(tester.element(find.byType(FeatureFormScreen))).pop();
      await tester.pumpAndSettle();
      expect(toolBar(Tool.drawing), findsOneWidget);
      expect(r.map.surface.scene.sketch!.points, hasLength(2));
    });

    testWidgets('S05-20 AC7: "Discard" on the form, then "Keep editing" on '
        'the tool: the navigation is dropped, and the form, with its name, '
        'and the drawing are as they were', (tester) async {
      final r = await formOverDrawing(tester);
      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      await answerToolQuestion(tester, discard: false);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await r.current(), r.home.id);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(find.text('North fence'), findsOneWidget);
      // The form is still changed: Back asks.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(toolBar(Tool.drawing), findsOneWidget);
      expect(r.map.surface.scene.sketch!.points, hasLength(2));
    });
  });

  group('S05-20 AC8: the new dialog', () {
    test('S05-20 AC8: it is on S04-43\'s guard list', () {
      expect(
        barSurfaces.map((s) => s.scanKey),
        contains(
          'dialog features/map/map_screen.dart _PropertyMapState._askDiscardTool',
        ),
      );
    });

    testWidgets('S05-20 AC8: its buttons are at least 48 dp', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      await chooseOnHome(tester, 'Creek Place');
      for (final label in [DiscardTexts.keepEditing, DiscardTexts.discard]) {
        expect(
          buttonHeight(tester, label),
          greaterThanOrEqualTo(48),
          reason: label,
        );
      }
    });

    test('S05-20 AC1: the titles, by tool ("Texts and labels")', () {
      expect(
        ToolDiscardTexts.drawing('Home Ranch'),
        'Discard your drawing on Home Ranch?',
      );
      expect(
        ToolDiscardTexts.move('Feeder 4', 'Home Ranch'),
        'Discard the move of Feeder 4 on Home Ranch?',
      );
      expect(
        ToolDiscardTexts.shape('Food plot 2', 'Home Ranch'),
        'Discard changes to the shape of Food plot 2 on Home Ranch?',
      );
      expect(
        ToolDiscardTexts.boundary('Home Ranch'),
        'Discard changes to the property boundary on Home Ranch?',
      );
      expect(DiscardTexts.text, "What you changed here won't be saved.");
    });
  });

  group('S05-20 AC9: a change of the view shown asks first', () {
    /// Starts a drawing with a point, "Move" dragged or a changed "Edit
    /// shape" on Hilltop Ranch's map.
    Future<void> startOn(
      WidgetTester tester,
      YearRanch ranch,
      Tool tool, {
      String? plot,
    }) async {
      switch (tool) {
        case Tool.drawing:
          await tester.tap(find.text(addLabel));
          await tester.pumpAndSettle();
          await tester.tap(find.text(AddSheetTexts.line));
          await tester.pumpAndSettle();
          ranch.map.surface.tap(gp(30.75, -98.66));
        case Tool.move:
          ranch.map.surface.tapFeature(ranch.f3);
          await tester.pumpAndSettle();
          await tester.tap(featureSheetButton(FeatureSheetTexts.move));
          await tester.pumpAndSettle();
          ranch.map.surface.dragMarker(ranch.f3, gp(30.74, -98.65));
        case Tool.shape || Tool.boundary:
          ranch.map.surface.tapFeature(plot!);
          await tester.pumpAndSettle();
          await tester.tap(featureSheetButton(FeatureSheetTexts.editShape));
          await tester.pumpAndSettle();
          ranch.map.surface.dragVertex(plot, 2, [vertexTo]);
      }
      await tester.pumpAndSettle();
      expect(toolBar(tool), findsOneWidget);
    }

    String hilltopTitle(Tool tool) => switch (tool) {
      Tool.drawing => 'Discard your drawing on Hilltop Ranch?',
      Tool.move => 'Discard the move of Feeder 3 on Hilltop Ranch?',
      _ => 'Discard changes to the shape of Food plot 1 on Hilltop Ranch?',
    };

    for (final tool in [Tool.drawing, Tool.move, Tool.shape]) {
      testWidgets('S05-20 AC9: ${tool.name}: another year chosen in '
          '"Filters" asks first; "Keep editing" leaves the view, the saved '
          'filter, the chips and the tool; "Discard" ends the tool and the '
          'year is chosen', (tester) async {
        final ranch = await YearRanch.make();
        final plot = await ranch.map.add(
          ranch.property.id,
          'Food plot 1',
          rectangle,
          activity: Activity.supplementalFood,
        );
        await ranch.open(tester);
        await startOn(tester, ranch, tool, plot: plot.info.id);

        await openFiltersSheet(tester);
        await tapInSheet(tester, yearChip(2023));
        expect(toolDiscardTitled(hilltopTitle(tool)), findsOneWidget);
        await answerToolQuestion(tester, discard: false);
        expect(
          tester.widget<ChoiceChip>(yearChip(null)).selected,
          isTrue,
          reason: 'the chips stay',
        );
        expect(tester.widget<ChoiceChip>(yearChip(2023)).selected, isFalse);
        expect((await ranch.storedFilter()).year, isNull);
        await closeFiltersSheet(tester);
        expect(yearCard, findsNothing);
        expect(toolBar(tool), findsOneWidget);

        await openFiltersSheet(tester);
        await tapInSheet(tester, yearChip(2023));
        await answerToolQuestion(tester, discard: true);
        expect(tester.widget<ChoiceChip>(yearChip(2023)).selected, isTrue);
        await closeFiltersSheet(tester);
        expect((await ranch.storedFilter()).year, 2023);
        expect(yearCard, findsOneWidget);
        expectNoTool();
        // Nothing was written.
        expect(
          (await ranch.map.row(ranch.f3)).geometry,
          toGeoJson(PointGeometry(gp(30.731, -98.655))),
        );
        expect(
          (await ranch.map.row(plot.info.id)).geometry,
          toGeoJson(rectangle),
        );
      });
    }

    testWidgets('S05-20 AC9: "Show everything" with the current year chosen '
        'changes the view, so it asks too', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2026));
      await ranch.open(tester);
      await startOn(tester, ranch, Tool.drawing);
      await openFiltersSheet(tester);
      await tapInSheet(tester, find.text(MapFilterTexts.showEverything));
      expect(toolDiscardTitled(hilltopTitle(Tool.drawing)), findsOneWidget);
      await answerToolQuestion(tester, discard: false);
      expect((await ranch.storedFilter()).year, 2026);
      await closeFiltersSheet(tester);
      expect(toolBar(Tool.drawing), findsOneWidget);
    });

    testWidgets('S05-20 AC9: an entry\'s "Location on map" with a date, '
        'opened from another tab, asks first; "Keep editing" drops the '
        'route (no visit, no sheet, the camera stays) and keeps the drawing; '
        '"Discard" ends it and the visit begins with the sheet', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await startOn(tester, ranch, Tool.drawing);
      final moves = [...ranch.map.surface.camera!.moves];
      final link = AppRoutes.mapFeature(
        ranch.property.id,
        ranch.f1,
        on: DateTime.utc(2024, 2, 3),
      );

      await openTab(tester, 'Entries');
      await goTo(tester, link);
      expect(toolDiscardTitled(hilltopTitle(Tool.drawing)), findsOneWidget);
      await answerToolQuestion(tester, discard: false);
      expect(find.byKey(const ValueKey('map-visit-card')), findsNothing);
      expect(featureSheet, findsNothing);
      expect(ranch.map.surface.camera!.moves, moves);
      expect(toolBar(Tool.drawing), findsOneWidget);
      expect(ranch.map.surface.scene.sketch!.points, hasLength(1));

      await openTab(tester, 'Entries');
      await goTo(tester, link);
      await answerToolQuestion(tester, discard: true);
      expect(find.byKey(const ValueKey('map-visit-card')), findsOneWidget);
      expect(featureSheet, findsOneWidget);
      expectNoTool();
    });

    // Renamed on 2026-12-07 by S05-27 (QA round 9's T3 note): "as built"
    // quoted AC9's words, not an observation; the test is unchanged.
    testWidgets('S05-20 AC9 (S05-3, S05-12): a tool with nothing '
        'unsaved, and the crosshair, end with the view and nothing is '
        'asked', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2023));
      expect(find.byType(AlertDialog), findsNothing);
      await closeFiltersSheet(tester);
      expectNoTool();

      await tester.tap(yearCardShowToday);
      await tester.pumpAndSettle();
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      await openFiltersSheet(tester);
      await tapInSheet(tester, yearChip(2025));
      expect(find.byType(AlertDialog), findsNothing);
      await closeFiltersSheet(tester);
      expect(find.byKey(const ValueKey('map-crosshair')), findsNothing);
    });

    testWidgets('S05-20 AC9 (D05-4): "Clear" on the filter bar with the '
        'current year chosen keeps the view, so it asks nothing and the '
        'drawing goes on', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(
        MapFilter(year: 2026, hiddenActivities: [Activity.supplementalFood]),
      );
      await ranch.open(tester);
      await startOn(tester, ranch, Tool.drawing);
      await tester.tap(
        find.descendant(
          of: filterBar,
          matching: find.text(MapFilterTexts.clear),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(toolBar(Tool.drawing), findsOneWidget);
      final stored = await ranch.storedFilter();
      expect(stored.year, 2026);
      expect(stored.hiddenActivities, isEmpty);
    });
  });

  group('S05-20 AC9: "Show" on a snack bar gives the Map tab its filter', () {
    testWidgets('S05-20 AC9: the filter "Show" would save goes to the Map '
        'tab\'s question first: "Keep editing" (false) saves nothing and '
        'is no failure; nothing asked (null) saves it', (tester) async {
      final map = FeatureTestApp();
      final property = await map.property('Hilltop Ranch');
      final feeder = await map.feeder(property.id, 'Feeder 4');
      final store = MapFilterStore(map.app.settings);
      await store.save(
        property.id,
        MapFilter(hiddenTypes: [MapFeatureType.feeder]),
      );
      late WidgetRef ref;
      await tester.pumpWidget(
        ProviderScope(
          overrides: map.app.overrides,
          child: Consumer(
            builder: (context, r, _) {
              ref = r;
              return const SizedBox();
            },
          ),
        ),
      );
      final given = <MapFilter>[];
      expect(
        await showHiddenFeature(
          ref,
          property.id,
          feeder.info,
          askBefore: (filter) {
            given.add(filter);
            return Future.value(false);
          },
        ),
        isTrue,
      );
      expect(given.single.hiddenTypes, isEmpty);
      expect((await store.load(property.id)).hiddenTypes, {
        MapFeatureType.feeder,
      });

      expect(
        await showHiddenFeature(
          ref,
          property.id,
          feeder.info,
          askBefore: (_) => null,
        ),
        isTrue,
      );
      expect((await store.load(property.id)).hiddenTypes, isEmpty);
    });
  });

  group('S05-20 AC10: a filter that keeps the view asks nothing', () {
    testWidgets('S05-20 AC10: an activity chip, a type chip and "Only '
        'features with work logged" during a drawing with a point: nothing '
        'is asked, the drawing goes on, and each filter is saved', (
      tester,
    ) async {
      final ranch = await YearRanch.make();
      await ranch.saveFilter(MapFilter(year: 2026));
      await ranch.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      ranch.map.surface.tap(gp(30.75, -98.66));
      await tester.pumpAndSettle();

      await openFiltersSheet(tester);
      await tapInSheet(
        tester,
        find.byKey(const ValueKey('filter-activity-census')),
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect((await ranch.storedFilter()).hiddenActivities, {Activity.census});
      await tapInSheet(
        tester,
        find.byKey(ValueKey('filter-type-${MapFeatureType.feeder.name}')),
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect((await ranch.storedFilter()).hiddenTypes, {MapFeatureType.feeder});
      final onlyBefore = (await ranch.storedFilter()).onlyWithWork;
      await tapInSheet(tester, onlyWithWorkSwitch);
      expect(find.byType(AlertDialog), findsNothing);
      expect((await ranch.storedFilter()).onlyWithWork, !onlyBefore);
      await closeFiltersSheet(tester);
      expect(toolBar(Tool.drawing), findsOneWidget);
      expect(ranch.map.surface.scene.sketch!.points, hasLength(1));
    });
  });

  group('QA S05-20 (round 9)', () {
    testWidgets('QA S05-20 AC2 (round 9): "Keep editing" from the Properties '
        'list keeps the list on screen, Home Ranch current and the drawing; '
        'nothing is written', (tester) async {
      final r = await Ranch.make();
      final before = await r.stored();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      await chooseCreek(tester, r, Caller.propertiesList);
      expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
      await answerToolQuestion(tester, discard: false);
      expect(find.byType(AlertDialog), findsNothing);
      expect(locationOf(tester), AppRoutes.properties);
      expect(await r.current(), r.home.id);
      await openMapTab(tester);
      expect(appBarText('Home Ranch'), findsOneWidget);
      r.expectKept(Tool.drawing);
      expect(await r.stored(), before);
    });

    for (final tool in Tool.values) {
      testWidgets('QA S05-20 AC2 (round 9): ${tool.name}: "Keep editing" on a '
          'reminder\'s Home route for Creek Place drops the tap: the Map tab '
          'stays on screen with the tool, Home Ranch is current, and nothing '
          'is written', (tester) async {
        final r = await Ranch.make();
        final before = await r.stored();
        await r.open(tester);
        await r.start(tester, tool);
        tapReminder(r, '/home?propertyId=${r.creek.id}');
        await tester.pumpAndSettle();
        expect(toolDiscardTitled(titleFor(tool)), findsOneWidget);
        await answerToolQuestion(tester, discard: false);
        expect(find.byType(AlertDialog), findsNothing);
        expect(locationOf(tester), startsWith(AppRoutes.map));
        expect(await r.current(), r.home.id);
        expect(appBarText('Home Ranch'), findsOneWidget);
        r.expectKept(tool);
        expect(await r.stored(), before);
      });
    }

    testWidgets('QA S05-20 (round 9): Home\'s picker asks, and a reminder for '
        'Creek Place that comes while the question shows shares it: one '
        'dialog; "Keep editing" drops both: the picker closes, Home shows '
        'Home Ranch, and the drawing is kept', (tester) async {
      // With "Discard", or with a reminder for Home Ranch itself, the
      // picker's late pop takes the last page off the stack (D05-5).
      final r = await Ranch.make();
      final before = await r.stored();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      await chooseOnHome(tester, 'Creek Place');
      expect(toolDiscardDialog, findsOneWidget);
      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'shared');
      await answerToolQuestion(tester, discard: false);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(BottomSheet), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(await r.current(), r.home.id);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await openMapTab(tester);
      r.expectKept(Tool.drawing);
      expect(await r.stored(), before);
    });

    // A feature's shape edit whose write runs: shape_edit_round24_qa_test's
    // "QA S04-33 AC4, S05-20 AC5" test (renamed in round 9).
    testWidgets('QA S05-20 AC5 (round 9): the boundary\'s shape edit whose '
        'Save writes holds nothing: a reminder for Creek Place asks nothing '
        'and goes on, and the write lands', (tester) async {
      final r = await Ranch.make();
      final properties = _HeldBoundary(r.map.db, clock: r.map.app.clock);
      await _openHeld(tester, r, properties);
      final before = (await r.map.app.properties.getById(r.home.id))!.boundary;
      await r.start(tester, Tool.boundary);
      properties.gate = Completer<void>();
      await tester.tap(_editBarButton(DrawingTexts.save));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      tapReminder(r, '/home?propertyId=${r.creek.id}');
      await tester.pumpAndSettle();
      expect(toolDiscardDialog, findsNothing);
      expect(await r.current(), r.creek.id);
      properties.gate!.complete();
      properties.gate = null;
      await tester.pumpAndSettle();
      final after = (await r.map.app.properties.getById(r.home.id))!.boundary;
      expect(after, isNot(before));
      expect(after, contains('-97.97'));
    });

    testWidgets('QA S05-20 AC5 (round 9): a boundary drawn and saved, whose '
        'write runs, holds nothing: a reminder for Creek Place asks nothing '
        'and goes on, and the boundary is stored on Home Ranch', (
      tester,
    ) async {
      final map = FeatureTestApp();
      final home = await map.property('Home Ranch');
      final creek = await map.app.addProperty('Creek Place');
      final properties = _HeldBoundary(map.db, clock: map.app.clock);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...map.app.overrides,
            ...mapOverrides(
              tiles: map.tiles,
              surface: map.surface,
              location: map.location,
            ),
            propertyRepositoryProvider.overrideWithValue(properties),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openMapTab(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(AddSheetTexts.boundary));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.boundary));
      await tester.pumpAndSettle();
      for (final point in rectangle.parts.first.outer.take(4)) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('drawing-bar')),
          matching: find.text('Finish'),
        ),
      );
      await tester.pumpAndSettle();
      final save = find.descendant(
        of: find.byType(BoundaryFinishSheet),
        matching: find.text('Save'),
      );
      expect(save, findsOneWidget);
      // With the question still possible: a reminder now would ask.
      expect(toolGuardsOf(tester).asksFor(creek.id), isTrue);
      properties.gate = Completer<void>();
      await tester.tap(save);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(toolGuardsOf(tester).asksFor(creek.id), isFalse);

      map.app.notifications.tap(
        notificationPayload(
          route: '/home?propertyId=${creek.id}',
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expect(toolDiscardDialog, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      properties.gate!.complete();
      properties.gate = null;
      await tester.pumpAndSettle();
      expect((await map.app.properties.getById(home.id))!.boundary, isNotNull);
      expect((await map.app.properties.getById(creek.id))!.boundary, isNull);
    });

    // D05-6, fixed on 2026-12-06 in S05-10's batch: QA's "(as built,
    // D05-6)" test, which pinned the drag lost, is deleted (T3); this one
    // pins the fix.
    testWidgets('S05-20 AC4 (D05-6): "Move Feeder 4 here?" open when a '
        'reminder for Home Ranch itself is tapped: nothing is asked and Home '
        'shows; back on the Map tab "Move" is there as left, the point where '
        'it was dragged, still unsaved', (tester) async {
      final r = await Ranch.make();
      final before = await r.stored();
      await r.open(tester);
      await r.start(tester, Tool.move);
      r.map.surface.endMarkerDrag(r.feeder);
      await tester.pumpAndSettle();
      expect(find.text(moveFeatureTitle('Feeder 4')), findsOneWidget);

      tapReminder(r, '/home?propertyId=${r.home.id}');
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      await openMapTab(tester);
      r.expectKept(Tool.move);
      expect(toolGuardsOf(tester).asksFor(r.creek.id), isTrue);
      expect(await r.stored(), before);
      // Let go again: the box asks (today's "Move": Feeder 4 was added
      // today), and its answer writes.
      r.map.surface.endMarkerDrag(r.feeder);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Move'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        (await r.map.row(r.feeder)).geometry,
        toGeoJson(PointGeometry(movedTo)),
      );
    });

    testWidgets('S05-20 AC4 (D05-6): "Cancel", Back and a tap outside "Move '
        'Feeder 4 here?" still put the point back and keep moving', (
      tester,
    ) async {
      final r = await Ranch.make();
      final before = await r.stored();
      await r.open(tester);
      await r.start(tester, Tool.move);
      for (final close in ['Cancel', 'back', 'outside']) {
        r.map.surface.dragMarker(r.feeder, movedTo);
        await tester.pump();
        r.map.surface.endMarkerDrag(r.feeder);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget, reason: close);
        switch (close) {
          case 'Cancel':
            await tester.tap(
              find.descendant(
                of: find.byType(AlertDialog),
                matching: find.text('Cancel'),
              ),
            );
          case 'back':
            await tester.binding.handlePopRoute();
          default:
            await tester.tapAt(const Offset(5, 5));
        }
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing, reason: close);
        expect(toolBar(Tool.move), findsOneWidget, reason: close);
        expect(
          r.map.surface.scene.points
              .singleWhere((p) => p.featureId == r.feeder)
              .point,
          isNot(movedTo),
          reason: close,
        );
        expect(toolGuardsOf(tester).asksFor(r.creek.id), isFalse);
      }
      expect(await r.stored(), before);
    });

    testWidgets('QA S05-20 AC1, AC8 (round 9): a 100-character property name '
        'on a 360 x 640 dp phone at 2.0x text: the question scrolls, nothing '
        'overflows, and "Keep editing" is reached and keeps the drawing', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 1920);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final name = 'Long Name Ranch ${'x' * 84}';
      expect(name.length, 100);
      final map = FeatureTestApp();
      final home = await map.property(name);
      await map.app.properties.setBoundary(home.id, rectangle);
      await map.app.addProperty('Creek Place');
      await map.pump(tester);
      await openMapTab(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      expect(toolBar(Tool.drawing), findsOneWidget);
      map.surface.tap(gp(30.002, -97.998));
      await tester.pumpAndSettle();

      await chooseOnHome(tester, 'Creek Place');
      expect(tester.takeException(), isNull);
      expect(toolDiscardTitled(ToolDiscardTexts.drawing(name)), findsOneWidget);
      final keep = find.descendant(
        of: toolDiscardDialog,
        matching: find.widgetWithText(TextButton, DiscardTexts.keepEditing),
      );
      await tester.ensureVisible(keep);
      await tester.pumpAndSettle();
      expect(tester.getSize(keep).height, greaterThanOrEqualTo(48));
      await tester.tap(keep);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        await map.app.settings.getValue(SettingKeys.lastPropertyId),
        home.id,
      );
      await openMapTab(tester);
      expect(map.surface.scene.sketch!.points, hasLength(1));
    });
  });

  // S05-27 AC3 and AC4 (2026-12-07; QA observation 47, the second triage's
  // decision 9, D43, D44): a Map link opened while a tool runs asks S05-20's
  // question first, also when it keeps the view shown, since its sheet
  // opens only once the tool has ended.
  group('S05-27 AC3: a link that keeps the view, while a tool runs', () {
    /// Feeder 4's place on Home Ranch, from the beginning.
    final feeder4 = gp(30.005, -97.995);

    /// A Map link to Feeder 4: with no date, or on Jun 1, 2026, a day
    /// today's map has it at the same place (S05-12 AC2's case (a)).
    String link(Ranch r, {bool dated = false}) => AppRoutes.mapFeature(
      r.home.id,
      r.feeder,
      on: dated ? DateTime.utc(2026, 6, 1) : null,
    );

    /// The open sheet's name line.
    final feeder4Sheet = inFeatureSheet(
      find.byKey(const ValueKey('feature-sheet-name')),
    );

    // Replaces QA's "QA S05-20 (round 9, as built, observation 47)" test
    // (T3), with the same arrangement: it pinned the drawing going on, the
    // camera moving and no sheet, with nothing asked.
    testWidgets('S05-27 AC3: a link to Feeder 4 with no date, opened from '
        'another tab during a drawing with a point, asks S05-20\'s question '
        'first: "Keep editing" drops the link (the camera stays, no sheet, '
        'the drawing goes on, nothing written); "Discard" ends the drawing, '
        'writing nothing, then the camera moves to the feeder and its sheet '
        'opens', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      final before = await r.stored();
      final moves = [...r.map.surface.camera!.moves];
      await openTab(tester, 'Entries');
      await goTo(tester, link(r));
      expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);
      expect(r.map.surface.camera!.moves, moves, reason: 'asked first');
      await answerToolQuestion(tester, discard: false);
      expect(locationOf(tester), startsWith(AppRoutes.map));
      r.expectKept(Tool.drawing);
      expect(featureSheet, findsNothing);
      expect(r.map.surface.camera!.moves, moves);
      expect(await r.stored(), before);

      await openTab(tester, 'Entries');
      await goTo(tester, link(r));
      await answerToolQuestion(tester, discard: true);
      expectNoTool();
      expect(r.map.surface.camera!.moves.last, CenterOn(feeder4, pointZoom));
      expect(featureSheet, findsOneWidget);
      expect(tester.widget<Text>(feeder4Sheet).data, 'Feeder 4');
      expect(await r.stored(), before);
    });

    for (final tool in Tool.values) {
      testWidgets('S05-27 AC3: ${tool.name} with unsaved work: a link with a '
          'date the view shown has Feeder 4 at (case (a)) asks with the '
          'tool\'s title before the camera moves; "Keep editing" drops it; '
          '"Discard" ends the tool, writing nothing, and the sheet opens', (
        tester,
      ) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, tool);
        final before = await r.stored();
        final moves = [...r.map.surface.camera!.moves];

        await goTo(tester, link(r, dated: true));
        expect(toolDiscardTitled(titleFor(tool)), findsOneWidget);
        expect(r.map.surface.camera!.moves, moves, reason: 'asked first');
        await answerToolQuestion(tester, discard: false);
        r.expectKept(tool);
        expect(featureSheet, findsNothing);
        expect(r.map.surface.camera!.moves, moves);
        expect(await r.stored(), before);

        await goTo(tester, link(r, dated: true));
        expect(toolDiscardTitled(titleFor(tool)), findsOneWidget);
        await answerToolQuestion(tester, discard: true);
        expectNoTool();
        expect(r.map.surface.camera!.moves.last, CenterOn(feeder4, pointZoom));
        expect(tester.widget<Text>(feeder4Sheet).data, 'Feeder 4');
        expect(find.byKey(const ValueKey('map-visit-card')), findsNothing);
        expect(await r.stored(), before);
      });
    }

    for (final tool in Tool.values) {
      testWidgets('S05-27 AC3: ${tool.name} with nothing unsaved ends with no '
          'question, and a link with no date opens the sheet', (tester) async {
        final r = await Ranch.make();
        await r.open(tester);
        await r.start(tester, tool, unsaved: false);
        final before = await r.stored();

        await goTo(tester, link(r));
        expect(find.byType(AlertDialog), findsNothing);
        expectNoTool();
        expect(r.map.surface.camera!.moves.last, CenterOn(feeder4, pointZoom));
        expect(tester.widget<Text>(feeder4Sheet).data, 'Feeder 4');
        expect(await r.stored(), before);
      });
    }

    testWidgets('S05-27 AC3: the crosshair ends with no question, and a link '
        'with a date (case (a)) opens the sheet', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.pointAtCenter));
      await tester.pumpAndSettle();
      final crosshair = find.byKey(const ValueKey('map-crosshair'));
      expect(crosshair, findsOneWidget);

      await goTo(tester, link(r, dated: true));
      expect(find.byType(AlertDialog), findsNothing);
      expect(crosshair, findsNothing);
      expect(tester.widget<Text>(feeder4Sheet).data, 'Feeder 4');
    });
  });

  group("S05-27 AC4: the link's token, taken before the question", () {
    String link(Ranch r) => AppRoutes.mapFeature(r.home.id, r.feeder);

    testWidgets('S05-27 AC4 (D44): another property made current while the '
        'question shows: "Discard" opens nothing', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      final before = await r.stored();
      await goTo(tester, link(r));
      expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);

      // Not through D25's selector, which would share this question: as a
      // later selector or a sync would set it.
      await r.map.app.settings.setValue(SettingKeys.lastPropertyId, r.creek.id);
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      final moves = [...r.map.surface.camera!.moves];
      await answerToolQuestion(tester, discard: true);
      expect(tester.takeException(), isNull);
      expect(featureSheet, findsNothing);
      expect(r.map.surface.camera!.moves, moves);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await r.stored(), before);
    });

    testWidgets('S05-27 AC4 (D44): the view changed while the question '
        'shows (2023 saved in "Filters" elsewhere): "Discard" opens nothing', (
      tester,
    ) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      final before = await r.stored();
      await goTo(tester, link(r));
      expect(toolDiscardTitled(titleFor(Tool.drawing)), findsOneWidget);

      // Feeder 4 is on the 2023 map too, so only the token stops the link.
      await MapFilterStore(r.map.app.settings)
          .save(r.home.id, MapFilter(year: 2023, onlyWithWork: false));
      await tester.pumpAndSettle();
      expect(yearCard, findsOneWidget);
      final moves = [...r.map.surface.camera!.moves];
      await answerToolQuestion(tester, discard: true);
      expect(tester.takeException(), isNull);
      expect(featureSheet, findsNothing);
      expect(r.map.surface.camera!.moves, moves);
      expect(yearCard, findsOneWidget);
      expect(await r.stored(), before);
    });
  });

  // QA Sprint 5 round 14 (2026-12-07): S05-27 with a link that opens a
  // visit (case (c), no date), and with a link that opens nothing.
  group('QA S05-27 (round 14)', () {
    final visitCard = find.byKey(const ValueKey('map-visit-card'));

    testWidgets('QA S05-27 AC1, AC3 (round 14): during a drawing with a '
        'point on Hilltop Ranch, a link with no date to Feeder 2 (taken '
        'down, so case (c)) asks once: "Keep editing" keeps the drawing and '
        'today\'s map; "Discard" ends it and opens the visit to Feb 29, 2024 '
        'with Feeder 2\'s sheet, with no second question', (tester) async {
      final ranch = await YearRanch.make();
      await ranch.open(tester);
      await tester.tap(find.text(addLabel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AddSheetTexts.line));
      await tester.pumpAndSettle();
      ranch.map.surface.tap(gp(30.75, -98.66));
      await tester.pumpAndSettle();
      final moves = [...ranch.map.surface.camera!.moves];
      final link = AppRoutes.mapFeature(ranch.property.id, ranch.f2);

      await goTo(tester, link);
      expect(
        toolDiscardTitled('Discard your drawing on Hilltop Ranch?'),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: false);
      expect(find.byKey(const ValueKey('drawing-bar')), findsOneWidget);
      expect(ranch.map.surface.scene.sketch!.points, hasLength(1));
      expect(visitCard, findsNothing);
      expect(featureSheet, findsNothing);
      expect(ranch.map.surface.camera!.moves, moves);

      await goTo(tester, link);
      await answerToolQuestion(tester, discard: true);
      expect(find.byType(AlertDialog), findsNothing, reason: 'asked once');
      expect(find.byKey(const ValueKey('drawing-bar')), findsNothing);
      expect(
        find.descendant(
          of: visitCard,
          matching: find.text('Showing the map on Feb 29, 2024'),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: featureSheet,
                matching: find.byKey(const ValueKey('feature-sheet-name')),
              ),
            )
            .data,
        'Feeder 2',
      );
      expect(
        ranch.map.surface.camera!.moves.last,
        CenterOn(ranch.pointOf(ranch.f2)!, pointZoom),
      );
    });

    testWidgets('QA S05-27 AC1, AC3 (round 14): a link to a deleted feature '
        'during a drawing with a point opens nothing and asks nothing: the '
        'drawing goes on', (tester) async {
      final r = await Ranch.make();
      await r.open(tester);
      await r.start(tester, Tool.drawing);
      await r.map.features.softDelete(r.feeder);
      await tester.pumpAndSettle();
      final moves = [...r.map.surface.camera!.moves];
      await goTo(tester, AppRoutes.mapFeature(r.home.id, r.feeder));
      expect(find.byType(AlertDialog), findsNothing);
      expect(featureSheet, findsNothing);
      r.expectKept(Tool.drawing);
      expect(r.map.surface.camera!.moves, moves);
      expect(tester.takeException(), isNull);
    });
  });
}
