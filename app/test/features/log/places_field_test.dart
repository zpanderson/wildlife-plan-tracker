// S12-2 (design A2): places beside the amount on Log work and Edit entry,
// and the list behind them (features/log/places_field.dart,
// place_picker.dart; docs/design/map-work.md 1.2, 4.1, 4.2; D90, D92).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/year_providers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/details/entry_marks.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_progress.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/form_validation.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/log/place_picker.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/places_helpers.dart';

PracticeFields _practice(
  String description,
  Activity activity,
  PracticeUnit unit,
  String? catalogKey,
) => PracticeFields(
  activity: activity,
  description: description,
  unit: unit,
  catalogKey: catalogKey,
);

final _boxes = _practice(
  'Nest boxes',
  Activity.supplementalShelter,
  PracticeUnit.each,
  'nest_boxes',
);
final _plots = _practice(
  'Warm-season food plots',
  Activity.supplementalFood,
  PracticeUnit.acres,
  'food_plots_warm_season',
);
final _hogs = _practice(
  'Feral hog control',
  Activity.predatorControl,
  PracticeUnit.head,
  'feral_hog_control',
);

final _burning = _practice(
  'Burn the north side',
  Activity.habitatControl,
  PracticeUnit.each,
  null,
);

Finder _field(String label) => find.widgetWithText(TextFormField, label);

String _text(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(_field(label)).controller!.text;

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

Future<void> _tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Save'));
  await tester.pumpAndSettle();
}

/// The food plots with a target of [acres].
PracticeFields _plotsOf(double acres) => PracticeFields(
  activity: Activity.supplementalFood,
  description: 'Warm-season food plots',
  unit: PracticeUnit.acres,
  catalogKey: 'food_plots_warm_season',
  targetAmount: acres,
);

String _amountLine(WidgetTester tester) =>
    tester.widget<Text>(placesAmountLine).data!;

