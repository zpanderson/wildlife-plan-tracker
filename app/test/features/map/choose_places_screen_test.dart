// S15-6: the places a practice of the plan is for
// (features/map/choose_places_screen.dart), reached by route, writing nothing
// and giving back the ticked ids.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/map/add_place_button.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/choose_places_screen.dart';
import 'package:wildlife_plan_tracker/features/map/draw_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/place_point_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/test_app.dart' show tapVisible;

const _plots = 'food_plots_warm_season';
const _boxes = 'nest_boxes';

Finder get _screen => find.byType(ChoosePlacesScreen);
Finder get _all => find.byKey(const ValueKey('places-all'));
Finder get _none => find.byKey(const ValueKey('places-clear'));
Finder get _other => find.byKey(const ValueKey('places-other'));
Finder get _onMap => find.byKey(const ValueKey('places-add-on-map'));

String _line(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('places-chosen-text'))).data!;

bool _ticked(WidgetTester tester, String id) => tester
    .widget<CheckboxListTile>(
      find.byKey(ValueKey('picker-feature-$id'), skipOffstage: false),
    )
    .value!;

String _formName(WidgetTester tester) => tester
    .widget<TextFormField>(find.widgetWithText(TextFormField, 'Name'))
    .controller!
    .text;

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
  await tester.pumpAndSettle();
}

/// A property with places, and the screen as a caller opens it.
class _Ranch {
  _Ranch(this.map, this.property);

  final FeatureTestApp map;
  final Property property;

  /// What the screen closed with; [closed] once it has.
  Object? result;
  var closed = false;

  Future<String> plot(String name, {double size = 0.002}) async =>
      (await map.add(property.id, name, squareArea(size))).id;

  Future<String> area(String name, MapFeatureType type) async =>
      (await map.add(property.id, name, squareArea(0.003), type: type)).id;

  Future<void> open(
    WidgetTester tester, {
    String practice = 'Warm-season food plots',
    String? catalogKey = _plots,
    PracticeUnit? unit = PracticeUnit.acres,
    Iterable<String> chosen = const [],
  }) => openAt(
    tester,
    AppRoutes.choosePlaces(
      property.id,
      practice: practice,
      catalogKey: catalogKey,
      unit: unit,
      chosen: chosen,
    ),
  );

  Future<void> openAt(WidgetTester tester, String route) async {
    result = null;
    closed = false;
    final router = GoRouter.of(tester.element(find.byType(Navigator).first));
    unawaited(
      router.push<Object?>(route).then((value) {
        closed = true;
        result = value;
      }),
    );
    await tester.pumpAndSettle();
  }

  Future<List<MapFeature>> places() => map.db.select(map.db.mapFeatures).get();
}

Future<_Ranch> _ranch(WidgetTester tester) async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  await map.pump(tester);
  return _Ranch(map, property);
}

