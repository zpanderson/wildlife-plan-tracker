// S05-20 (D43): what ends a map tool's unsaved work asks first, at the
// place that ends it. Another property about to become current, by any
// caller, asks "Discard your drawing on Home Ranch?" (or the tool's own
// title) inside D25's one function (AC1 to AC3); the property the tools run
// on, or another tab, asks nothing (AC4); a tool with nothing unsaved asks
// nothing (AC5); the title stays off (AC6); a changed form is asked before
// the tool (AC7); the dialog is on S04-43's list (AC8); a change of the
// view shown asks too (AC9), a filter that keeps it doesn't (AC10). With
// the fake surface; today is Nov 28, 2026.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/feature_details.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart' show boundaryId;
import 'package:wildlife_plan_tracker/core/widgets/property_title.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_data.dart'
    show showHiddenFeature;
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/place_write_fakes.dart';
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
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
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
        await tester.tap(find.widgetWithText(TextButton, 'Save'));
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

    testWidgets('S05-20 AC9 (S05-3, S05-12 as built): a tool with nothing '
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
}
