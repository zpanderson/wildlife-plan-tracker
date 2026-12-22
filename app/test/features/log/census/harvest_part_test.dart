// S07-11: the harvest's part of the Log work form (harvest_part.dart, with
// entry_form_screen.dart's "More details" and "Take photo"): the five ways
// to `/log/new` with "Harvest records", the quick fields and four taps from
// Home, "More details" by the species' group and the sex, a hidden field
// kept, the measures written by key, the photo, "Log work here", the
// advice, the proposals of unplanned work and the species picker.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/log/census/harvest_part.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/discard_helpers.dart';
import '../../../support/feature_helpers.dart' show openMapTab;
import '../../../support/harvest_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart' show scheduleApp, pushTo;
import '../../../support/test_app.dart';

/// The Log work form with the harvest's part, for [description].
void expectHarvestFor(String description, {required String path}) {
  expect(appBarText('Log work'), findsOneWidget, reason: path);
  expect(
    find.descendant(
      of: find.byKey(const ValueKey('log-header')),
      matching: find.text(description),
    ),
    findsOneWidget,
    reason: path,
  );
  expect(harvestPart, findsOneWidget, reason: path);
  expect(censusRow, findsNothing, reason: path);
}

/// Two harvest practices on Dec 10, 2026: one scheduled this month
/// (Dec–Feb), one overdue (Sep–Oct).
Future<(TestApp, String, String, String)> harvestSchedule() async {
  final (app, property, practices) = await scheduleApp(
    practices: [
      censusPractice(
        'Harvest records',
        catalogKey: 'harvest_records',
        unit: PracticeUnit.head,
        window: TimingWindow(12, 2),
      ),
      censusPractice(
        'Early season harvest',
        catalogKey: 'harvest_records',
        unit: PracticeUnit.head,
        window: TimingWindow(9, 10),
      ),
    ],
  );
  return (app, property.id, practices[0].practiceKey, practices[1].practiceKey);
}

Finder get sheet => find.byType(FeatureSheet);

Finder sheetButton(String label) => find.descendant(
  of: sheet,
  matching: find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  ),
);

/// Opens [feature]'s sheet on the Map tab and taps "Log work here".
Future<void> logWorkHere(
  WidgetTester tester,
  HarvestRanch ranch,
  StoredMapFeature feature,
) async {
  await openMapTab(tester);
  ranch.map.surface.tapFeature(feature.id);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    sheetButton('Log work here'),
    100,
    scrollable: find
        .descendant(of: sheet, matching: find.byType(Scrollable))
        .first,
  );
  await tester.tap(sheetButton('Log work here'));
  await tester.pumpAndSettle();
}

/// The text "Location on map" shows.
Finder locationShows(String name) => find.descendant(
  of: find.byKey(const ValueKey('location-on-map')),
  matching: find.text(name),
);

/// The labels of the fields under "More details", top to bottom.
List<String> moreDetailsLabels(WidgetTester tester) {
  final fields = find.byKey(const ValueKey('census-more-details-fields'));
  final labels = <(double, String)>[];
  for (final element
      in find
          .descendant(of: fields, matching: find.byType(InputDecorator))
          .evaluate()) {
    final label = (element.widget as InputDecorator).decoration.labelText;
    if (label == null) continue;
    labels.add((tester.getTopLeft(find.byWidget(element.widget)).dy, label));
  }
  for (final key in [
    'harvest-age-class',
    'harvest-weight-kind',
    'harvest-lactating',
  ]) {
    final found = find.byKey(ValueKey(key));
    if (found.evaluate().isEmpty) continue;
    final title = find.descendant(of: found, matching: find.byType(Text)).first;
    labels.add((tester.getTopLeft(found).dy, tester.widget<Text>(title).data!));
  }
  labels.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final (_, label) in labels) label];
}

