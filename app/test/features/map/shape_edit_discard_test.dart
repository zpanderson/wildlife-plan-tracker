// S04-33 AC1, AC3 and AC4 on the Map tab, with the fake surface: the full
// shape check when a drag ends, "Discard changes to this shape?" on Cancel
// and Back, and a tapped reminder's Home route asking first (D31, S04-19
// AC5). Since S05-20 (D43, 2026-12-06) the edit is one of the map's tools,
// asked with S05-20's question only when another property is about to
// become current, after the forms.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../core/app/notification_discard_test.dart' show homeOf, payloadFor;
import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import '../../support/test_app.dart' show appBarText;
import 'draw_shapes_round12a_qa_test.dart'
    show eastBulge, handleAt, notch, notched;
import 'draw_shapes_test.dart'
    show
        barButton,
        barText,
        editBar,
        enabled,
        mapWithProperty,
        rectangleTaps,
        sheetButton,
        tapBar;

const crossMessage = "The area's edges cross. Move a point so they don't.";

FormGuards guardsOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

/// The Map tab on "Rocking R" with a food plot ([rectangle]) in "Edit
/// shape", and "Creek Place" beside it.
Future<(FeatureTestApp, String, Property)> editingPlot(
  WidgetTester tester, {
  AreaGeometry? shape,
}) async {
  late String id;
  late Property creek;
  final map = await mapWithProperty(
    tester,
    seed: (map, property) async {
      id = (await map.add(property.id, 'Plot', shape ?? rectangle)).id;
      creek = await map.app.addProperty('Creek Place');
    },
  );
  await sheetButton(tester, map, id, 'Edit shape');
  expect(editBar, findsOneWidget);
  return (map, id, creek);
}