void main() {
  late FeatureTestApp map;
  late Property property;

  Future<PlannedPractice> ranch(
    WidgetTester tester,
    PracticeFields practice,
  ) async {
    map = FeatureTestApp(moreDetailsOpen: false);
    property = await map.property('Home Ranch');
    final (_, added) = await map.app.addPlan(
      property.id,
      startYear: 2025,
      practices: [practice],
    );
    await map.pump(tester);
    return added.single;
  }

  Future<String> box(String name, {DateTime? since}) async =>
      (await map.features.addPlaced(
        property.id,
        MapFeatureFields(
          type: MapFeatureType.nestBox,
          name: name,
          geometry: toGeoJson(PointGeometry(gp(30.75, -98.67))),
          activity: Activity.supplementalShelter,
        ),
        since: since,
      )).id;

  Future<List<String>> boxes(int count) async => [
    for (var i = 1; i <= count; i++) await box('Box $i'),
  ];

  Future<String> plot(String name, AreaGeometry shape) async => (await map.add(
    property.id,
    name,
    shape,
    activity: Activity.supplementalFood,
  )).id;

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  /// An entry saved as the form saves it; [fromMap] marks its amount as its
  /// places'.
  Future<LogEntry> logged(
    WidgetTester tester,
    PlannedPractice practice,
    DateTime date, {
    double? amount,
    Iterable<String> places = const [],
    bool fromMap = false,
    Map<String, String> answers = const {},
  }) {
    map.app.now = map.app.now.add(const Duration(seconds: 1));
    return container(tester)
        .read(entryServiceProvider)
        .add(
          EntryFields(
            propertyId: property.id,
            practiceKey: practice.practiceKey,
            activity: practice.activity,
            startDate: date,
            amount: amount,
            unit: practice.unit,
          ),
          featureIds: places.toSet(),
          detailChanges: DetailChanges(
            now: {if (fromMap) amountFromKey: amountFromPlaces, ...answers},
            kinds: {
              if (fromMap) amountFromKey: DetailKind.choice,
              for (final key in answers.keys) key: DetailKind.text,
            },
          ),
        );
  }

  Future<LogEntry> only(WidgetTester tester) async => (await (map.db.select(
    map.db.logEntries,
  )..where((e) => e.deletedAt.isNull())).get()).single;

  Future<LogEntry> stored(String id) => (map.db.select(
    map.db.logEntries,
  )..where((e) => e.id.equals(id))).getSingle();

  /// The entry's mark: null for none, and for one cleared.
  Future<String?> mark(String entryId) async =>
      (await map.db.select(map.db.entryDetails).get())
          .where((d) => d.logEntryId == entryId && d.detailKey == amountFromKey)
          .firstOrNull
          ?.value;

  Future<int> changesCount() async =>
      (await map.db.select(map.db.changes).get()).length;

  Future<void> logWork(WidgetTester tester, PlannedPractice practice) =>
      pushTo(tester, AppRoutes.logPractice(practice.practiceKey));

  final january = DateTime.utc(2026, 1, 14);

  group('S12-2: new work', () {
    testWidgets('S12-2: the row is under the date in place of the amount, and '
        'the amount follows the boxes ticked; Save writes it, its places and '
        'where it came from', (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(3);
      await logWork(tester, practice);
      expect(placesRowTexts(tester), ['None of 3 chosen']);
      expect(find.text('Boxes on the map'), findsOneWidget);
      expect(_field('Boxes'), findsNothing);
      expect(placesAmountLine, findsNothing);
      expect(typeNumberLink, findsOneWidget);
      expect(
        tester.getTopLeft(placesRow).dy,
        greaterThan(tester.getBottomLeft(_field('Date')).dy),
      );
      expect(
        tester.getTopLeft(placesRow).dy,
        lessThan(tester.getTopLeft(_field('Notes')).dy),
      );

      await openPlaces(tester);
      expect(find.text('Choose boxes'), findsOneWidget);
      await tickPlaces(tester, ids.take(2));
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['2 of 3 chosen', 'Box 1 and Box 2']);
      expect(_amountLine(tester), '2 boxes · from the map');
      await _save(tester);

      final entry = await only(tester);
      expect(entry.amount, 2);
      expect(await map.linked(entry.id), ids.take(2).toSet());
      expect(await mark(entry.id), amountFromPlaces);
    });

    testWidgets('S12-2: "Location on map" isn\'t offered a second time under '
        '"More details"', (tester) async {
      final practice = await ranch(tester, _boxes);
      await logWork(tester, practice);
      await _tapShown(tester, find.byKey(const ValueKey('more-details')));
      expect(find.byKey(const ValueKey('location-on-map')), findsNothing);
    });

    testWidgets('S12-2: unplanned work picks nothing and keeps its amount and '
        '"Location on map"', (tester) async {
      await ranch(tester, _boxes);
      await pushTo(
        tester,
        AppRoutes.logUnplannedWork(Activity.supplementalShelter),
      );
      expect(placesRow, findsNothing);
      expect(_field('Amount'), findsOneWidget);
      await _tapShown(tester, find.byKey(const ValueKey('more-details')));
      expect(find.byKey(const ValueKey('location-on-map')), findsOneWidget);
    });

    testWidgets('S12-2: a food plot gives its acres as they were on the '
        "entry's date", (tester) async {
      final practice = await ranch(tester, _plots);
      final small = squareArea(.001);
      final large = squareArea(.002);
      final id = await plot('North plot', small);
      await map.rawPlacement(
        'grew',
        property.id,
        id,
        from: '2026-11-20',
        shape: toGeoJson(large),
      );
      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, [id]);
      await donePlaces(tester);
      expect(_amountLine(tester), '${storedAcres(large)} acres · from the map');
      // Nov 28 to Nov 9: before it grew.
      await _tapShown(tester, _field('Date'));
      await tester.tap(find.text('9'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(_amountLine(tester), '${storedAcres(small)} acres · from the map');
      await _save(tester);
      expect((await only(tester)).amount, storedAcres(small));
    });

    testWidgets("S12-2 (S02-7 AC9): acres from the map over the property's "
        'total get the warning, and save', (tester) async {
      final practice = await ranch(tester, _plots);
      await map.app.properties.update(
        property.id,
        PropertyFields.of(property).copyWith(totalAcres: 1.0),
      );
      final shape = squareArea(.002);
      final id = await plot('North plot', shape);
      await logWork(tester, practice);
      expect(find.byType(FieldWarning), findsNothing);
      await openPlaces(tester);
      await tickPlaces(tester, [id]);
      await donePlaces(tester);
      expect(find.byType(FieldWarning), findsOneWidget);
      await _save(tester);
      expect((await only(tester)).amount, storedAcres(shape));
    });

    testWidgets('S12-2: "Type a number instead" shows the field, with its '
        "help, and the number typed is the person's: no mark, and new ticks "
        'leave it until the map is asked for', (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(3);
      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, ids.take(2));
      await donePlaces(tester);
      await typeANumber(tester);
      expect(placesAmountLine, findsNothing);
      expect(_text(tester, 'Boxes'), '2', reason: "the map's, to change");
      await _type(tester, 'Boxes', '5');
      await openPlaces(tester);
      await tickPlaces(tester, [ids.last]);
      await donePlaces(tester);
      expect(_text(tester, 'Boxes'), '5');
      expect(find.text('Use the map: 3 boxes'), findsOneWidget);
      await _tapShown(tester, useMapLink);
      expect(_amountLine(tester), '3 boxes · from the map');
      await typeANumber(tester);
      expect(_text(tester, 'Boxes'), '5');
      await _save(tester);
      final entry = await only(tester);
      expect(entry.amount, 5);
      expect(await map.linked(entry.id), ids.toSet());
      expect(await mark(entry.id), isNull);
    });

    testWidgets("S12-2 (S05-7 AC3): a box that wasn't there on the date is "
        'counted, with the advice under the row; Save keeps it', (
      tester,
    ) async {
      final practice = await ranch(tester, _boxes);
      final late = await box('Box 1', since: DateTime.utc(2026, 11, 25));
      final entry = await logged(tester, practice, january);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(placesRowTexts(tester), ['None there on that date']);
      expect(_field('Boxes'), findsOneWidget, reason: 'nothing to tick');
      await openPlaces(tester);
      await tickPlaces(tester, [late]);
      await donePlaces(tester);
      expect(
        find.text(
          "Box 1 wasn't on the map on Jan 14, 2026. The entry keeps it.",
        ),
        findsOneWidget,
      );
      expect(_amountLine(tester), '1 box · from the map');
      await _save(tester);
      expect((await stored(entry.id)).amount, 1);
      expect(await map.linked(entry.id), {late});
    });

    testWidgets('S12-2, S15-2: with no plot on the map the row says so and '
        'offers to draw one, and the acres are typed straight away', (
      tester,
    ) async {
      final practice = await ranch(tester, _plots);
      await logWork(tester, practice);
      expect(placesRowTexts(tester), ['None on the map yet']);
      expect(find.text('Food plots on the map'), findsOneWidget);
      expect(find.text('Draw a food plot'), findsOneWidget);
      expect(typeNumberLink, findsNothing);
      await _type(tester, 'Acres', '2');
      await openPlaces(tester);
      expect(find.text('Draw a food plot'), findsOneWidget);
      await donePlaces(tester);
      await _save(tester);
      expect((await only(tester)).amount, 2);
    });

    testWidgets("S12-2: a practice in the plan's own words, in acres, with "
        'nothing on the map: its acres are typed straight away', (
      tester,
    ) async {
      final practice = await ranch(
        tester,
        _practice(
          'Shred the back field',
          Activity.habitatControl,
          PracticeUnit.acres,
          null,
        ),
      );
      await logWork(tester, practice);
      expect(find.text('Areas on the map'), findsOneWidget);
      await _type(tester, 'Acres', '7');
      await _save(tester);
      expect((await only(tester)).amount, 7);
    });

    testWidgets('S12-2 (D92): saved with nothing picked and nothing typed', (
      tester,
    ) async {
      final practice = await ranch(tester, _boxes);
      await boxes(1);
      await logWork(tester, practice);
      await _save(tester);
      final entry = await only(tester);
      expect(entry.amount, isNull);
      expect(await mark(entry.id), isNull);
    });

    testWidgets('S12-2: "Log work here" opens with its place ticked and its '
        'amount', (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(2);
      await pushTo(
        tester,
        AppRoutes.logPractice(practice.practiceKey, mapFeatureId: ids.first),
      );
      expect(placesRowTexts(tester), ['1 of 2 chosen', 'Box 1']);
      expect(_amountLine(tester), '1 box · from the map');
      // Opened, not changed: Back asks nothing.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsNothing);
    });

    testWidgets('S12-2: places that only say where: with none on the map '
        'there is no row, and "Location on map" is under "More details"', (
      tester,
    ) async {
      final practice = await ranch(tester, _hogs);
      await box('Box 1');
      await logWork(tester, practice);
      expect(placesRow, findsNothing);
      await _tapShown(tester, find.byKey(const ValueKey('more-details')));
      expect(find.byKey(const ValueKey('location-on-map')), findsOneWidget);
    });

    testWidgets('S12-2: with a trap on the map its row is below the amount, '
        'which stays typed, and in "Location on map"\'s place', (tester) async {
      final practice = await ranch(tester, _hogs);
      final trap = await map.add(
        property.id,
        'Trap 1',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.trap,
        activity: Activity.predatorControl,
      );
      await logWork(tester, practice);
      expect(find.text('Traps on the map'), findsOneWidget);
      expect(
        tester.getTopLeft(placesRow).dy,
        greaterThan(tester.getBottomLeft(_field('Head')).dy),
      );
      expect(typeNumberLink, findsNothing);
      await openPlaces(tester);
      await tickPlaces(tester, [trap.id]);
      await donePlaces(tester);
      expect(_text(tester, 'Head'), isEmpty);
      expect(useMapLink, findsNothing);
      await _type(tester, 'Head', '4');
      await _tapShown(tester, find.byKey(const ValueKey('more-details')));
      expect(find.byKey(const ValueKey('location-on-map')), findsNothing);
      await _save(tester);
      final entry = await only(tester);
      expect(entry.amount, 4);
      expect(await map.linked(entry.id), {trap.id});
      expect(await mark(entry.id), isNull);
    });

    testWidgets("S12-2: a place the map can't measure is named, and the "
        'acres are typed', (tester) async {
      final practice = await ranch(tester, _plots);
      const id = 'bow-tie';
      await map.raw(
        id,
        property.id,
        type: 'foodPlot',
        geometry: bowTieGeoJson,
        name: 'Bow tie',
      );
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(find.text("Can't be measured"), findsOneWidget);
      await tickPlaces(tester, [id]);
      await donePlaces(tester);
      expect(find.text("The map can't measure Bow tie."), findsOneWidget);
      await _type(tester, 'Acres', '2');
      await _save(tester);
      expect((await only(tester)).amount, 2);
    });
  });

  group('S12-2: Edit entry', () {
    testWidgets('S12-2: an amount with no places opens as the typed number, '
        'and Save changes nothing', (tester) async {
      final practice = await ranch(tester, _boxes);
      await boxes(3);
      final entry = await logged(tester, practice, january, amount: 12);
      final before = await changesCount();
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(_text(tester, 'Boxes'), '12');
      expect(placesAmountLine, findsNothing);
      expect(placesRowTexts(tester), ['None of 3 chosen']);
      await _save(tester);
      expect(find.text('Entry updated'), findsNothing);
      final after = await stored(entry.id);
      expect((after.amount, after.updatedAt), (12, entry.updatedAt));
      expect(await changesCount(), before);
    });

    testWidgets('S12-2: places picked before this version, with no mark, keep '
        "the number until they change, and it isn't lost then", (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(3);
      final entry = await logged(
        tester,
        practice,
        january,
        amount: 5,
        places: ids.take(2),
      );
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(_text(tester, 'Boxes'), '5');
      // "Done" with the same ticks is no change.
      await openPlaces(tester);
      await donePlaces(tester);
      expect(_text(tester, 'Boxes'), '5');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsNothing);

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await openPlaces(tester);
      await tickPlaces(tester, [ids.last]);
      await donePlaces(tester);
      expect(_amountLine(tester), '3 boxes · from the map');
      await typeANumber(tester);
      expect(_text(tester, 'Boxes'), '5');
      await _tapShown(tester, useMapLink);
      await _save(tester);
      expect((await stored(entry.id)).amount, 3);
      expect(await mark(entry.id), amountFromPlaces);
    });

    testWidgets("S12-2: a marked amount isn't measured again because the form "
        'opened: its shape was corrected since', (tester) async {
      final practice = await ranch(tester, _plots);
      final id = await plot('North plot', squareArea(.002));
      final entry = await logged(
        tester,
        practice,
        january,
        amount: 1.5,
        places: [id],
        fromMap: true,
      );
      final before = await changesCount();
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(_amountLine(tester), '1.5 acres · from the map');
      await _type(tester, 'Notes', 'Rain that week');
      await _save(tester);
      final after = await stored(entry.id);
      expect((after.amount, after.notes), (1.5, 'Rain that week'));
      expect(await mark(entry.id), amountFromPlaces);
      expect(await changesCount(), before + 1, reason: 'the notes alone');
    });

    testWidgets('S12-2: typing a number over a marked amount clears the mark', (
      tester,
    ) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(2);
      final entry = await logged(
        tester,
        practice,
        january,
        amount: 2,
        places: ids,
        fromMap: true,
      );
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await typeANumber(tester);
      await _type(tester, 'Boxes', '1');
      await _save(tester);
      expect((await stored(entry.id)).amount, 1);
      expect(await mark(entry.id), isNull);
      expect(await map.linked(entry.id), ids.toSet());
    });

    testWidgets("S12-2: the mark isn't an answer: \"Same as last time?\" for "
        'the crops still shows, and neither offer fills the other', (
      tester,
    ) async {
      final practice = await ranch(tester, _plots);
      final id = await plot('North plot', squareArea(.001));
      await logged(
        tester,
        practice,
        january,
        amount: 1,
        places: [id],
        fromMap: true,
        answers: {'food_plot.crops': 'Milo'},
      );
      final bare = await logged(
        tester,
        practice,
        DateTime.utc(2026, 6, 1),
        amount: 1,
        places: [id],
        fromMap: true,
      );
      await pushTo(tester, AppRoutes.editEntry(bare.id));
      expect(find.text('Same as Jan 14, 2026? Milo'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await logWork(tester, practice);
      await _tapShown(tester, find.byKey(const ValueKey('last-time-use')));
      expect(placesRowTexts(tester), ['None of 1 chosen']);
      await pageBackDiscarding(tester);
      await logWork(tester, practice);
      await openPlaces(tester);
      await _tapShown(
        tester,
        find.byKey(const ValueKey('places-last-time-use')),
      );
      await donePlaces(tester);
      expect(find.text('Same as Jan 14, 2026? Milo'), findsOneWidget);
    });
  });

  group('S12-2: leaving', () {
    testWidgets('S12-2: ticked places are a change; asking to type and typing '
        'nothing is not', (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(1);
      await logWork(tester, practice);
      await typeANumber(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsNothing);

      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, ids);
      await donePlaces(tester);
      await pageBackDiscarding(tester);
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(await map.db.select(map.db.logEntries).get(), isEmpty);
    });
  });

  group('S12-2: the list', () {
    testWidgets('S12-2: "All" ticks the boxes there that day and "None" '
        'unticks everything; the others, and those not there, are apart', (
      tester,
    ) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(3);
      final late = await box('Box 4', since: DateTime.utc(2026, 11, 25));
      final gate = await map.add(
        property.id,
        'Gate 1',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final entry = await logged(tester, practice, january);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await openPlaces(tester);
      bool ticked(String id) =>
          tester.widget<CheckboxListTile>(placeTile(id)).value!;
      await tester.tap(find.byKey(const ValueKey('places-all')));
      await tester.pumpAndSettle();
      expect([for (final id in ids) ticked(id)], [true, true, true]);
      expect(ticked(late), isFalse);
      expect(
        tester.getTopLeft(placeTile(late)).dy,
        greaterThan(tester.getTopLeft(find.text('Not there on that date')).dy),
      );
      // Closed until opened.
      expect(placeTile(gate.id).hitTestable(), findsNothing);
      await _tapShown(tester, find.byKey(const ValueKey('places-other')));
      await tickPlaces(tester, [gate.id]);
      await donePlaces(tester);
      expect(_amountLine(tester), '3 boxes · from the map');
      expect(placesRowTexts(tester).first, '3 of 3 chosen');
      await openPlaces(tester);
      expect(placeTile(gate.id).hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('places-clear')));
      await tester.pumpAndSettle();
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['None of 3 chosen']);
      expect(placesAmountLine, findsNothing);
    });

    testWidgets('S12-2: "Same 2 as …?" ticks the last entry\'s boxes and only '
        'when tapped; a box worked this year says when', (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(3);
      await logged(
        tester,
        practice,
        january,
        amount: 2,
        places: ids.take(2),
        fromMap: true,
      );
      await logWork(tester, practice);
      expect(placesRowTexts(tester), ['None of 3 chosen']);
      await openPlaces(tester);
      expect(find.text('Same 2 as Jan 14, 2026?'), findsOneWidget);
      // S13-2 (2026-12-23): was "Worked Jan 14" alone.
      expect(
        find.text('Worked Jan 14 · counts once this year'),
        findsNWidgets(2),
      );
      expect(find.textContaining('Worked'), findsNWidgets(2));
      for (final id in ids) {
        expect(tester.widget<CheckboxListTile>(placeTile(id)).value, isFalse);
      }
      await tester.tap(find.byKey(const ValueKey('places-last-time-use')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('places-last-time')), findsNothing);
      await donePlaces(tester);
      expect(_amountLine(tester), '2 boxes · from the map');
    });

    testWidgets('S13-2: "counts once this year" only where ticking adds '
        "nothing: not for a typed amount's boxes, the edited entry's own, or "
        "last year's", (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(3);
      final counted = await logged(
        tester,
        practice,
        january,
        amount: 1,
        places: [ids[0]],
        fromMap: true,
      );
      await logged(tester, practice, january, amount: 1, places: [ids[1]]);
      await logged(
        tester,
        practice,
        DateTime.utc(2025, 12, 31),
        amount: 1,
        places: [ids[2]],
        fromMap: true,
      );
      Finder says(String id, String text) =>
          find.descendant(of: placeTile(id), matching: find.text(text));
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(
        says(ids[0], 'Worked Jan 14 · counts once this year'),
        findsOneWidget,
      );
      expect(says(ids[1], 'Worked Jan 14'), findsOneWidget);
      expect(find.textContaining('Worked'), findsNWidgets(2));
      // Ticked, it stays, and the year keeps its one box.
      await tickPlaces(tester, [ids[0]]);
      expect(find.textContaining('counts once'), findsOneWidget);
      await donePlaces(tester);
      // A number typed here is added whatever is ticked.
      await typeANumber(tester);
      await _type(tester, 'Boxes', '4');
      await openPlaces(tester);
      expect(find.text('Worked Jan 14'), findsNWidgets(2));
      expect(find.textContaining('counts once'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await pageBackDiscarding(tester);

      await pushTo(tester, AppRoutes.editEntry(counted.id));
      await openPlaces(tester);
      expect(find.text('Worked Jan 14'), findsOneWidget);
      expect(find.textContaining('counts once'), findsNothing);
    });

    testWidgets('S13-2: a plot says its acres, the day and "counts once this '
        'year"', (tester) async {
      final practice = await ranch(tester, _plots);
      final id = await plot('North plot', squareArea(0.001));
      await logged(
        tester,
        practice,
        january,
        amount: 2,
        places: [id],
        fromMap: true,
      );
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(
        find.textContaining(
          RegExp(r'^[\d.,]+ acres · Worked Jan 14 · counts once this year$'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S12-2: closed without "Done", the list changes nothing', (
      tester,
    ) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(1);
      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, ids);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(placesRowTexts(tester), ['None of 1 chosen']);
    });
  });

  group("S16-1: the plan's acres", () {
    /// Two plots of 1.99 acres together, chosen for a practice with a target
    /// of [acres], and Log work open with both ticked.
    Future<List<String>> ticked(WidgetTester tester, double acres) async {
      final practice = await ranch(tester, _plotsOf(acres));
      final ids = [
        await plot('Creek plot', squareArea(.0006)),
        await plot('North plot', squareArea(.000632)),
      ];
      await map.uses.setPlaces(property.id, practice.practiceKey, ids);
      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, ids);
      await donePlaces(tester);
      return ids;
    }

    final measured = find.byKey(const ValueKey('places-measured'));
    final offPlan = find.byKey(const ValueKey('places-off-plan'));

    testWidgets("S16-1: both plots at 1.99 acres record the plan's 2, saying "
        'what the map measures, and the practice is done on Home', (
      tester,
    ) async {
      final ids = await ticked(tester, 2);
      expect(_amountLine(tester), '2 acres · from your plan');
      expect(
        tester.widget<Text>(measured).data,
        'The map measures 1.99 acres.',
      );
      expect(offPlan, findsNothing);

      // One of them is what it measures.
      await openPlaces(tester);
      await tickPlaces(tester, [ids.last]);
      await donePlaces(tester);
      expect(_amountLine(tester), '0.94 acres · from the map');
      expect(measured, findsNothing);
      await openPlaces(tester);
      await tickPlaces(tester, [ids.last]);
      await donePlaces(tester);

      // A typed number is the person's, and the way back is the plan's.
      await typeANumber(tester);
      expect(measured, findsNothing);
      await _type(tester, 'Acres', '1.5');
      expect(find.text('Use your plan: 2 acres'), findsOneWidget);
      await _tapShown(tester, useMapLink);
      await _save(tester);

      final entry = await only(tester);
      expect(entry.amount, 2);
      expect(await mark(entry.id), amountFromPlaces);
      expect(await map.linked(entry.id), ids.toSet());
      final home = container(tester)
          .read(yearDashboardProvider((propertyId: property.id, year: 2026)));
      final progress = home.requireValue.practices.single;
      expect(progress.status, PracticeStatus.done);
      expect(progress.progressLabel, '2 of 2 acres');
    });

    testWidgets('S16-1: more than a tenth apart, the measured acres are '
        'recorded, with the difference as advice', (tester) async {
      await ticked(tester, 8);
      expect(_amountLine(tester), '1.99 acres · from the map');
      expect(measured, findsNothing);
      expect(
        find.descendant(
          of: offPlan,
          matching: find.text(
            'Your plan says 8 acres. The places you chose measure 1.99 acres.',
          ),
        ),
        findsOneWidget,
      );
      await _save(tester);
      expect((await only(tester)).amount, 1.99);
    });

    testWidgets('S16-1: an entry saved at 1.99 opens as it was, and its '
        'screen says nothing', (tester) async {
      final practice = await ranch(tester, _plotsOf(2));
      final ids = [
        await plot('Creek plot', squareArea(.0006)),
        await plot('North plot', squareArea(.000632)),
      ];
      await map.uses.setPlaces(property.id, practice.practiceKey, ids);
      final entry = await logged(
        tester,
        practice,
        january,
        amount: 1.99,
        places: ids,
        fromMap: true,
      );
      await pushTo(tester, AppRoutes.entry(entry.id));
      expect(find.textContaining('The map now measures'), findsNothing);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(_amountLine(tester), '1.99 acres · from the map');
      final before = await changesCount();
      await _save(tester);
      expect(await changesCount(), before);
      expect((await stored(entry.id)).amount, 1.99);
    });
  });

  group('QA S16-1 (round 1)', () {
    testWidgets("QA S16-1: a fence that measures 0.49 miles records the plan's "
        '0.5', (tester) async {
      final practice = await ranch(
        tester,
        PracticeFields(
          activity: Activity.supplementalShelter,
          description: 'Fence line',
          unit: PracticeUnit.miles,
          catalogKey: 'fence_line_management',
          targetAmount: 0.5,
        ),
      );
      final fence = await map.add(
        property.id,
        'South fence',
        LineGeometry([gp(30.75, -98.67), gp(30.75 + 0.0071, -98.67)]),
        type: MapFeatureType.fence,
      );
      await map.uses.setPlaces(property.id, practice.practiceKey, [fence.id]);
      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, [fence.id]);
      await donePlaces(tester);
      expect(_amountLine(tester), '0.5 miles · from your plan');
      expect(find.text('The map measures 0.49 miles.'), findsOneWidget);
      await _save(tester);
      expect((await only(tester)).amount, 0.5);
      final home = container(tester)
          .read(yearDashboardProvider((propertyId: property.id, year: 2026)));
      final progress = home.requireValue.practices.single;
      expect(progress.status, PracticeStatus.done);
      expect(progress.progressLabel, '0.5 of 0.5 miles');
    });

    testWidgets('QA S16-1: one of two plots, for work dated before the year '
        "they were chosen, isn't said to be all of them", (tester) async {
      final practice = await ranch(tester, _plotsOf(2));
      final ids = [
        await plot('Creek plot', squareArea(.0006)),
        await plot('North plot', squareArea(.000632)),
      ];
      await map.uses.setPlaces(property.id, practice.practiceKey, ids);
      await logWork(tester, practice);
      await openPlaces(tester);
      await tickPlaces(tester, [ids.first]);
      await donePlaces(tester);
      final offPlan = find.byKey(const ValueKey('places-off-plan'));
      expect(_amountLine(tester), '0.94 acres · from the map');
      expect(offPlan, findsNothing);
      await _tapShown(tester, _field('Date'));
      await enterPickerDate(tester, DateTime.utc(2025, 9, 1));
      await tester.pumpAndSettle();
      expect(_amountLine(tester), '0.94 acres · from the map');
      expect(offPlan, findsNothing);

      // Both of them are the plan's in that year too.
      await openPlaces(tester);
      await tickPlaces(tester, [ids.last]);
      await donePlaces(tester);
      expect(_amountLine(tester), '2 acres · from your plan');
    });
  });

  group('S15-10: places chosen for the practice', () {
    Finder key(String key) => find.byKey(ValueKey(key));
    bool ticked(WidgetTester tester, String id) => tester
        .widget<CheckboxListTile>(
          find.byKey(ValueKey('picker-feature-$id'), skipOffstage: false),
        )
        .value!;

    /// Three plots, the first two chosen for [practice].
    Future<List<String>> plots(PlannedPractice practice) async {
      final ids = [
        await plot('North plot', squareArea(0.001)),
        await plot('Creek plot', squareArea(0.002)),
        await plot('East plot', squareArea(0.003)),
      ];
      await map.uses.setPlaces(property.id, practice.practiceKey, ids.take(2));
      return ids;
    }

    testWidgets('S15-10: they are first, as "For this practice"; "All" and '
        '"2 of 2" are of them, and the other plots are folded', (tester) async {
      final practice = await ranch(tester, _plots);
      final [north, creek, east] = await plots(practice);
      await logWork(tester, practice);
      expect(placesRowTexts(tester), ['None of 2 chosen']);
      await openPlaces(tester);
      expect(find.text('For this practice'), findsOneWidget);
      expect(
        tester.getTopLeft(placeTile(creek)).dy,
        lessThan(tester.getTopLeft(placeTile(north)).dy),
      );
      expect(
        tester.getTopLeft(key('places-rest')).dy,
        greaterThan(tester.getTopLeft(placeTile(north)).dy),
      );
      expect(find.text('Other food plots'), findsOneWidget);
      expect(placeTile(east).hitTestable(), findsNothing);
      await tester.tap(key('places-all'));
      await tester.pumpAndSettle();
      expect(
        [
          for (final id in [north, creek, east]) ticked(tester, id),
        ],
        [true, true, false],
      );
      await donePlaces(tester);
      expect(placesRowTexts(tester), [
        '2 of 2 chosen',
        'Creek plot and North plot',
      ]);
      // One beside them is counted beside them.
      await openPlaces(tester);
      await _tapShown(tester, key('places-rest'));
      await tickPlaces(tester, [east]);
      await donePlaces(tester);
      expect(placesRowTexts(tester).first, '3 of 3 chosen');
    });

    testWidgets('S15-10: a gate chosen for it is one of them, and the acres '
        'are still the plots\'', (tester) async {
      final practice = await ranch(tester, _plots);
      final shape = squareArea(0.002);
      final id = await plot('North plot', shape);
      final gate = await map.add(
        property.id,
        'Gate 1',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      await map.uses.setPlaces(property.id, practice.practiceKey, [
        id,
        gate.id,
      ]);
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(key('places-other'), findsNothing);
      await tester.tap(key('places-all'));
      await tester.pumpAndSettle();
      await donePlaces(tester);
      expect(placesRowTexts(tester).first, '2 of 2 chosen');
      await _save(tester);
      final entry = await only(tester);
      expect(entry.amount, storedAcres(shape));
      expect(await map.linked(entry.id), {id, gate.id});
    });

    testWidgets("S15-10: an entry saved with a place that isn't chosen for "
        'the practice opens with it ticked and shown, and closing the fold '
        'keeps it', (tester) async {
      final practice = await ranch(tester, _plots);
      final [north, _, east] = await plots(practice);
      final entry = await logged(
        tester,
        practice,
        january,
        amount: storedAcres(squareArea(0.003)),
        places: [east],
        fromMap: true,
      );
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(placesRowTexts(tester), ['1 of 3 chosen', 'East plot']);
      await openPlaces(tester);
      expect(placeTile(east).hitTestable(), findsOneWidget);
      expect(ticked(tester, east), isTrue);
      expect(ticked(tester, north), isFalse);
      await _tapShown(tester, key('places-rest'));
      expect(placeTile(east).hitTestable(), findsNothing);
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 3 chosen', 'East plot']);
      await _save(tester);
      expect(await map.linked(entry.id), {east});
      expect((await stored(entry.id)).amount, entry.amount);
    });

    testWidgets('S15-10: with those chosen not there that day, the list is '
        'of its types again', (tester) async {
      final practice = await ranch(tester, _boxes);
      final ids = await boxes(2);
      final late = await box('Box 3', since: DateTime.utc(2026, 11, 25));
      await map.uses.setPlaces(property.id, practice.practiceKey, [late]);
      final entry = await logged(tester, practice, january);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(placesRowTexts(tester), ['None of 2 chosen']);
      await openPlaces(tester);
      expect(find.text('For this practice'), findsNothing);
      expect(key('places-rest'), findsNothing);
      expect(placeTile(ids.first).hitTestable(), findsOneWidget);
      expect(find.text('Not there on that date'), findsOneWidget);
    });

    testWidgets("S15-10: a practice in the plan's own words has a row that "
        'only says where, once it has places', (tester) async {
      final practice = await ranch(tester, _burning);
      final id = await plot('North pasture', squareArea(0.004));
      final other = await plot('East pasture', squareArea(0.004));
      await logWork(tester, practice);
      expect(placesRow, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await map.uses.setPlaces(property.id, practice.practiceKey, [id]);
      await logWork(tester, practice);
      expect(find.text('Places on the map'), findsOneWidget);
      expect(placesRowTexts(tester), ['None of 1 chosen']);
      expect(typeNumberLink, findsNothing);
      await openPlaces(tester);
      expect(find.text('Choose places'), findsOneWidget);
      expect(placeTile(id).hitTestable(), findsOneWidget);
      expect(placeTile(other).hitTestable(), findsNothing);
      expect(addPlace, findsNothing);
      await tickPlaces(tester, [id]);
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 1 chosen', 'North pasture']);
      await _tapShown(tester, key('more-details'));
      expect(key('location-on-map'), findsNothing);
      await _save(tester);
      final entry = await only(tester);
      expect(entry.amount, isNull);
      expect(await map.linked(entry.id), {id});

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(placesRowTexts(tester), ['1 of 1 chosen', 'North pasture']);
    });

    testWidgets('S15-10: a where-only practice with none of its types on the '
        'map has the row too, once it has places', (tester) async {
      final practice = await ranch(tester, _hogs);
      final id = await box('Box 1');
      await map.uses.setPlaces(property.id, practice.practiceKey, [id]);
      await logWork(tester, practice);
      expect(find.text('Traps on the map'), findsOneWidget);
      expect(addPlace, findsNothing);
      await openPlaces(tester);
      await tickPlaces(tester, [id]);
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 1 chosen', 'Box 1']);
    });

    testWidgets('S15-10: "Use these" opens "Other food plots" when it ticks a '
        'place in it (D15-3)', (tester) async {
      final practice = await ranch(tester, _plots);
      final [_, _, east] = await plots(practice);
      final last = await map.app.logWork(
        propertyId: property.id,
        practice: practice,
        date: DateTime.utc(2026, 4, 20),
        amount: 1,
      );
      await map.links.setFeatures(last.id, {east});
      await logWork(tester, practice);
      await openPlaces(tester);
      await tester.tap(key('places-last-time-use'));
      await tester.pumpAndSettle();
      expect(placeTile(east).hitTestable(), findsOneWidget);
      expect([
        for (final box in tester.widgetList<Checkbox>(find.byType(Checkbox)))
          if (box.value ?? false) box,
      ], hasLength(1));
      await donePlaces(tester);
      expect(placesRowTexts(tester), ['1 of 3 chosen', 'East plot']);
    });

    testWidgets('S15-10: "Use these" opens "Other places" too, and keeps the '
        'other list closed (D15-3)', (tester) async {
      final practice = await ranch(tester, _plots);
      final [north, _, east] = await plots(practice);
      final gate = await map.add(
        property.id,
        'Gate 1',
        PointGeometry(gp(30.75, -98.67)),
        type: MapFeatureType.gate,
      );
      final last = await map.app.logWork(
        propertyId: property.id,
        practice: practice,
        date: DateTime.utc(2026, 4, 20),
        amount: 1,
      );
      await map.links.setFeatures(last.id, {north, gate.id});
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(placeTile(gate.id).hitTestable(), findsNothing);
      await tester.tap(key('places-last-time-use'));
      await tester.pumpAndSettle();
      expect(placeTile(gate.id).hitTestable(), findsOneWidget);
      expect(placeTile(east).hitTestable(), findsNothing);
    });

    testWidgets('S15-10: with places chosen only for another practice, the '
        'list and the amount are as with none', (tester) async {
      map = FeatureTestApp(moreDetailsOpen: false);
      property = await map.property('Home Ranch');
      final (_, added) = await map.app.addPlan(
        property.id,
        startYear: 2025,
        practices: [_plots, _burning],
      );
      await map.pump(tester);
      final [north, creek, _] = await plots(added.last);
      await logWork(tester, added.first);
      expect(placesRowTexts(tester), ['None of 3 chosen']);
      await openPlaces(tester);
      expect(find.text('For this practice'), findsNothing);
      expect(key('places-rest'), findsNothing);
      expect(
        tester.getTopLeft(placeTile(creek)).dy,
        lessThan(tester.getTopLeft(placeTile(north)).dy),
      );
      await tester.tap(key('places-all'));
      await tester.pumpAndSettle();
      await donePlaces(tester);
      expect(placesRowTexts(tester).first, '3 of 3 chosen');
      await _save(tester);
      final sum = [
        for (final size in [.001, .002, .003]) areaAcres(squareArea(size))!,
      ].reduce((a, b) => a + b);
      expect((await only(tester)).amount, (sum * 100).round() / 100);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('S12-2 (NFR-5): at 320 dp with 2.0x text, ${brightness.name}, '
        'the row, its links and the list fit, with 48 dp targets', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(tester.takeException(), isNull);
      }

      final practice = await ranch(tester, _boxes);
      final ids = await boxes(12);
      // S15-10: a few of them chosen for it, and the rest in the fold.
      await map.uses.setPlaces(property.id, practice.practiceKey, ids.take(3));
      await logged(
        tester,
        practice,
        january,
        amount: 1,
        places: ids.take(1),
        fromMap: true,
      );
      await logWork(tester, practice);
      await openPlaces(tester);
      expect(find.byType(PlacePickerScreen), findsOneWidget);
      expect(find.textContaining('counts once this year'), findsOneWidget);
      await check();
      await tester.tap(find.byKey(const ValueKey('places-all')));
      await tester.pumpAndSettle();
      final fold = find.byKey(const ValueKey('places-rest'));
      await tester.scrollUntilVisible(
        fold,
        100,
        scrollable: find.descendant(
          of: find.byType(PlacePickerScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await _tapShown(tester, fold);
      await check();
      await donePlaces(tester);
      await tester.ensureVisible(typeNumberLink);
      await tester.pumpAndSettle();
      await check();
      await typeANumber(tester);
      await tester.ensureVisible(useMapLink);
      await tester.pumpAndSettle();
      await check();
      semantics.dispose();
    });
  }
}