/// The antler fields' labels.
const antlerLabels = [
  'Antler points, left',
  'Antler points, right',
  'Inside spread (in)',
  'Main beam, left (in)',
  'Main beam, right (in)',
  'Base circumference, left (in)',
  'Base circumference, right (in)',
  'Gross score (in)',
];

/// Opens "Edit entry" for [entryId].
Future<void> editEntry(WidgetTester tester, String entryId) =>
    pushTo(tester, AppRoutes.editEntry(entryId));

void main() {
  group('S07-11 AC1: the five ways to /log/new open the harvest', () {
    testWidgets('S07-11 AC1: "Pick a practice" opens the harvest\'s form', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, _, _) = await harvestSchedule();
      await pumpCensusApp(tester, app);
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Harvest records').first);
      expectHarvestFor('Harvest records', path: 'Pick a practice');
    });

    testWidgets('S07-11 AC1: Home\'s "Scheduled in December" and "Overdue '
        'practices" rows (S08-10: one list) open the harvest\'s form', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, scheduled, overdue) = await harvestSchedule();
      await pumpCensusApp(tester, app);

      // S08-10 (2026-12-21): Home's one list; its row opens the form.
      await tapShown(tester, find.byKey(ValueKey('practice-$scheduled')));
      expectHarvestFor('Harvest records', path: 'Scheduled in');
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tapShown(tester, find.byKey(ValueKey('practice-$overdue')));
      expectHarvestFor('Early season harvest', path: 'Overdue practices');
    });

    testWidgets("S07-11 AC1: the Agenda's row opens the harvest's form", (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, propertyId, scheduled, _) = await harvestSchedule();
      await pumpCensusApp(tester, app);
      await pushTo(
        tester,
        AppRoutes.agenda(propertyId, (year: 2026, month: 12)),
      );
      await tapShown(tester, find.byKey(ValueKey('agenda-2026-12-$scheduled')));
      expectHarvestFor('Harvest records', path: 'Agenda');
    });

    testWidgets('S07-11 AC1: a chore notification\'s route as v0.6.0 wrote it '
        'opens the harvest\'s form', (tester) async {
      useTallScreen(tester);
      final (app, propertyId, scheduled, _) = await harvestSchedule();
      await pumpCensusApp(tester, app);
      // `chore_reminders.dart`'s route for a practice chore (S03-3).
      final route = Uri(
        path: '/log/new',
        queryParameters: {
          'propertyId': propertyId,
          'practiceKey': scheduled,
          'date': 'today',
        },
      ).toString();
      app.notifications.tap(
        notificationPayload(
          route: route,
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pumpAndSettle();
      expectHarvestFor('Harvest records', path: 'chore notification');
    });

    testWidgets('S07-11 AC1, AC7: the map sheet\'s "Log work here" on a stand '
        "opens the harvest's form with the stand as its location", (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await logWorkHere(tester, ranch, ranch.stand);
      expectHarvestFor('Harvest records', path: 'Log work here');
      await openMoreDetails(tester);
      expect(locationShows('Stand 3'), findsOneWidget);
    });

    testWidgets('S07-11 AC1: the row now offers "Harvest record", which adds '
        "the harvest's part", (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(ranch.practices[1].practiceKey),
      );
      await tapShown(tester, censusRow);
      expect(kindOption(CensusKind.harvest), findsOneWidget);
      await tester.tap(kindOption(CensusKind.harvest));
      await tester.pumpAndSettle();
      expect(harvestPart, findsOneWidget);
      expect(censusRow, findsNothing);
    });
  });

  group("S07-11 AC2: the harvest's quick fields", () {
    testWidgets('S07-11 AC2: "Species" (white-tailed deer with no harvest '
        'yet), "Buck" and "Doe", "Date" (today), a large "Take photo" and '
        '"Save", in that order', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));

      expect(speciesText(tester), 'White-tailed deer');
      expect(
        find.descendant(of: speciesField, matching: find.text('Species')),
        findsOneWidget,
      );
      expect(sexChipLabel(tester, HarvestSexes.male), 'Buck');
      expect(sexChipLabel(tester, HarvestSexes.female), 'Doe');
      for (final sex in HarvestSexes.all) {
        expect(tester.widget<ChoiceChip>(sexChip(sex)).selected, isFalse);
      }
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('date-Date')),
          matching: find.text('Nov 28, 2026'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: takePhotoButton, matching: find.text('Take photo')),
        findsOneWidget,
      );
      expect(tester.getSize(takePhotoButton).height, greaterThanOrEqualTo(72));
      expect(saveButton, findsOneWidget);
      final tops = [
        for (final finder in [
          speciesField,
          sexChip(HarvestSexes.male),
          find.byKey(const ValueKey('date-Date')),
          takePhotoButton,
          moreDetails,
        ])
          tester.getTopLeft(finder).dy,
      ];
      expect(tops, orderedEquals([...tops]..sort()));
      // "More details" starts closed.
      expect(harvestDetails, findsNothing);
    });

    testWidgets("S07-11 AC2: the species is the property's last harvest's, "
        "with that species' chips", (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.logHarvest(const HarvestFields(speciesKey: 'feral_hog'));
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      expect(speciesText(tester), 'Feral hog');
      expect(sexChipLabel(tester, HarvestSexes.male), 'Boar');
      expect(sexChipLabel(tester, HarvestSexes.female), 'Sow');
    });

    testWidgets('S07-11 AC2: with the plan\'s harvest practice, a record '
        'without a photo is four taps from Home: "Log work", the practice, '
        'the sex, "Save"', (tester) async {
      // A phone's screen, about 393 by 851 dp.
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);

      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harvest records').first);
      await tester.pumpAndSettle();
      await tester.tap(sexChip(HarvestSexes.male));
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(harvestPart, findsNothing);
      final entry = (await liveEntries(ranch.app)).single;
      expect(entry.practiceKey, ranch.harvest.practiceKey);
      expect(entry.activity, Activity.census);
      expect(entry.startDate, DateTime.utc(2026, 11, 28));
      // "Counts as": the number harvested, in head (S07-3 AC15).
      expect(entry.amount, 1);
      final record = await ranch.recordOf(entry.id);
      expect(record.speciesKey, 'white_tailed_deer');
      expect(record.sex, HarvestSexes.male);
      expect(record.quantity, 1);
      expect(record.measurements, '{}');
    });
  });

  group('S07-11 AC3: "More details"', () {
    testWidgets('S07-11 AC3: a buck shows the age, the weight, the antler '
        'fields, "Number harvested" (1), "Hunter" (the last harvest\'s), '
        '"Location on map", "Notes" and "Counts as", in that order; no '
        '"Lactating"', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.logHarvest(
        const HarvestFields(speciesKey: 'white_tailed_deer'),
        hunter: 'Ana',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, sexChip(HarvestSexes.male));
      await openMoreDetails(tester);

      expect(moreDetailsLabels(tester), [
        'Age (years)',
        'Age class',
        'Weight (lb)',
        'Weight type',
        ...antlerLabels,
        'Number harvested',
        'Hunter',
        'Location on map',
        'Notes',
        'Counts as',
        'Hours worked',
        'Cost',
      ]);
      expect(fieldText(tester, harvestField('harvest-quantity')), '1');
      expect(fieldText(tester, field('Hunter')), 'Ana');
      expect(fieldText(tester, field('Counts as')), '1');
      for (final (key, labels) in [
        ('harvest-age-class', ['Juvenile', 'Adult']),
        ('harvest-weight-kind', ['Field dressed', 'Live']),
      ]) {
        expect([
          for (final chip in tester.widgetList<ChoiceChip>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(ChoiceChip),
            ),
          ))
            (chip.label as Text).data,
        ], labels);
      }
    });

    testWidgets('S07-11 AC3: a doe shows "Lactating" ("Yes", "No") and no '
        'antler fields; a hog of either sex shows neither', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await openMoreDetails(tester);
      // No sex chosen: neither.
      expect(find.byKey(const ValueKey('harvest-lactating')), findsNothing);
      expect(measureField(HarvestMeasureKeys.pointsLeft), findsNothing);

      await tapShown(tester, sexChip(HarvestSexes.female));
      expect(find.byKey(const ValueKey('harvest-lactating')), findsOneWidget);
      expect(
        [
          for (final chip in tester.widgetList<ChoiceChip>(
            find.descendant(
              of: find.byKey(const ValueKey('harvest-lactating')),
              matching: find.byType(ChoiceChip),
            ),
          ))
            (chip.label as Text).data,
        ],
        ['Yes', 'No'],
      );
      for (final measure in HarvestMeasureKeys.all) {
        expect(measureField(measure), findsNothing);
      }

      await tapShown(tester, speciesField);
      await tester.tap(find.byKey(const ValueKey('species-pick-feral_hog')));
      await tester.pumpAndSettle();
      expect(speciesText(tester), 'Feral hog');
      for (final sex in HarvestSexes.all) {
        await tapShown(tester, sexChip(sex));
        expect(
          find.byKey(const ValueKey('harvest-lactating')),
          findsNothing,
          reason: sex,
        );
        expect(
          measureField(HarvestMeasureKeys.pointsLeft),
          findsNothing,
          reason: sex,
        );
      }
    });

    testWidgets('S07-11 AC3: each field is checked as typed, with "Fields and '
        'their rules"\' errors', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, sexChip(HarvestSexes.male));
      await openMoreDetails(tester);
      final cases = [
        ('harvest-age', '40', null),
        ('harvest-age', '40.5', 'Enter a number from 0 to 40'),
        ('harvest-age', '3.25', 'Use at most 1 decimal place'),
        ('harvest-weight', '0', 'Enter a weight greater than 0'),
        ('harvest-weight', '3,000', null),
        ('harvest-weight', '3000.5', 'Use 3,000 or less'),
        ('harvest-weight', '142.25', 'Use at most 1 decimal place'),
        ('harvest-quantity', '999', null),
        ('harvest-quantity', '0', 'Enter a whole number from 1 to 999'),
        ('harvest-quantity', '', 'Enter a whole number from 1 to 999'),
        ('harvest-quantity', '2.0', 'Enter a whole number from 1 to 999'),
        (
          'harvest-measure-points_left',
          '51',
          'Enter a whole number from 0 to 50',
        ),
        ('harvest-measure-points_right', '50', null),
        (
          'harvest-measure-points_right',
          '4.5',
          'Enter a whole number from 0 to 50',
        ),
        ('harvest-measure-inside_spread_in', '99.9', null),
        (
          'harvest-measure-inside_spread_in',
          '100',
          'Enter a number from 0 to 99.9',
        ),
        (
          'harvest-measure-base_left_in',
          '4.0625',
          'Use at most 3 decimal places',
        ),
        ('harvest-measure-gross_score_in', '500', null),
        (
          'harvest-measure-gross_score_in',
          '500.125',
          'Enter a number from 0 to 500',
        ),
        (
          'harvest-measure-gross_score_in',
          '142.6251',
          'Use at most 3 decimal places',
        ),
      ];
      for (final (key, text, error) in cases) {
        await typeInto(tester, harvestField(key), text);
        expect(
          fieldError(tester, harvestField(key)),
          error,
          reason: '$key $text',
        );
      }
      // Nothing is written while one shows.
      await tapSave(tester);
      expect(harvestPart, findsOneWidget);
      expect(await liveEntries(ranch.app), isEmpty);
    });

    testWidgets('S07-11 AC3: an error under a closed "More details" opens it '
        'on Save, and nothing is written', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await openMoreDetails(tester);
      await typeInto(tester, harvestField('harvest-weight'), '0');
      await tapShown(tester, moreDetails);
      expect(harvestDetails, findsNothing);

      await tapSave(tester);
      expect(harvestDetails, findsOneWidget);
      expect(
        fieldError(tester, harvestField('harvest-weight')),
        'Enter a weight greater than 0',
      );
      expect(await liveEntries(ranch.app), isEmpty);
    });

    testWidgets('S07-11 AC3: "Edit entry" opens "More details" when the record '
        'has a value there', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final bare = await ranch.logHarvest(
        const HarvestFields(speciesKey: 'white_tailed_deer'),
      );
      final aged = await ranch.logHarvest(
        const HarvestFields(speciesKey: 'white_tailed_deer', ageYears: 2.5),
      );
      await ranch.pump(tester);
      await editEntry(tester, bare.entry.id);
      expect(harvestDetails, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await editEntry(tester, aged.entry.id);
      expect(harvestDetails, findsOneWidget);
      expect(fieldText(tester, harvestField('harvest-age')), '2.5');
    });
  });

  group('S07-11 AC4: a field hidden by a change of species or sex', () {
    testWidgets("S07-11 AC4: a buck's antler data, hidden by \"Doe\", is kept "
        'and not written; it shows again with "Buck"', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final saved = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          measurements: {
            HarvestMeasureKeys.pointsLeft: 4,
            HarvestMeasureKeys.insideSpreadIn: 16.25,
          },
        ),
      );
      final before = await ranch.recordOf(saved.entry.id);
      await ranch.pump(tester);
      await editEntry(tester, saved.entry.id);
      await openMoreDetails(tester);
      expect(fieldText(tester, measureField('points_left')), '4');
      // Changed, then hidden: still not written.
      await typeInto(tester, measureField('points_left'), '6');

      await tapShown(tester, sexChip(HarvestSexes.female));
      expect(measureField('points_left'), findsNothing);
      await tapShown(tester, sexChip(HarvestSexes.male));
      expect(fieldText(tester, measureField('points_left')), '6');
      expect(fieldText(tester, measureField('inside_spread_in')), '16.25');
      await tapShown(tester, sexChip(HarvestSexes.female));

      await tapSave(tester);
      final after = await ranch.recordOf(saved.entry.id);
      expect(after.sex, HarvestSexes.female);
      expect(after.measurements, before.measurements);
    });

    testWidgets('S07-11 AC4: "Lactating", hidden by another species, is kept; '
        "a new record's hidden fields aren't written", (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final saved = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.female,
          lactating: true,
        ),
      );
      await ranch.pump(tester);
      await editEntry(tester, saved.entry.id);
      await openMoreDetails(tester);
      expect(
        tester
            .widget<ChoiceChip>(choiceChip('harvest-lactating-true'))
            .selected,
        isTrue,
      );
      await tapShown(tester, choiceChip('harvest-lactating-false'));
      await tapShown(tester, speciesField);
      await tester.tap(find.byKey(const ValueKey('species-pick-feral_hog')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('harvest-lactating')), findsNothing);
      await tapSave(tester);
      final after = await ranch.recordOf(saved.entry.id);
      expect(after.speciesKey, 'feral_hog');
      expect(after.lactating, 1);

      // A new buck with antler data typed, then made a doe: none written.
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, speciesField);
      await tester.tap(
        find.byKey(const ValueKey('species-pick-white_tailed_deer')),
      );
      await tester.pumpAndSettle();
      await tapShown(tester, sexChip(HarvestSexes.male));
      await openMoreDetails(tester);
      await typeInto(tester, measureField('points_left'), '4');
      await tapShown(tester, sexChip(HarvestSexes.female));
      await tapSave(tester);
      final added = (await liveEntries(ranch.app)).last;
      final record = await ranch.recordOf(added.id);
      expect(record.sex, HarvestSexes.female);
      expect(record.measurements, '{}');
      expect(record.lactating, isNull);
    });
  });

  group('S07-11 AC5: the measures written by key (D59)', () {
    testWidgets('S07-11 AC5: a Save that changes one measure and clears '
        'another writes the stored object with those keys changed; a key '
        "this build doesn't know is kept; every value a JSON number", (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final saved = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
        ),
      );
      // Another build's measures, as stored.
      await ranch.db.customStatement(
        'UPDATE harvest_records SET measurements = ? WHERE log_entry_id = ?',
        [
          '{"points_left":4,"inside_spread_in":16.25,"beard_length_in":10.5}',
          saved.entry.id,
        ],
      );
      await ranch.pump(tester);
      await editEntry(tester, saved.entry.id);
      await openMoreDetails(tester);
      await typeInto(tester, measureField('points_left'), '5');
      await typeInto(tester, measureField('inside_spread_in'), '');
      await typeInto(tester, measureField('gross_score_in'), '142.625');
      await tapSave(tester);

      final after = await ranch.recordOf(saved.entry.id);
      expect(
        after.measurements,
        '{"points_left":5,"beard_length_in":10.5,"gross_score_in":142.625}',
      );

      // The Entry screen shows the unknown key as stored.
      await pushTo(tester, AppRoutes.entry(saved.entry.id));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('entry-census')),
          matching: find.text('beard_length_in: 10.5'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S07-11 AC5: a Save with the measures as opened writes no '
        'measurements', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final saved = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          measurements: {HarvestMeasureKeys.insideSpreadIn: 16.0},
        ),
      );
      await ranch.db.customStatement(
        'UPDATE harvest_records SET measurements = ? WHERE log_entry_id = ?',
        ['{"inside_spread_in":16.0,"beard_length_in":10.5}', saved.entry.id],
      );
      final before = await ranch.recordOf(saved.entry.id);
      await ranch.pump(tester);
      await editEntry(tester, saved.entry.id);
      await openMoreDetails(tester);
      expect(fieldText(tester, measureField('inside_spread_in')), '16');
      await typeInto(tester, harvestField('harvest-age'), '2.5');
      await tapSave(tester);
      final after = await ranch.recordOf(saved.entry.id);
      expect(after.ageYears, 2.5);
      expect(after.measurements, before.measurements);
    });
  });

  group('S07-11 AC6: "Take photo"', () {
    testWidgets('S07-11 AC6: the camera opens at once; the photo is the '
        'entry\'s, saved with "Include in report" on', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      ranch.photos.cameraGives('IMG_0101.jpg');
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, sexChip(HarvestSexes.male));

      await tapShown(tester, takePhotoButton);
      // No "Add photos" sheet: the camera at once, through the photo path.
      expect(find.text('Choose from gallery'), findsNothing);
      expect(ranch.photos.source.cameraCalls, 1);
      expect(ranch.photos.intake.calls, hasLength(1));
      // The form shows it: "1 photo".
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('photo-count'))).data,
        '1 photo',
      );

      await tapSave(tester);
      final entry = (await liveEntries(ranch.app)).single;
      final photos = await ranch.photos.rowsOfEntry(entry.id);
      expect(photos, hasLength(1));
      expect(photos.single.includeInReport, isTrue);
      expect(photos.single.deletedAt, isNull);
    });
  });

  group('S07-11 AC7: "Log work here" on a stand, a feeder or a food plot', () {
    testWidgets('S07-11 AC7: the record\'s "Location on map" is the feature; '
        "a stand's sheet then lists it under \"Log entries\"", (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      for (final feature in [ranch.feeder, ranch.foodPlot, ranch.stand]) {
        await logWorkHere(tester, ranch, feature);
        expectHarvestFor('Harvest records', path: feature.info.name);
        await openMoreDetails(tester);
        expect(locationShows(feature.info.name), findsOneWidget);
        await tapShown(tester, sexChip(HarvestSexes.male));
        await tapSave(tester);
        final entry = (await liveEntries(ranch.app)).last;
        final links = await (ranch.db.select(
          ranch.db.entryFeatures,
        )..where((l) => l.logEntryId.equals(entry.id))).get();
        expect([for (final l in links) l.mapFeatureId], [feature.id]);
        // Back to the sheet the form was opened from.
        if (feature != ranch.stand) {
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();
        }
      }
      // The stand's sheet, still open: its record under "Log entries".
      expect(sheet, findsOneWidget);
      final line = find.descendant(
        of: sheet,
        matching: find.text('White-tailed deer · Buck'),
      );
      await tester.scrollUntilVisible(
        line,
        100,
        scrollable: find
            .descendant(of: sheet, matching: find.byType(Scrollable))
            .first,
      );
      expect(line, findsOneWidget);
    });
  });

  group('S07-11 AC9: the advice on the form', () {
    testWidgets('S07-11 AC9: a buck without its age, weight or antler data '
        'is advised; with them, not; a hog never', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, sexChip(HarvestSexes.male));
      expect(harvestAdvice, findsOneWidget);
      expect(
        find.descendant(
          of: harvestAdvice,
          matching: find.textContaining(
            'TPWD asks for the age, weight and antler data of every deer '
            'harvested.',
          ),
        ),
        findsOneWidget,
      );
      await openMoreDetails(tester);
      await typeInto(tester, harvestField('harvest-age'), '3.5');
      await typeInto(tester, harvestField('harvest-weight'), '142');
      expect(harvestAdvice, findsOneWidget);
      await typeInto(tester, measureField('points_left'), '4');
      expect(harvestAdvice, findsNothing);
      // Made a doe, it needs no antler data.
      await typeInto(tester, measureField('points_left'), '');
      expect(harvestAdvice, findsOneWidget);
      await tapShown(tester, sexChip(HarvestSexes.female));
      expect(harvestAdvice, findsNothing);
      // A hog: none, whatever is missing.
      await typeInto(tester, harvestField('harvest-age'), '');
      expect(harvestAdvice, findsOneWidget);
      await tapShown(tester, speciesField);
      await tester.tap(find.byKey(const ValueKey('species-pick-feral_hog')));
      await tester.pumpAndSettle();
      expect(harvestAdvice, findsNothing);
      // Advice never blocks Save.
      await tester.pageBack();
      await tester.pumpAndSettle();
    });

    testWidgets("S07-11 AC9: the advice doesn't stop a save", (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, sexChip(HarvestSexes.male));
      expect(harvestAdvice, findsOneWidget);
      await tapSave(tester);
      expect(harvestPart, findsNothing);
      expect(await liveEntries(ranch.app), hasLength(1));
    });
  });

  group('S07-11 AC10: unplanned work and "Counts as"', () {
    testWidgets('S07-11 AC10: unplanned census work saved as a harvest '
        'proposes "What was done" "Harvest record" when empty, and keeps '
        "the user's text", (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.harvest));
      await tester.pumpAndSettle();
      expect(fieldText(tester, field('What was done')), 'Harvest record');
      await tapSave(tester);
      final entry = (await liveEntries(ranch.app)).single;
      expect(entry.description, 'Harvest record');
      expect(entry.practiceKey, isNull);
      expect((await ranch.recordOf(entry.id)).speciesKey, 'white_tailed_deer');

      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await typeInto(tester, field('What was done'), 'Doe hunt');
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.harvest));
      await tester.pumpAndSettle();
      expect(fieldText(tester, field('What was done')), 'Doe hunt');
    });

    testWidgets('S07-11 AC10: "Counts as" is proposed as the number harvested '
        'for a practice counted in head, and follows it until the user types '
        'one', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await openMoreDetails(tester);
      expect(fieldText(tester, field('Counts as')), '1');
      await typeInto(tester, harvestField('harvest-quantity'), '12');
      expect(fieldText(tester, field('Counts as')), '12');
      await typeInto(tester, field('Counts as'), '3');
      await typeInto(tester, harvestField('harvest-quantity'), '4');
      expect(fieldText(tester, field('Counts as')), '3');
      await tapSave(tester);
      final entry = (await liveEntries(ranch.app)).single;
      expect(entry.amount, 3);
      expect((await ranch.recordOf(entry.id)).quantity, 4);
    });

    testWidgets('S07-11 AC10: a practice counted in each is proposed the '
        'number harvested; one in hours, nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make(
        practices: [
          censusPractice('Bird harvest', catalogKey: 'harvest_records'),
          ...harvestPractices().skip(1),
        ],
      );
      await ranch.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(ranch.practices[0].practiceKey),
      );
      await openMoreDetails(tester);
      expect(fieldText(tester, field('Counts as')), '1');
      await typeInto(tester, harvestField('harvest-quantity'), '12');
      expect(fieldText(tester, field('Counts as')), '12');
      await pageBackDiscarding(tester);

      await pushTo(
        tester,
        AppRoutes.logPractice(ranch.practices[2].practiceKey),
      );
      await openMoreDetails(tester);
      expect(fieldText(tester, field('Counts as')), '');
      await typeInto(tester, harvestField('harvest-quantity'), '12');
      expect(fieldText(tester, field('Counts as')), '');
    });

    testWidgets('S07-11 AC10: "Edit entry" proposes nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final saved = await ranch.logHarvest(
        const HarvestFields(speciesKey: 'mourning_dove', quantity: 2),
        amount: 2,
      );
      await ranch.pump(tester);
      await editEntry(tester, saved.entry.id);
      await openMoreDetails(tester);
      await typeInto(tester, harvestField('harvest-quantity'), '12');
      expect(fieldText(tester, field('Counts as')), '2');
    });
  });

  group('S07-11 AC11: "Species"', () {
    testWidgets('S07-11 AC11: it opens the species picker, and the species '
        'picked is saved', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, speciesField);
      expect(find.text('More species'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('species-more')));
      await tester.pumpAndSettle();
      // S07-30 AC2: under its group's heading, closed at first.
      await tapShown(
        tester,
        find.byKey(const ValueKey('species-more-group-deer')),
      );
      await tapShown(
        tester,
        find.byKey(const ValueKey('species-more-mule_deer')),
      );
      expect(speciesText(tester), 'Mule deer');
      await tapSave(tester);
      final entry = (await liveEntries(ranch.app)).single;
      expect((await ranch.recordOf(entry.id)).speciesKey, 'mule_deer');
    });

    testWidgets('S07-11 AC11: with no species, Save says "Choose a species" '
        'and writes nothing', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...censusOverrides(ranch.app),
            // Nothing proposed: no species.
            harvestProposalsProvider.overrideWith(
              (ref, key) => const AsyncData(HarvestProposals()),
            ),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      expect(speciesText(tester), '');
      await tapSave(tester);
      expect(
        find.descendant(
          of: speciesField,
          matching: find.text('Choose a species'),
        ),
        findsOneWidget,
      );
      expect(await liveEntries(ranch.app), isEmpty);

      await tapShown(tester, speciesField);
      await tester.tap(
        find.byKey(const ValueKey('species-pick-white_tailed_deer')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Choose a species'), findsNothing);
      await tapSave(tester);
      expect(await liveEntries(ranch.app), hasLength(1));
    });
  });

  group('S07-11: leaving the form (D42)', () {
    testWidgets('S07-11: a chosen sex is a change; the proposals are not', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      await ranch.logHarvest(
        const HarvestFields(speciesKey: 'feral_hog'),
        hunter: 'Ana',
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(harvestPart, findsNothing);

      await pushTo(tester, AppRoutes.logPractice(ranch.harvest.practiceKey));
      await tapShown(tester, sexChip(HarvestSexes.female));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
    });
  });
}