/// The handles' points, in order.
List<Object> handlesOf(FeatureTestApp map) => [
  for (final handle in map.surface.scene.handles) handle.point,
];

Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  group('S04-33 AC1: the full check when a drag ends', () {
    testWidgets('S04-33 AC1: a crossing made by one drag keeps its message '
        'and "Can\'t be measured" while, and after, another handle whose '
        'edges are clear moves; fixing it brings the acreage back', (
      tester,
    ) async {
      final (map, id, _) = await editingPlot(
        tester,
        shape: AreaGeometry.ring(notched),
      );
      final measured = barText(tester, 'drawing-measure');
      expect(measured, isNot("Can't be measured"));

      // The notch pulled down through the bottom edge, and let go.
      final notchAt = handleAt(map, notch);
      map.surface.dragVertex(id, notchAt, [gp(29.995, -97.995)]);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), crossMessage);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");

      // The east bulge, whose edges stay clear, while it moves...
      final eastAt = handleAt(map, eastBulge);
      map.surface.surface.onVertexDrag!(id, eastAt, gp(30.005, -97.9845));
      await tester.pump();
      expect(barText(tester, 'drawing-error'), crossMessage);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");
      // ...and once it is let go.
      map.surface.surface.onVertexDrag!(id, eastAt, gp(30.005, -97.984));
      map.surface.surface.onVertexDragEnd!(id, eastAt);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), crossMessage);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");

      // The notch put back: the message goes when it is let go.
      map.surface.surface.onVertexDrag!(id, notchAt, notch);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), crossMessage);
      map.surface.surface.onVertexDragEnd!(id, notchAt);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), isNull);
      expect(barText(tester, 'drawing-measure'), isNot("Can't be measured"));
    });

    testWidgets('S04-33 AC1: a drag end with no drag before it (another '
        'handle\'s, or a second report) changes nothing', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      map.surface.surface.onVertexDragEnd!(id, 0);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), isNull);
      expect(barText(tester, 'drawing-measure'), '264.3 acres');
      expect(enabled(tester, barButton('Undo')), isFalse);
    });
  });

  group('S04-33 AC3: Cancel and Back', () {
    for (final (how, leave) in [
      ('Cancel', (WidgetTester tester) => tapBar(tester, 'Cancel')),
      ('Back', pressBack),
    ]) {
      testWidgets('S04-33 AC3: $how with no move ends the edit without '
          'asking', (tester) async {
        final (map, id, _) = await editingPlot(tester);
        final before = await map.row(id);
        await leave(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editBar, findsNothing);
        expect(find.byType(MapScreen), findsOneWidget);
        expect((await map.row(id)).updatedAt, before.updatedAt);
      });

      testWidgets('S04-33 AC3: $how after moves that put every point back '
          'ends the edit without asking', (tester) async {
        final (map, id, _) = await editingPlot(tester);
        map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
        map.surface.dragVertex(id, 0, [rectangleTaps[0]]);
        await tester.pump();
        expect(enabled(tester, barButton('Undo')), isTrue);
        expect(guardsOf(tester).hasChanges, isFalse);
        await leave(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editBar, findsNothing);
      });

      testWidgets('S04-33 AC3: $how with the shape changed asks "Discard '
          'changes to this shape?" with "Keep editing" and "Discard"; "Keep '
          'editing" stays in the edit with the moves', (tester) async {
        final (map, id, _) = await editingPlot(tester);
        map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
        map.surface.dragVertex(id, 2, [gp(30.02, -97.99)]);
        await tester.pump();
        final moved = handlesOf(map);
        await leave(tester);
        expect(discardShapeDialog, findsOneWidget);
        expect(find.text('Discard changes to this shape?'), findsOneWidget);
        expect(dialogButton('Keep editing'), findsOneWidget);
        expect(dialogButton('Discard'), findsOneWidget);
        expect(editBar, findsOneWidget, reason: 'nothing moves under it');

        await tester.tap(dialogButton(DiscardTexts.keepEditing));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(editBar, findsOneWidget);
        expect(handlesOf(map), moved);
        // Both moves are still there to undo.
        await tapBar(tester, 'Undo');
        await tapBar(tester, 'Undo');
        expect(handlesOf(map), rectangleTaps);
      });

      testWidgets('S04-33 AC3: $how with the shape changed, then "Discard", '
          'puts the shape back and writes nothing', (tester) async {
        final (map, id, _) = await editingPlot(tester);
        final before = await map.row(id);
        map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
        await tester.pump();
        await leave(tester);
        await tester.tap(dialogButton(DiscardTexts.discard));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(editBar, findsNothing);
        expect(map.surface.scene.handles, isEmpty);
        expect(
          map.surface.scene.areas
              .singleWhere((a) => a.featureId == id)
              .parts
              .single
              .outer,
          rectangleTaps,
        );
        final after = await map.row(id);
        expect(after.geometry, before.geometry);
        expect(after.updatedAt, before.updatedAt);
        expect(find.byType(MapScreen), findsOneWidget);
      });
    }

    testWidgets('S04-33 AC3: system back on the dialog, or a tap outside it, '
        'keeps editing with the moves', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);
      await tapBar(tester, 'Cancel');
      await pressBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);

      await pressBack(tester);
      expect(discardShapeDialog, findsOneWidget);
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);
    });

    testWidgets('S04-33 AC3: Save never asks', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      map.surface.dragVertex(id, 2, [gp(30.01, -97.98)]);
      await tester.pump();
      await tapBar(tester, 'Save');
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsNothing);
      expect(
        (await map.row(id)).geometry,
        toGeoJson(
          AreaGeometry.ring([...rectangleTaps]..[2] = gp(30.01, -97.98)),
        ),
      );
      expect(guardsOf(tester).hasChanges, isFalse);
    });

    testWidgets('S04-33 AC3: a line edit asks too', (tester) async {
      late String id;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          id = (await map.add(property.id, 'Route', route)).id;
        },
      );
      await sheetButton(tester, map, id, 'Edit shape');
      map.surface.dragVertex(id, 1, [gp(30.03, -98.0)]);
      await tester.pump();
      await tapBar(tester, 'Cancel');
      await discardShapeChanges(tester);
      expect(editBar, findsNothing);
      expect((await map.row(id)).geometry, toGeoJson(route));
    });
  });

  // Changed on 2026-12-06 by S05-20 (D43; S05-20 AC4 says S04-33 AC4's
  // tests change). The edit left the forms' registry: it is one of the
  // map's tools, asked when another property is about to become current,
  // with S05-20's question ("Discard changes to the shape of Plot on
  // Rocking R?"), after the forms (D31's stack order, S05-20 AC7). A
  // reminder for the same property asks nothing about it. Each test below
  // says what it was.
  group('S04-33 AC4: the edit in the registry, and a tapped reminder', () {
    // Was "the edit is registered only while …", read from the forms'
    // registry (`guardsOf(tester)`).
    testWidgets('S04-33 AC4, S05-20 AC5: the edit counts for the tools\' '
        'registry only while its points differ from those when it began, '
        'and never in the forms\' registry', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final tools = toolGuardsOf(tester);
      expect(tools.asksFor(creek.id), isFalse, reason: 'just begun');
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      expect(tools.asksFor(creek.id), isTrue);
      expect(guardsOf(tester).hasChanges, isFalse, reason: 'not a form');
      await tapBar(tester, 'Undo');
      expect(tools.asksFor(creek.id), isFalse, reason: 'put back');
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      expect(tools.asksFor(creek.id), isTrue);
      await tapBar(tester, 'Cancel');
      await discardShapeChanges(tester);
      expect(tools.asksFor(creek.id), isFalse, reason: 'ended');
    });

    // Was the same with "Discard changes to this shape?" as the question,
    // and the edit counted in the forms' registry at the end.
    testWidgets('S04-33 AC4, S05-20 AC2: with a change, a reminder\'s Home '
        'route for another property asks S05-20\'s question first; "Keep '
        'editing" stays in the edit with the moves, on the Map tab, with the '
        'same property, and nothing is saved', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final before = await map.row(id);
      final current = await map.app.settings.getValue(
        SettingKeys.lastPropertyId,
      );
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);

      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(
        toolDiscardTitled('Discard changes to the shape of Plot on Rocking R?'),
        findsOneWidget,
      );
      expect(discardShapeDialog, findsNothing);
      expect(editBar, findsOneWidget, reason: 'nothing moves under it');
      expect(locationOf(tester), contains('/map'));

      await answerToolQuestion(tester, discard: false);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);
      expect(locationOf(tester), contains('/map'));
      expect(appBarText('Rocking R'), findsOneWidget);
      expect(
        await map.app.settings.getValue(SettingKeys.lastPropertyId),
        current,
      );
      expect((await map.row(id)).updatedAt, before.updatedAt);
      expect(toolGuardsOf(tester).asksFor(creek.id), isTrue);
    });

    // Was the same with "Discard changes to this shape?" as the question.
    testWidgets('S04-33 AC4, S05-20 AC3: "Discard" goes on to Home with B '
        'current, and the shape is put back, unsaved', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final before = await map.row(id);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();

      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      await answerToolQuestion(tester, discard: true);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(
        await map.app.settings.getValue(SettingKeys.lastPropertyId),
        creek.id,
      );
      final after = await map.row(id);
      expect(after.geometry, before.geometry);
      expect(after.updatedAt, before.updatedAt);
      expect(toolGuardsOf(tester).asksFor(creek.id), isFalse);
      await openMapTab(tester);
      expect(editBar, findsNothing);
    });

    // Added on 2026-12-06 by S05-20 (AC4).
    testWidgets('S04-33 AC4, S05-20 AC4: with a change, a reminder\'s Home '
        'route for the same property asks nothing: Home shows, and on return '
        'the edit is there with its moves, unsaved', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      final before = await map.row(id);
      final home = await map.app.settings.getValue(SettingKeys.lastPropertyId);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);

      map.app.notifications.tap(payloadFor('/home?propertyId=$home'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Rocking R'), findsOneWidget);
      await openMapTab(tester);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);
      expect((await map.row(id)).updatedAt, before.updatedAt);
    });

    testWidgets('S04-33 AC4: with no change, the reminder goes on at once', (
      tester,
    ) async {
      final (map, _, creek) = await editingPlot(tester);
      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
    });

    // Was the same, the registry read being the forms'.
    testWidgets('S04-33 AC4, S05-20: a reminder for another property that '
        'comes while Cancel\'s question shows shares it: one dialog, and '
        '"Discard" goes on to Home with B current', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final before = await map.row(id);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      await tapBar(tester, 'Cancel');
      expect(discardShapeDialog, findsOneWidget);

      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(locationOf(tester), AppRoutes.home);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect((await map.row(id)).updatedAt, before.updatedAt);
      expect(toolGuardsOf(tester).asksFor(creek.id), isFalse);
      expect(toolDiscardDialog, findsNothing);
    });

    testWidgets('S04-33 AC4, S05-20: "Keep editing" on a shared question '
        'keeps the edit and drops the reminder', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);
      await pressBack(tester);
      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);
      expect(appBarText('Rocking R'), findsOneWidget);
      expect(locationOf(tester), contains('/map'));
    });

    // Was "S04-33 AC4 (observation 70): when a form asked after the edit
    // throws, the edit is kept with its moves and stays registered, and the
    // navigation is dropped", with the edit asked first (its "Discard"
    // tapped) as the form registered last. The forms are asked first now
    // (S05-20 AC7), so the tool isn't asked at all.
    testWidgets('S04-33 AC4 (observation 70), S05-20 AC7: when a form\'s '
        'question throws, the edit isn\'t asked, is kept with its moves, and '
        'the navigation is dropped', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final guards = guardsOf(tester);
      final tools = toolGuardsOf(tester);
      final form = Object();
      var formKept = 0;
      guards.register(
        form,
        FormGuard(
          ask: () async => throw StateError('a question that throws'),
          kept: () => formKept++,
        ),
      );
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);

      // Expected at once, so the error is never left unhandled.
      final asking = expectLater(
        guards.mayReplaceStack(then: () => tools.askBefore(creek.id)),
        throwsStateError,
      );
      await tester.pumpAndSettle();
      await asking;
      expect(toolDiscardDialog, findsNothing);
      expect(formKept, 1);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);
      expect(tools.asksFor(creek.id), isTrue);
      guards.unregister(form);
    });

    // Was "S04-33 AC4: the edit asked first by the registry, then "Keep
    // editing" from a form under it: nothing is dropped, and the edit
    // stays". The form is asked first now (S05-20 AC7).
    testWidgets('S04-33 AC4, S05-20 AC7: "Keep editing" from a form: the '
        'edit isn\'t asked, nothing is dropped, and the edit stays', (
      tester,
    ) async {
      final (map, id, creek) = await editingPlot(tester);
      final guards = guardsOf(tester);
      final tools = toolGuardsOf(tester);
      final form = Object();
      var formDiscarded = false;
      guards.register(
        form,
        FormGuard(
          ask: () async => false,
          discard: () async => formDiscarded = true,
        ),
      );
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final asking = guards.mayReplaceStack(
        then: () => tools.askBefore(creek.id),
      );
      await tester.pumpAndSettle();
      expect(toolDiscardDialog, findsNothing);
      expect(await asking, isFalse);
      expect(formDiscarded, isFalse);
      expect(editBar, findsOneWidget);
      expect(guards.isRegistered(form), isTrue);
      guards.unregister(form);
    });

    // Added on 2026-12-05 by S05-19 AC3 (D42, which reverses S04-35 AC13).
    // It replaces `shape_edit_discard_throws_test.dart`'s "S04-35 AC13: the
    // shape edit discarded before a form whose discard throws stays ended,
    // its shape back and nothing written, and is neither asked nor
    // registered again", which expected the error to reach the caller and
    // the form under the edit to be told it was kept.
    //
    // Changed on 2026-12-06 by S05-20 (AC7): the form is asked first, then
    // the edit with S05-20's question, and then the form's discard runs.
    // Was the edit asked first, by the forms' registry.
    testWidgets('S05-19 AC3, S05-20 AC7: the shape edit discarded after a '
        'form\'s "Discard" and before its discard throws stays ended, its '
        'shape back and nothing written; the navigation goes on, no form is '
        'told it was kept, and the error is reported once', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final before = await map.row(id);
      final guards = guardsOf(tester);
      final tools = toolGuardsOf(tester);
      final lower = Object();
      final log = <String>[];
      guards.register(
        lower,
        FormGuard(
          ask: () async {
            log.add('ask form');
            return true;
          },
          discard: () async {
            log.add('discard form');
            throw StateError('a discard that throws');
          },
          kept: () => log.add('kept form'),
        ),
      );
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      expect(guards.count, 1);

      final answer = guards.mayReplaceStack(
        then: () {
          log.add('ask tool');
          return tools.askBefore(creek.id);
        },
      );
      await tester.pumpAndSettle();
      await answerToolQuestion(tester, discard: true);
      expect(await answer, isTrue);
      expect(log, ['ask form', 'ask tool', 'discard form']);
      expect(tester.takeException(), isA<StateError>());
      expect(tester.takeException(), isNull, reason: 'reported once');

      // Ended, with its shape back and nothing written; nothing to ask.
      expect(editBar, findsNothing);
      expect(map.surface.scene.handles, isEmpty);
      final after = await map.row(id);
      expect(after.geometry, before.geometry);
      expect(after.updatedAt, before.updatedAt);
      expect(tools.asksFor(creek.id), isFalse);
      guards.unregister(lower);
    });
  });

  test('S04-33 AC3: the dialog\'s title', () {
    expect(DrawingTexts.discardShapeTitle, 'Discard changes to this shape?');
    expect(DiscardTexts.keepEditing, 'Keep editing');
    expect(DiscardTexts.discard, 'Discard');
  });
}
