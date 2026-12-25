// S15-1: an area, a line or the boundary drawn outside the Map tab
// (features/map/draw_screen.dart), reached by route and giving back what was
// saved.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary_saved.dart';
import 'package:wildlife_plan_tracker/core/domain/map/drawing.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/draw_screen.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart'
    show findingPositionText, locationTimeoutMessage;

import '../../support/boundary_box_helpers.dart' show GatedBoundaryProperties;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';

final _corners = [
  gp(30.00, -98.00),
  gp(30.00, -97.99),
  gp(30.01, -97.99),
  gp(30.01, -98.00),
];

const _here = LocationFound(
  latitude: 30.005,
  longitude: -98.005,
  accuracyMeters: 4,
);

Finder get _screen => find.byType(DrawScreen);
Finder get _bar => find.byKey(const ValueKey('drawing-bar'));
Finder get _note => find.text(DrawScreenTexts.noSignal);
Finder get _asks => find.text(DrawingTexts.discardTitle);
Finder _button(String label) => find.ancestor(
  of: find.descendant(of: _bar, matching: find.text(label)),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);
bool _enabled(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(_button(label)).onPressed != null;

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.ensureVisible(_button(label));
  await tester.pump();
  await tester.tap(_button(label));
  await tester.pumpAndSettle();
}

Future<void> _answer(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(TextButton, label));
  await tester.pumpAndSettle();
}

String _formName(WidgetTester tester) => tester
    .widget<TextFormField>(find.widgetWithText(TextFormField, 'Name'))
    .controller!
    .text;

/// The screen as a caller opens it, and what it gave back.
class _Drawn {
  _Drawn(this.map, this.property, this.properties);

  final FeatureTestApp map;
  final Property property;
  final GatedBoundaryProperties properties;

  /// What the screen closed with; [closed] once it has.
  Object? result;
  var closed = false;

  int get points => map.surface.scene.handles.length;

