// QA round 24 (S04-33): "Edit shape" on the Map tab, with the fake surface.
// The bar while a handle is held and once let go (a squeezed shape, the
// point limit); the dialog's sentence; the edit and a form whose
// `discard` throws (observation 77); Save's write in flight (Cancel and a
// tapped reminder don't ask); and D04-13, the boundary's acreage offered
// to a property that became current while the boundary's write was in
// flight.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_scene.dart' show boundaryId;

import '../../core/app/notification_discard_test.dart' show homeOf, payloadFor;
import '../../support/boundary_box_helpers.dart' show GatedBoundaryPlaces;
import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/place_write_fakes.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import '../../support/test_app.dart' show appBarText;
import 'boundary_test.dart'
    show boundaryArea, openBoundary, setStoredBoundary, stored, tapSheet;
import 'draw_shapes_test.dart'
    show barButton, barText, editBar, rectangleTaps, sheetButton, tapBar;
import 'shape_edit_discard_test.dart' show editingPlot, guardsOf, handlesOf;

/// A property repository whose boundary writes wait for [gate].
class GatedProperties extends PropertyRepository {
  GatedProperties(super.db, {required super.clock})
    : super(currentUserId: () async => 'local:test-user');

  /// Changed on 2026-12-06 by S05-8: the boundary's "Edit shape" saves
  /// through its place writes (`boundaryPlaces.fix`, `boundaryPlaces
  /// .moved`), not `setBoundary`, so those wait too, for the same gate.
  late final _places = GatedBoundaryPlaces(this);

  @override
  GatedBoundaryPlaces get boundaryPlaces => _places;

  Completer<void>? get gate => _places.gate;
  set gate(Completer<void>? value) => _places.gate = value;

  @override
  Future<Property> setBoundary(String propertyId, AreaGeometry area) async {
    final wait = gate;
    if (wait != null) await wait.future;
    return super.setBoundary(propertyId, area);
  }
}

/// A feature repository whose shape writes wait for [gate].
///
/// Changed on 2026-12-06 by S05-4: "Edit shape" saves through the place
/// writes (`places.fix`, `places.moved`), not `setGeometry`, so those are
/// what wait.
class GatedFeatures extends GatedPlacesFeatures {
  GatedFeatures(super.db, {required super.clock});

  Completer<void>? get gate => places.gate;
  set gate(Completer<void>? value) => places.gate = value;
}

/// "Hilltop Ranch" (264.3 total acres, S03-6 AC5's rectangle as its
/// boundary) current on the Map tab, with "Creek Place" (100 total acres)
/// beside it, and gated property and feature writes.
Future<(FeatureTestApp, Property, Property, GatedProperties, GatedFeatures)>
gatedHilltop(WidgetTester tester) async {
  final map = FeatureTestApp();
  final hilltop = await map.app.addProperty('Hilltop Ranch', totalAcres: 264.3);
  final creek = await map.app.addProperty('Creek Place', totalAcres: 100);
  await map.app.setLastProperty(hilltop.id);
  await map.feeder(hilltop.id, 'Feeder 1', at: gp(30.005, -97.995));
  await setStoredBoundary(map, hilltop.id, toGeoJson(boundaryArea));
  final properties = GatedProperties(map.db, clock: map.app.clock);
  final features = GatedFeatures(map.db, clock: map.app.clock);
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
        mapFeatureRepositoryProvider.overrideWithValue(features),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMapTab(tester);
  return (map, hilltop, creek, properties, features);
}

/// Lets a few frames pass without waiting for animations to end (the
/// Save button's progress indicator never does).
Future<void> frames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The boundary in "Edit shape", its third point moved (396.4 acres), and
/// Save tapped with its write held.
Future<void> savingBoundary(
  WidgetTester tester,
  FeatureTestApp map,
  GatedProperties properties,
) async {
  await openBoundary(tester, map);
  await tapSheet(tester, 'Edit shape');
  map.surface.dragVertex(boundaryId, 2, [gp(30.01, -97.98)]);
  await tester.pump();
  properties.gate = Completer<void>();
  await tester.tap(barButton('Save'));
  await frames(tester);
}

