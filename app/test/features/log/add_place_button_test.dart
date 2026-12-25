// S12-3 (design A3): a point added to the map from "Log work" and its list
// (core/map/add_place_button.dart; docs/design/map-work.md 4.1; D92), and
// S15-2: an area or a line drawn from there.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/formatting.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/place_picker.dart';
import 'package:wildlife_plan_tracker/features/map/draw_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/place_point_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/places_helpers.dart';

/// Inside [rectangle], drawn as the property's boundary where a test has
/// one.
const _here = LocationFound(
  latitude: 30.005,
  longitude: -97.995,
  accuracyMeters: 5,
);

Finder _field(String label) => find.widgetWithText(TextFormField, label);

String _text(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(_field(label)).controller!.text;

Future<void> _tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

/// "Save" of the screen on top.
Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
  await tester.pumpAndSettle();
}

bool _ticked(WidgetTester tester, String id) =>
    tester.widget<CheckboxListTile>(placeTile(id)).value!;

void main() {
  late PhotoTestApp photos;
  late FeatureTestApp map;
  late Property property;

  Future<PlannedPractice> ranch(
    WidgetTester tester, {
    bool traps = false,
    PracticeFields? fields,
  }) async {
    photos = PhotoTestApp(moreDetailsOpen: false);
    map = photos.map;
    map.location.result = _here;
    property = await map.property('Home Ranch');
    final (_, added) = await map.app.addPlan(
      property.id,
      startYear: 2025,
      practices: [
        fields ??
            (traps
                ? PracticeFields(
                    activity: Activity.predatorControl,
                    description: 'Feral hog control',
                    unit: PracticeUnit.head,
                    catalogKey: 'feral_hog_control',
                  )
                : PracticeFields(
                    activity: Activity.supplementalShelter,
                    description: 'Nest boxes',
                    unit: PracticeUnit.each,
                    catalogKey: 'nest_boxes',
                  )),
      ],
    );
    await photos.pump(tester);
    return added.single;
  }

  Future<String> box(String name) async => (await map.add(
    property.id,
    name,
    PointGeometry(gp(30.01, -97.98)),
    type: MapFeatureType.nestBox,
    activity: Activity.supplementalShelter,
  )).id;

  Future<void> logWork(WidgetTester tester, PlannedPractice practice) =>
      pushTo(tester, AppRoutes.logPractice(practice.practiceKey));

  Future<List<MapFeature>> places() => map.db.select(map.db.mapFeatures).get();

  Future<MapFeature> placeCalled(String name) async =>
      (await places()).singleWhere((f) => f.name == name);

  Future<List<LogEntry>> entries() => map.db.select(map.db.logEntries).get();

  group('S12-3: from the list', () {
    testWidgets('S12-3: "Add a box here" is at the end; the form opens where '
        'the phone is, as a nest box called "Box 14"; Save comes back to the '
        'list with it ticked, on the map already', (tester) async {
      final practice = await ranch(tester);
      final last = await box('Box 13');
      await logWork(tester, practice);
      expect(addPlace, findsNothing, reason: 'on the form while there is one');
      await openPlaces(tester);
      expect(find.text('Add a box here'), findsOneWidget);
      expect(
        tester.getTopLeft(addPlace).dy,
        greaterThan(tester.getTopLeft(placeTile(last)).dy),
      );
      expect(map.location.calls, 0, reason: 'nothing asked before the tap');
      await _tapShown(tester, addPlace);
      expect(map.location.calls, 1);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(_text(tester, 'Name'), 'Box 14');
      expect(find.text('Nest box or bird house'), findsOneWidget);
      expect(find.text('Supplemental shelter'), findsWidgets);
      expect(find.textContaining('30.00500, -97.99500'), findsOneWidget);
      await _save(tester);

      expect(find.byType(PlacePickerScreen), findsOneWidget);
      final added = await placeCalled('Box 14');
      expect(added.geometry, toGeoJson(PointGeometry(gp(30.005, -97.995))));
      expect(added.type, 'nestBox');
      expect(_ticked(tester, added.id), isTrue);
      expect(_ticked(tester, last), isFalse);
      expect(
        find.text(
          "Box 14 is on the map now. It stays there even if you don't save "
          'this entry.',
        ),
        findsOneWidget,
      );
      expect(await entries(), isEmpty);

      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 2 chosen', 'Box 14']);
      expect(find.text('1 box · from the map'), findsOneWidget);
      expect(placesAdded, findsOneWidget);
      await _save(tester);
      final entry = (await entries()).single;
      expect(entry.amount, 1);
      expect(await map.linked(entry.id), {added.id});
    });

    testWidgets('S12-3: two in a row are numbered on, and both are named', (
      tester,
    ) async {
      final practice = await ranch(tester);
      await box('Box 13');
      await logWork(tester, practice);
      await openPlaces(tester);
      for (final name in ['Box 14', 'Box 15']) {
        await _tapShown(tester, addPlace);
        expect(_text(tester, 'Name'), name);
        await _save(tester);
      }
      expect(
        find.textContaining('Box 14 and Box 15 are on the map now.'),
        findsOneWidget,
      );
      await donePlaces(tester);
      expect(find.text('2 boxes · from the map'), findsOneWidget);
    });

    testWidgets('S12-3: leaving the form unsaved asks nothing and adds '
        'nothing', (tester) async {
      final practice = await ranch(tester);
      await box('Box 13');
      await logWork(tester, practice);
      await openPlaces(tester);
      await _tapShown(tester, addPlace);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PlacePickerScreen), findsOneWidget);
      expect(await places(), hasLength(1));
      expect(placesAdded, findsNothing);
    });

    testWidgets('S12-3: closed without "Done", the list leaves the choice, '
        'and the form still says the box is on the map', (tester) async {
      final practice = await ranch(tester);
      await box('Box 13');
      await logWork(tester, practice);
      await openPlaces(tester);
      await _tapShown(tester, addPlace);
      await _save(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(placesRowTexts(tester), ['None of 2 chosen']);
      expect(placesAdded, findsOneWidget);
    });
  });

  group('S12-3: with none on the map', () {
    testWidgets('S12-3: the form has the row, "Add a box here" and the '
        'amount to type; adding one ticks it and gives the amount', (
      tester,
    ) async {
      final practice = await ranch(tester);
      await logWork(tester, practice);
      expect(placesRowTexts(tester), ['None on the map yet']);
      expect(typeNumberLink, findsNothing);
      final tops = [
        placesRow,
        addPlace,
        _field('Boxes'),
        _field('Notes'),
      ].map((finder) => tester.getTopLeft(finder).dy).toList();
      expect(tops, [...tops]..sort());
      expect(map.location.calls, 0);
      await _tapShown(tester, addPlace);
      expect(_text(tester, 'Name'), 'Box 1');
      await _save(tester);
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(placesRowTexts(tester), ['1 of 1 chosen', 'Box 1']);
      expect(find.text('1 box · from the map'), findsOneWidget);
      expect(placesAdded, findsOneWidget);
      expect(addPlace, findsNothing, reason: 'the list has it now');
    });

    testWidgets('S12-3: a number typed first stays, with the map\'s offered', (
      tester,
    ) async {
      final practice = await ranch(tester);
      await logWork(tester, practice);
      await _type(tester, 'Boxes', '12');
      await _tapShown(tester, addPlace);
      await _save(tester);
      expect(_text(tester, 'Boxes'), '12');
      expect(find.text('Use the map: 1 box'), findsOneWidget);
    });

    testWidgets('S12-3 (D92): what was typed and the unsaved photos are '
        'there after it; the box stays when the entry is discarded', (
      tester,
    ) async {
      final practice = await ranch(tester);
      await logWork(tester, practice);
      await _type(tester, 'Notes', 'Two had wrens');
      photos.cameraGives('IMG_0001.jpg');
      await addPhotosVia(tester, 'Take photo');
      expect(find.text('1 photo'), findsOneWidget);
      await _tapShown(tester, addPlace);
      await _save(tester);
      expect(_text(tester, 'Notes'), 'Two had wrens');
      expect(find.text('1 photo'), findsOneWidget);
      expect(placesAdded, findsOneWidget);

      // The question names the photo (S03-16).
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(await entries(), isEmpty);
      expect((await placeCalled('Box 1')).deletedAt, isNull);
    });

    testWidgets('S12-3: on Edit entry, Save links it and marks the amount', (
      tester,
    ) async {
      final practice = await ranch(tester);
      final entry = await map.app.logWork(
        propertyId: property.id,
        practice: practice,
        date: DateTime.utc(2026, 1, 14),
      );
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await _tapShown(tester, addPlace);
      await _save(tester);
      expect(find.text('1 box · from the map'), findsOneWidget);
      await _save(tester);
      final added = await placeCalled('Box 1');
      expect((await entries()).single.amount, 1);
      expect(await map.linked(entry.id), {added.id});
    });
  });

  group('S12-3: without a position on the property', () {
    for (final (name, result) in <(String, LocationResult)>[
      ('location turned off', const LocationOff()),
      ('location refused', const LocationPermissionDenied()),
      ('refused for good', const LocationPermissionDeniedForever()),
      ('no position in time', const LocationTimedOut()),
    ]) {
      testWidgets('S12-3: with $name, the map opens under a cross; "Place '
          'point" there opens the form, and Save comes back ticked', (
        tester,
      ) async {
        final practice = await ranch(tester);
        final last = await box('Box 13');
        map.location.result = result;
        await logWork(tester, practice);
        await openPlaces(tester);
        await _tapShown(tester, addPlace);
        expect(find.byType(PlacePointScreen), findsOneWidget);
        expect(find.byType(FeatureFormScreen), findsNothing);
        // Over the property: its one box.
        final camera = map.surface.camera!;
        expect(camera.moves.last, isNotNull);
        await tester.tap(find.widgetWithText(FilledButton, 'Place point'));
        await tester.pumpAndSettle();
        expect(_text(tester, 'Name'), 'Box 14');
        await _save(tester);
        expect(find.byType(PlacePickerScreen), findsOneWidget);
        expect(find.byType(PlacePointScreen), findsNothing);
        final added = await placeCalled('Box 14');
        expect(_ticked(tester, added.id), isTrue);
        expect(_ticked(tester, last), isFalse);
      });
    }

    testWidgets('S12-3: a phone outside the boundary opens the cross, not a '
        'box where the phone is', (tester) async {
      final practice = await ranch(tester);
      await map.app.properties.setBoundary(property.id, rectangle);
      map.location.result = const LocationFound(
        latitude: 31,
        longitude: -99,
        accuracyMeters: 5,
      );
      await logWork(tester, practice);
      await _tapShown(tester, addPlace);
      expect(find.byType(PlacePointScreen), findsOneWidget);
      // Leaving the form comes back to the cross, and "Cancel" to the entry.
      await tester.tap(find.widgetWithText(FilledButton, 'Place point'));
      await tester.pumpAndSettle();
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PlacePointScreen), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(await places(), isEmpty);

      map.location.result = _here;
      await _tapShown(tester, addPlace);
      expect(find.byType(FeatureFormScreen), findsOneWidget, reason: 'inside');
    });

    testWidgets('S12-3: with no boundary, a phone far from the property\'s '
        'places opens the cross too (D12-1)', (tester) async {
      final practice = await ranch(tester);
      await box('Box 13');
      map.location.result = const LocationFound(
        latitude: 31,
        longitude: -99,
        accuracyMeters: 5,
      );
      await logWork(tester, practice);
      await openPlaces(tester);
      await _tapShown(tester, addPlace);
      expect(find.byType(PlacePointScreen), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(await places(), hasLength(1));

      map.location.result = _here;
      await _tapShown(tester, addPlace);
      expect(find.byType(FeatureFormScreen), findsOneWidget, reason: 'near');
    });
  });

  testWidgets('S12-3: a practice whose places only say where adds one from '
      'its list, and its amount stays typed', (tester) async {
    final practice = await ranch(tester, traps: true);
    await map.add(
      property.id,
      'Trap 1',
      PointGeometry(gp(30.01, -97.98)),
      type: MapFeatureType.trap,
      activity: Activity.predatorControl,
    );
    await logWork(tester, practice);
    await _type(tester, 'Head', '4');
    await openPlaces(tester);
    expect(find.text('Add a trap here'), findsOneWidget);
    await _tapShown(tester, addPlace);
    expect(_text(tester, 'Name'), 'Trap 2');
    await _save(tester);
    await donePlaces(tester);
    expect(_text(tester, 'Head'), '4');
    expect(placesRowTexts(tester), ['1 of 2 chosen', 'Trap 2']);
  });

  group('S15-2 draws', () {
    PracticeFields practiceOf(String catalogKey, PracticeUnit unit) =>
        PracticeFields(
          activity: Activity.supplementalFood,
          description: 'Food plots',
          unit: unit,
          catalogKey: catalogKey,
        );
    final plots = practiceOf('food_plots_warm_season', PracticeUnit.acres);
    final square = squareArea(0.002);
    final plotAcres = '${formatNumber(storedAcres(square))} acres';

    Future<void> draw(WidgetTester tester, Iterable<GeoPoint> points) async {
      expect(find.byType(DrawScreen), findsOneWidget);
      for (final point in points) {
        map.surface.tap(point);
        await tester.pump();
      }
      await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
      await tester.pumpAndSettle();
    }

    testWidgets('S15-2: "Draw a food plot" at the end of the list opens the '
        'drawing screen, and Save comes back to the list with it ticked and '
        'its acres in the entry', (tester) async {
      final practice = await ranch(tester, fields: plots);
      final last = (await map.add(
        property.id,
        'Food plot 3',
        squareArea(0.001),
      )).id;
      await logWork(tester, practice);
      expect(addPlace, findsNothing, reason: 'on the form while there is one');
      await openPlaces(tester);
      expect(find.text('Draw a food plot'), findsOneWidget);
      expect(
        tester.getTopLeft(addPlace).dy,
        greaterThan(tester.getTopLeft(placeTile(last)).dy),
      );
      await _tapShown(tester, addPlace);
      expect(map.location.calls, 0, reason: 'a drawing asks for no position');
      await draw(tester, square.parts.single.outer);
      expect(find.byType(FeatureFormScreen), findsOneWidget);
      expect(_text(tester, 'Name'), 'Food plot 4');
      await _save(tester);

      expect(find.byType(PlacePickerScreen), findsOneWidget);
      final added = await placeCalled('Food plot 4');
      expect(_ticked(tester, added.id), isTrue);
      expect(_ticked(tester, last), isFalse);
      expect(placesAdded, findsOneWidget);
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 2 chosen', 'Food plot 4']);
      expect(find.text('$plotAcres · from the map'), findsOneWidget);
      await _save(tester);
      final entry = (await entries()).single;
      expect(entry.amount, storedAcres(square));
      expect(await map.linked(entry.id), {added.id});
    });

    testWidgets('S15-10: drawn from the list, it is ticked and shown among '
        "the other plots, and isn't chosen for the practice", (tester) async {
      final practice = await ranch(tester, fields: plots);
      final own = (await map.add(
        property.id,
        'North plot',
        squareArea(0.001),
        practiceKey: practice.practiceKey,
      )).id;
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(find.byKey(const ValueKey('places-rest')), findsNothing);
      await _tapShown(tester, addPlace);
      await draw(tester, square.parts.single.outer);
      await _save(tester);
      final added = await placeCalled('Food plot 1');
      expect(_ticked(tester, added.id), isTrue);
      expect(placeTile(added.id).hitTestable(), findsOneWidget);
      expect(find.text('Other food plots'), findsOneWidget);
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 2 chosen', 'Food plot 1']);
      await _save(tester);
      expect(await map.linked((await entries()).single.id), {added.id});
      final uses = await map.uses.getForProperty(property.id);
      expect(uses.placesOf(practice.practiceKey), {own});
    });

    testWidgets('S15-2 (D92): drawn from the form with none on the map; the '
        'form says it stays, and it does when the entry is discarded', (
      tester,
    ) async {
      final practice = await ranch(tester, fields: plots);
      await logWork(tester, practice);
      await _type(tester, 'Notes', 'Disked twice');
      await _tapShown(tester, addPlace);
      await draw(tester, square.parts.single.outer);
      await _save(tester);
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(_text(tester, 'Notes'), 'Disked twice');
      expect(placesRowTexts(tester), ['1 of 1 chosen', 'Food plot 1']);
      expect(addPlace, findsNothing, reason: 'the list has it now');
      expect(
        find.text(
          "Food plot 1 is on the map now. It stays there even if you don't "
          'save this entry.',
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(await entries(), isEmpty);
      expect((await placeCalled('Food plot 1')).deletedAt, isNull);
    });

    testWidgets('S15-2: a drawing left changes neither the list nor the map', (
      tester,
    ) async {
      final practice = await ranch(tester, fields: plots);
      await logWork(tester, practice);
      await openPlaces(tester);
      await _tapShown(tester, addPlace);
      map.surface.tap(gp(30.75, -98));
      await tester.pump();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(PlacePickerScreen), findsOneWidget);
      expect(placesAdded, findsNothing);
      expect(await places(), isEmpty);
    });

    testWidgets('S15-2: a practice of lines draws a line, whose miles are '
        'the amount', (tester) async {
      final practice = await ranch(
        tester,
        fields: PracticeFields(
          activity: Activity.habitatControl,
          description: 'Our own fencing',
          unit: PracticeUnit.miles,
        ),
      );
      await logWork(tester, practice);
      expect(find.text('Draw a line'), findsOneWidget);
      await _tapShown(tester, addPlace);
      await draw(tester, route.points);
      expect(_text(tester, 'Name'), 'Line 1');
      await _save(tester);
      expect(find.text('3.18 miles · from the map'), findsOneWidget);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('S12-3 (NFR-5): at 320 dp with 2.0x text, ${brightness.name}, '
        '"Add a box here" fits on the form and in the list, with 48 dp '
        'targets', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      Future<void> check() async {
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(tester.takeException(), isNull);
      }

      final practice = await ranch(tester);
      await logWork(tester, practice);
      await tester.ensureVisible(addPlace);
      await check();
      await _tapShown(tester, addPlace);
      await _save(tester);
      await tester.ensureVisible(placesAdded);
      await check();
      await openPlaces(tester);
      await tester.ensureVisible(placesAdded);
      await check();
      semantics.dispose();
    });
  }
}