  Future<void> open(
    WidgetTester tester, {
    DrawingTarget target = DrawingTarget.area,
    MapFeatureType? type = MapFeatureType.foodPlot,
    String? name = 'North plot',
  }) async {
    result = null;
    closed = false;
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    unawaited(
      router
          .push<Object?>(
            AppRoutes.drawOnMap(property.id, target, type: type, name: name),
          )
          .then((value) {
            closed = true;
            result = value;
          }),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapMap(WidgetTester tester, Iterable<GeoPoint> points) async {
    for (final point in points) {
      map.surface.tap(point);
      await tester.pump();
    }
  }

  Future<List<MapFeature>> places() => map.db.select(map.db.mapFeatures).get();
  Future<Property> stored() async => (await properties.getById(property.id))!;
}

Future<_Drawn> _ranch(
  WidgetTester tester, {
  bool online = true,
  bool realSurface = false,
  Future<void> Function(_Drawn drawn)? before,
}) async {
  final map = FeatureTestApp();
  map.app.network.online = online;
  final property = await map.property('Home Ranch');
  final drawn = _Drawn(
    map,
    property,
    GatedBoundaryProperties(map.db, clock: map.app.clock),
  );
  await before?.call(drawn);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(
          tiles: map.tiles,
          surface: realSurface ? null : map.surface,
          location: map.location,
        ),
        propertyRepositoryProvider.overrideWithValue(drawn.properties),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  return drawn;
}

void _useScreen(WidgetTester tester, {double text = 1, Size? size}) {
  tester.view
    ..physicalSize = (size ?? const Size(320, 568)) * 2
    ..devicePixelRatio = 2
    ..padding = const FakeViewPadding(top: 48, bottom: 48);
  tester.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

void main() {
  group('S15-1 draws a place', () {
    for (final text in [1.0, 2.0]) {
      testWidgets('S15-1: at 320 by 568 dp and ${text}x text, three taps, '
          'Finish, the form with type and name filled, Save, and the caller '
          'gets the place', (tester) async {
        _useScreen(tester, text: text);
        final drawn = await _ranch(tester);
        await drawn.open(tester);
        expect(find.text('Draw a food plot'), findsOneWidget);
        expect(_enabled(tester, 'Finish'), isFalse);
        await drawn.tapMap(tester, _corners.take(3));
        expect(drawn.points, 3);
        await _tap(tester, 'Finish');
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        expect(_formName(tester), 'North plot');
        expect(await drawn.places(), isEmpty);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(drawn.closed, isTrue);
        expect(_screen, findsNothing);
        final [row] = await drawn.places();
        final feature = (drawn.result! as NewFeatureSaved).feature;
        expect(feature.id, row.id);
        expect(
          (feature.type, feature.name, feature.activity),
          (MapFeatureType.foodPlot, 'North plot', Activity.supplementalFood),
        );
        expect(feature.geometry, AreaGeometry.ring(_corners.take(3).toList()));
      });
    }

    testWidgets('S15-1: a line needs two points and has no shape tools', (
      tester,
    ) async {
      final drawn = await _ranch(tester);
      await drawn.open(
        tester,
        target: DrawingTarget.line,
        type: MapFeatureType.fence,
        name: 'East fence',
      );
      expect(find.text('Draw a fence'), findsOneWidget);
      expect(find.byKey(const ValueKey('drawing-tool')), findsNothing);
      await drawn.tapMap(tester, _corners.take(2));
      await _tap(tester, 'Finish');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      final feature = (drawn.result! as NewFeatureSaved).feature;
      expect(feature.type, MapFeatureType.fence);
      expect(feature.geometry, isA<LineGeometry>());
    });

    testWidgets('S15-1: leaving the form comes back to the same drawing', (
      tester,
    ) async {
      final drawn = await _ranch(tester);
      await drawn.open(tester);
      await drawn.tapMap(tester, _corners);
      await _tap(tester, 'Finish');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_screen, findsOneWidget);
      expect(drawn.points, 4);
      expect(drawn.closed, isFalse);
      expect(await drawn.places(), isEmpty);
      await _tap(tester, 'Finish');
      expect(find.byType(FeatureFormScreen), findsOneWidget);
    });

    testWidgets('S15-1: Finish on edges that cross says so and goes on', (
      tester,
    ) async {
      _useScreen(tester, text: 2);
      final drawn = await _ranch(tester, online: false);
      await drawn.open(tester);
      await drawn.tapMap(tester, [
        _corners[0],
        _corners[2],
        _corners[3],
        _corners[1],
      ]);
      await _tap(tester, 'Finish');
      expect(find.byKey(const ValueKey('drawing-error')), findsOneWidget);
      expect(find.byType(FeatureFormScreen), findsNothing);
      await _tap(tester, 'Undo');
      expect(drawn.points, 3);
    });

    testWidgets('S15-1: Undo, "Add point" at the cross, and a tool change '
        'that asks only with points drawn', (tester) async {
      final drawn = await _ranch(
        tester,
        before: (d) =>
            d.map.app.properties.setMapPoint(d.property.id, gp(30.5, -98.5)),
      );
      await drawn.open(tester);
      expect(
        drawn.map.surface.camera!.moves.first,
        CenterOn(gp(30.5, -98.5), propertyZoom),
      );
      expect(_enabled(tester, 'Undo'), isFalse);
      await tester.tap(find.text('Rectangle'));
      await tester.pumpAndSettle();
      expect(_asks, findsNothing);
      await _tap(tester, 'Add point');
      expect(drawn.map.surface.scene.handles.single.point, gp(30.5, -98.5));
      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await _answer(tester, 'Keep drawing');
      expect(drawn.points, 1);
      await tester.tap(find.text('Circle'));
      await tester.pumpAndSettle();
      await _answer(tester, 'Discard');
      expect(drawn.points, 0);
      expect(find.text(drawCirclePrompt), findsOneWidget);
      drawn.map.surface.longPress(_corners.first);
      await tester.pump();
      await _tap(tester, 'Undo');
      expect(drawn.points, 0);
    });

    testWidgets('S15-1: real taps on the map add points, and a drag moves '
        'the map', (tester) async {
      final drawn = await _ranch(
        tester,
        realSurface: true,
        before: (d) =>
            d.map.app.properties.setBoundary(d.property.id, rectangle),
      );
      await drawn.open(tester);
      final center = tester.getCenter(
        find.byKey(const ValueKey('draw-crosshair')),
      );
      int points() => tester
          .widget<DrawingBar>(find.byType(DrawingBar))
          .drawing
          .points
          .length;
      await tester.dragFrom(center, const Offset(-60, 20));
      await tester.pumpAndSettle();
      expect(points(), 0);
      for (final (i, offset) in const [
        Offset(-60, -40),
        Offset(60, -40),
        Offset(0, 50),
      ].indexed) {
        await tester.tapAt(center + offset);
        await tester.pump(const Duration(milliseconds: 400));
        expect(points(), i + 1);
      }
      await _tap(tester, 'Finish');
      expect(find.byType(FeatureFormScreen), findsOneWidget);
    });
  });

  group('S15-1 leaves', () {
    for (final (way, leave) in <(String, Future<void> Function(WidgetTester))>[
      ('Cancel', (tester) => tester.tap(_button('Cancel'))),
      ('the arrow', (tester) => tester.pageBack()),
      ('system back', (tester) => tester.binding.handlePopRoute()),
    ]) {
      testWidgets('S15-1: $way closes at once with nothing drawn, and asks '
          'with points', (tester) async {
        final drawn = await _ranch(tester);
        await drawn.open(tester);
        await drawn.tapMap(tester, _corners.take(1));
        await _tap(tester, 'Undo');
        await leave(tester);
        await tester.pumpAndSettle();
        expect(_asks, findsNothing);
        expect((drawn.closed, drawn.result), (true, null));

        await drawn.open(tester);
        await drawn.tapMap(tester, _corners.take(1));
        await leave(tester);
        await tester.pumpAndSettle();
        expect(_asks, findsOneWidget);
        await _answer(tester, 'Keep drawing');
        expect((drawn.closed, drawn.points), (false, 1));
        await leave(tester);
        await tester.pumpAndSettle();
        await _answer(tester, 'Discard');
        expect((drawn.closed, drawn.result), (true, null));
        expect(_screen, findsNothing);
        expect(await drawn.places(), isEmpty);
      });
    }

    testWidgets('S15-1: a reminder that would replace the screen asks first, '
        'only with points drawn', (tester) async {
      final drawn = await _ranch(tester);
      await drawn.open(tester);
      final guards = ProviderScope.containerOf(tester.element(_screen))
          .read(formGuardsProvider);
      expect(guards.hasChanges, isFalse);
      await drawn.tapMap(tester, _corners.take(1));
      final answer = guards.mayReplaceStack();
      await tester.pumpAndSettle();
      await _answer(tester, 'Keep drawing');
      expect(await answer, isFalse);
      expect(drawn.points, 1);
    });

    testWidgets('S15-1: the app closed while drawing, or with the form open, '
        'leaves nothing behind', (tester) async {
      final drawn = await _ranch(tester);
      for (final finish in [false, true]) {
        await drawn.open(tester);
        await drawn.tapMap(tester, _corners);
        if (finish) await _tap(tester, 'Finish');
        await tester.pumpWidget(const SizedBox());
        expect(await drawn.places(), isEmpty);
        expect((await drawn.stored()).boundary, isNull);
        if (!finish) await drawn.map.pump(tester);
      }
    });
  });

  group('S15-1 adds a position', () {
    testWidgets('S15-1: with no signal the line shows, nothing waits for the '
        'map, and "Add my position" adds a point', (tester) async {
      _useScreen(tester, text: 2);
      final drawn = await _ranch(tester, online: false);
      drawn.map.location.result = _here;
      await drawn.open(tester);
      final note = tester.getRect(_note);
      final bar = tester.getRect(_bar);
      expect(note.top, greaterThanOrEqualTo(bar.top));
      expect(note.top, lessThan(tester.getRect(_button('Finish')).top));
      await _tap(tester, 'Add my position');
      expect(drawn.points, 1);
      expect(drawn.map.surface.scene.handles.single.point, gp(30.005, -98.005));
      expect(drawn.map.surface.camera!.center, gp(30.005, -98.005));
      expect(_note, findsNothing, reason: 'a point is drawn');
      await _tap(tester, 'Undo');
      expect(_note, findsOneWidget);
      drawn.map.surface.tilesRecovered();
      await tester.pump();
      expect(_note, findsNothing);
    });

    testWidgets('S15-1: a network check that never answers holds nothing up', (
      tester,
    ) async {
      final drawn = await _ranch(tester);
      drawn.map.app.network.answerLater = Completer<bool>();
      await drawn.open(tester);
      await drawn.tapMap(tester, _corners);
      expect(_enabled(tester, 'Finish'), isTrue);
    });

    testWidgets('S15-1: no position in time says so over the map, never over '
        'the bar', (tester) async {
      _useScreen(tester, text: 2);
      final drawn = await _ranch(tester);
      await drawn.open(tester);
      await _tap(tester, 'Add my position');
      expect(find.text(locationTimeoutMessage), findsOneWidget);
      expect(drawn.points, 0);
      expect(
        tester.getRect(find.byType(SnackBar)).bottom,
        lessThanOrEqualTo(tester.getRect(_bar).top),
      );
    });

    testWidgets('S15-1: a position that arrives after the screen has closed '
        'is dropped', (tester) async {
      final drawn = await _ranch(tester);
      final later = drawn.map.location.answerLater = Completer();
      await drawn.open(tester);
      await tester.tap(_button('Add my position'));
      await tester.pump();
      expect(find.text(findingPositionText), findsOneWidget);
      expect(_enabled(tester, 'Add my position'), isFalse);
      await tester.tap(_button('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(drawn.closed, isTrue);
      later.complete(const LocationTimedOut());
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S15-1: a position that arrives after Finish changes '
        'nothing, over the form or back at the drawing', (tester) async {
      final drawn = await _ranch(tester);
      for (final backFirst in [false, true]) {
        final later = drawn.map.location.answerLater = Completer();
        await drawn.open(tester);
        await drawn.tapMap(tester, _corners);
        await tester.tap(_button('Add my position'));
        await tester.pump();
        await _tap(tester, 'Finish');
        if (!backFirst) later.complete(_here);
        await tester.pumpAndSettle();
        expect(find.byType(FeatureFormScreen), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        if (backFirst) later.complete(_here);
        await tester.pumpAndSettle();
        expect(drawn.points, 4);
        expect(_enabled(tester, 'Add my position'), isTrue);
        await tester.tap(_button('Cancel'));
        await tester.pumpAndSettle();
        await _answer(tester, 'Discard');
      }
    });

    testWidgets('S15-1: a position that arrives under "Discard this '
        'drawing?" is dropped', (tester) async {
      final drawn = await _ranch(tester);
      final later = drawn.map.location.answerLater = Completer();
      await drawn.open(tester);
      await drawn.tapMap(tester, _corners.take(1));
      await tester.tap(_button('Add my position'));
      await tester.pump();
      await tester.tap(_button('Cancel'));
      await tester.pump();
      later.complete(_here);
      await tester.pumpAndSettle();
      await _answer(tester, 'Keep drawing');
      expect(drawn.points, 1);
      expect(find.text(findingPositionText), findsNothing);
    });
  });

  group('S15-1 draws the boundary', () {
    Future<void> outline(WidgetTester tester, _Drawn drawn) async {
      await drawn.open(
        tester,
        target: DrawingTarget.boundary,
        type: null,
        name: null,
      );
      expect(find.text('Draw boundary'), findsOneWidget);
      await drawn.tapMap(tester, _corners);
      await _tap(tester, 'Finish');
      expect(find.byType(BoundaryFinishSheet), findsOneWidget);
    }

    Finder save() => find.descendant(
      of: find.byType(BoundaryFinishSheet),
      matching: find.text('Save'),
    );

    testWidgets('S15-1: Save saves it, writes no total acres and gives back '
        'its acres', (tester) async {
      final drawn = await _ranch(tester);
      final before = await drawn.stored();
      await outline(tester, drawn);
      await tester.tap(save());
      await tester.pumpAndSettle();
      final after = await drawn.stored();
      expect(readBoundary(after.boundary).area, rectangle);
      expect(after.totalAcres, before.totalAcres);
      expect(find.text(BoundaryTexts.offerTitle), findsNothing);
      expect((drawn.result! as BoundarySaved).acres, closeTo(264.3, 0.05));
      expect(_screen, findsNothing);
      expect(await drawn.places(), isEmpty);
    });

    testWidgets('S15-1: leaving its sheet writes nothing and goes back to '
        'the drawing', (tester) async {
      final drawn = await _ranch(tester);
      await outline(tester, drawn);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(BoundaryFinishSheet), findsNothing);
      expect((drawn.points, drawn.properties.sets), (4, 0));
    });

    testWidgets('S15-1: a save that fails says so and keeps the drawing', (
      tester,
    ) async {
      final drawn = await _ranch(tester);
      drawn.properties.setError = Exception('full');
      await outline(tester, drawn);
      await tester.tap(save());
      await tester.pumpAndSettle();
      expect(find.text(BoundaryTexts.saveFailed), findsOneWidget);
      expect((drawn.closed, drawn.points), (false, 4));
      drawn.properties.setError = null;
      await _tap(tester, 'Finish');
      await tester.tap(save());
      await tester.pumpAndSettle();
      expect(drawn.result, isA<BoundarySaved>());
    });

    testWidgets('S15-1: a property that has one is sent to the Map tab', (
      tester,
    ) async {
      final drawn = await _ranch(
        tester,
        before: (d) =>
            d.map.app.properties.setBoundary(d.property.id, rectangle),
      );
      await drawn.open(
        tester,
        target: DrawingTarget.boundary,
        type: null,
        name: null,
      );
      expect(find.text(DrawScreenTexts.hasBoundary), findsOneWidget);
      expect(_bar, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(drawn.closed, isTrue);
    });
  });

  group('S15-1 fits', () {
    for (final text in [1.0, 2.0]) {
      for (final target in DrawingTarget.values) {
        testWidgets('S15-1: at 320 by 568 dp and ${text}x text the map keeps '
            '240 dp and every button is at least 48 dp '
            '(${target.name}, no signal)', (tester) async {
          _useScreen(tester, text: text);
          final drawn = await _ranch(tester, online: false);
          await drawn.open(tester, target: target, type: null, name: null);
          await drawn.tapMap(tester, _corners);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final map = tester.getRect(
            find.byKey(const ValueKey('fake-map-surface')),
          );
          expect(map.height, greaterThanOrEqualTo(240));
          final bar = tester.getRect(_bar);
          expect(bar.top, map.bottom);
          for (final label in ['Cancel', 'Finish']) {
            final button = tester.getRect(_button(label));
            expect(button.height, greaterThanOrEqualTo(56));
            expect(button.bottom, lessThanOrEqualTo(568 - 24));
          }
          for (final label in ['Undo', 'Add my position', 'Add point']) {
            final size = tester.getSize(_button(label));
            expect(size.shortestSide, greaterThanOrEqualTo(48), reason: label);
            // Each can be brought into view and pressed.
            await tester.ensureVisible(_button(label));
            await tester.pump();
            expect(_button(label).hitTestable(), findsOneWidget);
          }
          if (target.closed) {
            final tools = tester.getSize(
              find.byKey(const ValueKey('drawing-tool')),
            );
            expect(tools.height, greaterThanOrEqualTo(48));
          }
        });
      }
    }

    testWidgets('S15-1: on a phone turned sideways the bar keeps its buttons '
        'and the map some room', (tester) async {
      _useScreen(tester, text: 2, size: const Size(568, 320));
      final drawn = await _ranch(tester, online: false);
      await drawn.open(tester);
      expect(tester.takeException(), isNull);
      expect(_button('Finish').hitTestable(), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('fake-map-surface'))).height,
        greaterThan(100),
      );
    });
  });

  testWidgets('S15-1: a link that doesn\'t say what to draw, or whose type '
      'is of another shape, is not found', (tester) async {
    final drawn = await _ranch(tester);
    final id = drawn.property.id;
    for (final link in [
      '${AppRoutes.drawOnMapPath}?propertyId=$id',
      '${AppRoutes.drawOnMapPath}?propertyId=$id&draw=point',
      '${AppRoutes.drawOnMapPath}?propertyId=$id&draw=area&type=later',
      AppRoutes.drawOnMap(
        id,
        DrawingTarget.line,
        type: MapFeatureType.foodPlot,
      ),
      AppRoutes.drawOnMap(
        id,
        DrawingTarget.boundary,
        type: MapFeatureType.foodPlot,
      ),
    ]) {
      await pushTo(tester, link);
      expect(find.byType(NotFoundScreen), findsOneWidget, reason: link);
      await goTo(tester, AppRoutes.home);
    }
  });

  testWidgets('S15-1: the boundary and today\'s places are drawn, without '
      'one that was taken down', (tester) async {
    final drawn = await _ranch(
      tester,
      before: (d) async {
        await d.properties.setBoundary(d.property.id, rectangle);
        await d.map.add(d.property.id, 'South plot', rectangle);
        final gone = await d.map.add(d.property.id, 'Old plot', rectangle);
        await d.map.rawPlacement(
          'gone',
          d.property.id,
          gone.id,
          from: '2020-01-01',
        );
      },
    );
    await drawn.open(tester);
    final scene = drawn.map.surface.scene;
    expect(scene.areas, hasLength(1));
    expect(scene.boundary, isNotEmpty);
  });
}