void main() {
  group('S15-6: the list', () {
    testWidgets("S15-6: the practice's types first, each with its type and "
        'size, then "Draw a food plot", then "Other places", folded', (
      tester,
    ) async {
      final ranch = await _ranch(tester);
      final south = await ranch.plot('South plot');
      final creek = await ranch.plot('Creek plot');
      final pasture = await ranch.area('East pasture', MapFeatureType.pasture);
      await ranch.open(tester);

      expect(find.text('Places for Warm-season food plots'), findsOneWidget);
      final size = acresLabel(areaAcres(squareArea(0.002)));
      expect(
        find.descendant(
          of: placeTile(creek),
          matching: find.text('Food plot · $size'),
        ),
        findsOneWidget,
      );
      expect(find.text('Draw a food plot'), findsOneWidget);
      expect(placeTile(pasture), findsNothing);
      final tops = [
        placeTile(creek),
        placeTile(south),
        addPlace,
        _other,
        find.text(ChoosePlacesTexts.stays),
      ].map((finder) => tester.getTopLeft(finder).dy).toList();
      expect(tops, [...tops]..sort());
      expect(_line(tester), 'None chosen.');

      await tapVisible(tester, _other);
      expect(placeTile(pasture), findsOneWidget);
    });

    testWidgets('S15-6: "All" ticks the practice\'s own places and no other; '
        '"None" unticks every one; "Done" gives back the ids and nothing is '
        'written', (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      final creek = await ranch.plot('Creek plot');
      final pasture = await ranch.area('East pasture', MapFeatureType.pasture);
      await ranch.open(tester, chosen: [pasture]);
      final before = await ranch.places();

      await tapVisible(tester, _none);
      expect(_line(tester), 'None chosen.');
      await tapVisible(tester, _all);
      expect(_ticked(tester, pasture), isFalse);
      // Each plot as its row shows it, then added.
      final acres = formatNumber(
        (areaAcres(squareArea(0.002))! * 10).round() * 2 / 10,
      );
      expect(_line(tester), '$acres acres chosen.');
      await donePlaces(tester);
      expect(_screen, findsNothing);
      expect(ranch.result, {north, creek});
      expect(await ranch.places(), before);
    });

    testWidgets('S15-6: ticks under a folded "Other places" are counted on '
        'its row and in the line, and given back', (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      final pasture = await ranch.area('East pasture', MapFeatureType.pasture);
      await ranch.open(tester, chosen: [north, pasture]);
      expect(placeTile(pasture), findsOneWidget, reason: 'open: one is ticked');
      await tapVisible(tester, _other);
      expect(placeTile(pasture), findsNothing);
      expect(find.text('Other places · 1 chosen'), findsOneWidget);
      expect(_line(tester), endsWith(' acres chosen, and 1 other place.'));
      await tapVisible(tester, _all);
      await donePlaces(tester);
      expect(ranch.result, {north, pasture});
    });

    testWidgets('S15-6: a practice with no catalog types, and one in the '
        "plan's own words, list every place, with no \"All\"", (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      final feeder = (await ranch.map.feeder(ranch.property.id, 'Feeder 1')).id;
      for (final (practice, key, unit) in [
        ('Aerial counts', 'aerial_counts', PracticeUnit.each),
        ('Keep the creek clean', null, null),
        ('Mow the old field', null, PracticeUnit.acres),
      ]) {
        await ranch.open(
          tester,
          practice: practice,
          catalogKey: key,
          unit: unit,
        );
        expect(placeTile(north), findsOneWidget, reason: practice);
        expect(placeTile(feeder), findsOneWidget, reason: practice);
        expect(_other, findsNothing, reason: practice);
        expect(_all, findsNothing, reason: practice);
        await tickPlaces(tester, [feeder]);
        expect(_line(tester), '1 place chosen.', reason: practice);
        await donePlaces(tester);
        expect(ranch.result, {feeder}, reason: practice);
      }
    });

    testWidgets('S15-6: when nothing says what it picks, a place of each kind '
        'can be added', (tester) async {
      final ranch = await _ranch(tester);
      await ranch.open(
        tester,
        practice: 'Keep the creek clean',
        catalogKey: null,
        unit: null,
      );
      expect(find.text('None on the map yet'), findsOneWidget);
      expect(_none, findsNothing);
      expect(find.text('Draw an area'), findsOneWidget);
      expect(find.text('Draw a line'), findsOneWidget);
      expect(find.text(AddPlaceButton.onMapLabel), findsOneWidget);
      expect(find.text(AddPlaceButton.standingLabel), findsOneWidget);
    });

    testWidgets('S15-6: a place chosen before and deleted since is gone from '
        'the list and from what is given back', (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      final gone = await ranch.plot('Old plot');
      await ranch.map.features.softDelete(gone);
      await ranch.open(tester, chosen: [north, gone]);
      expect(find.text('Old plot'), findsNothing);
      await donePlaces(tester);
      expect(ranch.result, {north});
    });
  });

  group('S15-6: adding', () {
    testWidgets('S15-6: "Draw a food plot" draws and saves one, and it comes '
        'back ticked', (tester) async {
      final ranch = await _ranch(tester);
      await ranch.open(tester);
      await tapVisible(tester, addPlace);
      expect(find.byType(DrawScreen), findsOneWidget);
      for (final point in [
        gp(30.00, -98.00),
        gp(30.00, -97.99),
        gp(30.01, -97.99),
      ]) {
        ranch.map.surface.tap(point);
        await tester.pump();
      }
      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();
      expect(_formName(tester), 'Food plot 1');
      await _save(tester);
      expect(_screen, findsOneWidget);
      final drawn = (await ranch.places()).single;
      expect(_ticked(tester, drawn.id), isTrue);
      expect(_line(tester), endsWith(' acres chosen.'));
      await donePlaces(tester);
      expect(ranch.result, {drawn.id});
    });

    testWidgets('S15-6: boxes have two buttons: "Place one on the map" asks '
        'for no position', (tester) async {
      final ranch = await _ranch(tester);
      await ranch.open(
        tester,
        practice: 'Nest boxes',
        catalogKey: _boxes,
        unit: PracticeUnit.each,
      );
      expect(find.text(AddPlaceButton.standingLabel), findsOneWidget);
      await tapVisible(tester, _onMap);
      expect(find.byType(PlacePointScreen), findsOneWidget);
      expect(ranch.map.location.calls, 0);
      await tester.tap(find.widgetWithText(FilledButton, 'Place point'));
      await tester.pumpAndSettle();
      expect(_formName(tester), 'Box 1');
      await _save(tester);
      expect(_line(tester), '1 box chosen.');
      await donePlaces(tester);
      expect(ranch.result, {(await ranch.places()).single.id});
    });

    testWidgets('S15-6: "Add one where I\'m standing" opens the form at the '
        "phone's position", (tester) async {
      final ranch = await _ranch(tester);
      await ranch.map.feeder(ranch.property.id, 'Feeder 1', at: gp(30, -98));
      ranch.map.location.result = const LocationFound(
        latitude: 30.0005,
        longitude: -98,
        accuracyMeters: 5,
      );
      await ranch.open(
        tester,
        practice: 'Nest boxes',
        catalogKey: _boxes,
        unit: PracticeUnit.each,
      );
      await tapVisible(tester, addPlace);
      expect(ranch.map.location.calls, 1);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await _save(tester);
      expect(_line(tester), '1 box chosen.');
    });
  });

  group('S15-6: leaving', () {
    testWidgets('S15-6: Back with nothing changed leaves at once and gives '
        'back nothing, also when a tick was taken back', (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      await ranch.open(tester, chosen: [north]);
      await tickPlaces(tester, [north]);
      await tickPlaces(tester, [north]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(ranch.closed, isTrue);
      expect(ranch.result, isNull);
    });

    testWidgets('S15-6: Back with changed ticks asks; "Keep editing" keeps '
        'them and "Discard" gives back nothing', (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      await ranch.open(tester);
      await tickPlaces(tester, [north]);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(DiscardTexts.text), findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      expect(_ticked(tester, north), isTrue);
      await pageBackDiscarding(tester);
      expect(ranch.closed, isTrue);
      expect(ranch.result, isNull);
    });

    testWidgets('S15-6: once a place was added here, the question says it '
        'stays, and it does', (tester) async {
      final ranch = await _ranch(tester);
      await ranch.open(
        tester,
        practice: 'Nest boxes',
        catalogKey: _boxes,
        unit: PracticeUnit.each,
      );
      await tapVisible(tester, _onMap);
      await tester.tap(find.widgetWithText(FilledButton, 'Place point'));
      await tester.pumpAndSettle();
      await _save(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.text(
          "What you ticked here won't be saved. Box 1 stays on the map.",
        ),
        findsOneWidget,
      );
      await discardChanges(tester);
      expect(ranch.result, isNull);
      expect((await ranch.places()).single.deletedAt, isNull);
    });

    testWidgets('S15-6: a reminder that would replace the screen asks first', (
      tester,
    ) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      await ranch.open(tester);
      final guards = ProviderScope.containerOf(tester.element(_screen))
          .read(formGuardsProvider);
      expect(guards.hasChanges, isFalse);
      await tickPlaces(tester, [north]);
      expect(guards.hasChanges, isTrue);
    });
  });

  group('S15-6: the route', () {
    test('S15-6: the route carries the practice and the ticks', () {
      final uri = Uri.parse(
        AppRoutes.choosePlaces(
          'p1',
          practice: 'Plots & strips, 50% clover',
          catalogKey: _plots,
          unit: PracticeUnit.acres,
          target: 8,
          planWords: 'North pasture',
          chosen: ['a', 'b'],
        ),
      );
      expect(uri.path, AppRoutes.choosePlacesPath);
      expect(uri.queryParameters, {
        'propertyId': 'p1',
        'practice': 'Plots & strips, 50% clover',
        'catalogKey': _plots,
        'unit': 'acres',
        'target': '8.0',
        'planWords': 'North pasture',
        'chosen': 'a,b',
      });
    });

    testWidgets('S15-6: opened again from the route alone, the start ticks are '
        'there', (tester) async {
      final ranch = await _ranch(tester);
      final north = await ranch.plot('North plot');
      await ranch.open(tester, chosen: [north]);
      final route = GoRouterState.of(tester.element(_screen)).uri.toString();
      await tester.pumpWidget(const SizedBox());
      await ranch.map.pump(tester);
      expect(_screen, findsNothing);
      await ranch.openAt(tester, route);
      expect(_ticked(tester, north), isTrue);
      await donePlaces(tester);
      expect(ranch.result, {north});
    });

    testWidgets('S15-6: a link without a practice shows "not found"', (
      tester,
    ) async {
      final ranch = await _ranch(tester);
      await ranch.openAt(
        tester,
        '${AppRoutes.choosePlacesPath}?propertyId=${ranch.property.id}',
      );
      expect(find.byType(NotFoundScreen), findsOneWidget);
    });
  });

  group('S15-6: 40 places', () {
    for (final (name, width, scale) in [
      ('393 dp', 393.0, 1.0),
      ('320 dp and 2.0x text', 320.0, 2.0),
    ]) {
      testWidgets('S15-6: at $name nothing overflows, every row can be '
          'reached, and "Done" and the line stay in view', (tester) async {
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = Size(width, 700);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final ranch = await _ranch(tester);
        final ids = [
          for (var i = 1; i <= 38; i++) await ranch.plot('Creek bottom $i'),
        ];
        final others = [
          await ranch.area('East pasture', MapFeatureType.pasture),
          await ranch.area('West pasture', MapFeatureType.pasture),
        ];
        await ranch.open(tester, chosen: [others.first]);
        await tapVisible(tester, _all);
        await tester.scrollUntilVisible(
          placeTile(others.last),
          300,
          scrollable: find
              .descendant(of: _screen, matching: find.byType(Scrollable))
              .first,
        );
        await tickPlaces(tester, [others.last]);
        expect(_line(tester), endsWith(' acres chosen, and 2 other places.'));
        final done = find.byKey(const ValueKey('places-done'));
        expect(tester.getRect(done).bottom, lessThanOrEqualTo(700));
        expect(tester.getSize(done).height, greaterThanOrEqualTo(48));
        for (final target in [placeTile(others.last), _other]) {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
        }
        await donePlaces(tester);
        expect(ranch.result, {...ids, ...others});
        expect(tester.takeException(), isNull);
      });
    }
  });
}