const offerTitle = "Use the boundary's acreage?";

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

void main() {
  group('QA S04-33 AC1: the bar on the map', () {
    testWidgets('QA S04-33 AC1 (as built, observation 92): a small area '
        'squeezed under a square meter shows "<0.1 acres" while its handle '
        'is held; once let go, "in a line" and "Can\'t be measured"', (
      tester,
    ) async {
      final triangle = AreaGeometry.ring([
        gp(30.000000, -98.000000),
        gp(30.000000, -97.999850),
        gp(30.000100, -97.999925),
      ]);
      final (map, id, _) = await editingPlot(tester, shape: triangle);
      expect(barText(tester, 'drawing-error'), isNull);
      map.surface.surface.onVertexDrag!(id, 2, gp(30.000001, -97.999925));
      await tester.pump();
      expect(barText(tester, 'drawing-error'), isNull);
      expect(barText(tester, 'drawing-measure'), '<0.1 acres');
      map.surface.surface.onVertexDragEnd!(id, 2);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), areaInALineMessage);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");
    });

    testWidgets('QA S04-33 AC1: a stored boundary of 2,001 points keeps the '
        'point limit\'s message and "Can\'t be measured" while a handle '
        'moves and once it is let go; Save writes nothing', (tester) async {
      final map = FeatureTestApp();
      final property = await map.app.addProperty('Hilltop Ranch');
      await map.app.setLastProperty(property.id);
      final ring = [
        for (var i = 0; i < 2001; i++)
          gp(
            30.005 + 0.004 * math.sin(2 * math.pi * i / 2001),
            -97.995 + 0.004 * math.cos(2 * math.pi * i / 2001),
          ),
      ];
      final text = toGeoJson(AreaGeometry.ring(ring));
      await setStoredBoundary(map, property.id, text);
      await map.pump(tester);
      await openMapTab(tester);
      await openBoundary(tester, map);
      await tapSheet(tester, 'Edit shape');
      expect(editBar, findsOneWidget);
      final message = tooManyPointsMessage(2001);
      expect(barText(tester, 'drawing-error'), message);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");

      final moved = gp(ring[10].latitude + 0.00001, ring[10].longitude);
      map.surface.surface.onVertexDrag!(boundaryId, 10, moved);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), message);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");
      map.surface.surface.onVertexDragEnd!(boundaryId, 10);
      await tester.pump();
      expect(barText(tester, 'drawing-error'), message);
      expect(barText(tester, 'drawing-measure'), "Can't be measured");

      await tapBar(tester, 'Save');
      expect(editBar, findsOneWidget);
      expect((await stored(map, property.id)).boundary, text);
    });
  });

  group('QA S04-33 AC3: the dialog', () {
    testWidgets('QA S04-33 AC3 (as built, observation 94): "Discard changes '
        'to this shape?" also says "What you changed here won\'t be saved.", '
        'which the texts table doesn\'t list for it', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      await tapBar(tester, 'Cancel');
      expect(discardShapeDialog, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(DiscardTexts.text),
        ),
        findsOneWidget,
      );
      expect(DiscardTexts.text, "What you changed here won't be saved.");
    });

    testWidgets('QA S04-33 AC3: a drag that ends where it began is no change: '
        'Cancel ends the edit without asking', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      map.surface.dragVertex(id, 1, [gp(30.003, -97.993), rectangleTaps[1]]);
      await tester.pump();
      expect(guardsOf(tester).hasChanges, isFalse);
      await tapBar(tester, 'Cancel');
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsNothing);
    });

    testWidgets('QA S04-33 AC3: Cancel, then Back on the dialog, then Cancel '
        'again asks again with the moves kept; "Discard" then puts the '
        'shape back', (tester) async {
      final (map, id, _) = await editingPlot(tester);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);
      await tapBar(tester, 'Cancel');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(handlesOf(map), moved);
      await tapBar(tester, 'Cancel');
      await discardShapeChanges(tester);
      expect(editBar, findsNothing);
      expect(
        map.surface.scene.areas
            .singleWhere((a) => a.featureId == id)
            .parts
            .single
            .outer,
        rectangleTaps,
      );
    });
  });

  group('QA S04-33 AC4: the registry and a form whose discard throws '
      '(observation 77)', () {
    // Renamed on 2026-12-05 by S05-19 AC3 (D42; T3: observation 77 is
    // closed by it). Was "QA S04-33 AC4 (as built): … the error reaches the
    // caller".
    // Changed on 2026-12-06 by S05-20 (D43, AC7; S05-20 AC4 says S04-33
    // AC4's tests change): the edit isn't in the forms' registry any more.
    // The forms are asked first, then the edit with S05-20's question (the
    // navigation's `then`), then the forms' discards run. Was "QA S04-33
    // AC4, S05-19 AC3: the edit asked first, then a form under it whose
    // discard throws: …", the edit being asked first as the form
    // registered last.
    testWidgets('QA S04-33 AC4, S05-19 AC3, S05-20 AC7: a form whose discard '
        'throws, asked before the edit: the edit has ended on its '
        '"Discard", its shape put back and nothing written; the navigation '
        'goes on, the error is reported, and the form isn\'t told it was '
        'kept', (tester) async {
      final (map, id, creek) = await editingPlot(tester);
      final before = await map.row(id);
      final guards = guardsOf(tester);
      final tools = toolGuardsOf(tester);
      final form = Object();
      var formKept = 0;
      guards.register(
        form,
        FormGuard(
          ask: () async => true,
          discard: () async => throw StateError('a discard that throws'),
          kept: () => formKept++,
        ),
      );
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      expect(guards.count, 1, reason: 'the form only');

      final answer = guards.mayReplaceStack(
        then: () => tools.askBefore(creek.id),
      );
      await tester.pumpAndSettle();
      await answerToolQuestion(tester, discard: true);
      expect(await answer, isTrue);
      expect(tester.takeException(), isA<StateError>());
      await tester.pumpAndSettle();
      expect(editBar, findsNothing);
      expect(map.surface.scene.handles, isEmpty);
      expect(guards.isRegistered(form), isTrue);
      expect(tools.asksFor(creek.id), isFalse, reason: 'the edit ended');
      expect(formKept, 0);
      final after = await map.row(id);
      expect(after.geometry, before.geometry);
      expect(after.updatedAt, before.updatedAt);
      guards.unregister(form);
    });

    // Changed on 2026-12-05 by S05-19 AC3 (D42, which reverses S04-35
    // AC13): a discard that throws no longer stops the others, so the edit
    // is discarded too and ends, and the navigation goes on with the error
    // reported. Was "QA S04-33 AC4: a form registered after the edit (asked
    // and discarded first) whose discard throws: the edit is never
    // discarded and stays with its moves, registered" (and Cancel still
    // asked).
    //
    // Changed on 2026-12-06 by S05-20 (D43, AC7): which form registered
    // last no longer matters to the edit, which is asked after every form;
    // this one keeps its other half: "Keep editing" on the edit's question
    // after a form's "Discard" leaves the form as it was (told it was
    // kept, never discarded) and the edit with its moves. Was "QA S04-33
    // AC4, S05-19 AC3: a form registered after the edit (asked and
    // discarded first) whose discard throws: the edit is discarded all the
    // same and ends, its shape back".
    testWidgets('QA S04-33 AC4, S05-20 AC7: a form whose discard would '
        'throw answers "Discard", then "Keep editing" on the edit\'s '
        'question: the form is told it was kept and never discarded, the '
        'edit stays with its moves, and the navigation is dropped', (
      tester,
    ) async {
      final (map, id, creek) = await editingPlot(tester);
      map.surface.dragVertex(id, 0, [gp(29.99, -98.0)]);
      await tester.pump();
      final moved = handlesOf(map);
      final guards = guardsOf(tester);
      final tools = toolGuardsOf(tester);
      final upper = Object();
      var upperKept = 0;
      guards.register(
        upper,
        FormGuard(
          ask: () async => true,
          discard: () async => throw StateError('a discard that throws'),
          kept: () => upperKept++,
        ),
      );
      final answer = guards.mayReplaceStack(
        then: () => tools.askBefore(creek.id),
      );
      await tester.pumpAndSettle();
      expect(discardShapeDialog, findsNothing);
      await answerToolQuestion(tester, discard: false);
      expect(await answer, isFalse);
      expect(tester.takeException(), isNull);
      expect(upperKept, 1);
      expect(editBar, findsOneWidget);
      expect(handlesOf(map), moved);
      expect(tools.asksFor(creek.id), isTrue);
      guards.unregister(upper);
      await tester.pump();
      expect(guards.count, 0);
    });
  });

  group('QA S04-33: while Save writes', () {
    testWidgets('QA S04-33 AC3 (as built): Cancel while the shape\'s write is '
        'in flight doesn\'t ask and ends the edit; the write lands', (
      tester,
    ) async {
      final (map, hilltop, _, properties, features) = await gatedHilltop(
        tester,
      );
      final id = (await map.add(hilltop.id, 'Plot', rectangle)).id;
      await tester.pumpAndSettle();
      await sheetButton(tester, map, id, 'Edit shape');
      map.surface.dragVertex(id, 2, [gp(30.01, -97.98)]);
      await tester.pump();
      features.gate = Completer<void>();
      await tester.tap(barButton('Save'));
      await frames(tester);
      expect(guardsOf(tester).hasChanges, isFalse, reason: 'not registered');

      await tester.tap(barButton('Cancel'));
      await frames(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(editBar, findsNothing);

      features.gate!.complete();
      await tester.pumpAndSettle();
      expect(
        (await map.row(id)).geometry,
        toGeoJson(
          AreaGeometry.ring([...rectangleTaps]..[2] = gp(30.01, -97.98)),
        ),
      );
      expect(properties.gate, isNull);
    });

    // Renamed on 2026-12-06 by QA round 9 (T3): S05-20 AC5 asks for this
    // (a shape edit whose write runs holds nothing unsaved), so it is no
    // longer "as built". Was "QA S04-33 AC4 (as built, S04-47's note): …".
    testWidgets('QA S04-33 AC4, S05-20 AC5: a Home reminder for another '
        'property while a feature\'s write is in flight goes on at once with '
        'no question, and the write lands', (tester) async {
      final (map, hilltop, creek, _, features) = await gatedHilltop(tester);
      final id = (await map.add(hilltop.id, 'Plot', rectangle)).id;
      await tester.pumpAndSettle();
      await sheetButton(tester, map, id, 'Edit shape');
      map.surface.dragVertex(id, 2, [gp(30.01, -97.98)]);
      await tester.pump();
      features.gate = Completer<void>();
      await tester.tap(barButton('Save'));
      await frames(tester);

      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await frames(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(locationOf(tester), AppRoutes.home);

      features.gate!.complete();
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(
        (await map.row(id)).geometry,
        toGeoJson(
          AreaGeometry.ring([...rectangleTaps]..[2] = gp(30.01, -97.98)),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('QA S04-33 D04-13: the boundary\'s acreage after its write', () {
    // 2026-12-05, S04-34 (D04-13 fixed): the two "(as built)" tests, which
    // pinned the offer to Creek Place, are deleted as QA asked; this test is
    // unskipped.
    testWidgets('QA S04-33 D04-13: when another property became current '
        'during the boundary\'s write, nothing is offered to it, and its '
        'total acres stay as they were', (tester) async {
      final (map, hilltop, creek, properties, _) = await gatedHilltop(tester);
      await savingBoundary(tester, map, properties);
      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await frames(tester);

      properties.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining("Creek Place's total acres"), findsNothing);
      expect((await stored(map, creek.id)).totalAcres, 100);
      expect(
        (await stored(map, hilltop.id)).boundary,
        isNot(toGeoJson(boundaryArea)),
      );
    });
  });
}
