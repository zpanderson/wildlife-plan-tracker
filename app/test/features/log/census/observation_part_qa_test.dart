// QA for an observation's part of the Log work form (features/log/census/
// observation_part.dart, with what entry_form_screen.dart gives it; S07-10
// AC2 to AC5), round 5: proposals after S07-8 and S07-10 were merged (a
// feeder chosen before the row adds the observation; "Log work here" on a
// feeder with "Counts as"), a known place cleared on "Edit entry", a stored
// word kept when a chip is tapped twice, the Entry screen's line for every
// place, and the form at 320 dp and 200% text.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart'
    show PlannedPractice;
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/discard_helpers.dart';
import '../../../support/feature_helpers.dart' show FeatureTestApp;
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;
import '../../../support/test_app.dart';

Finder get _part => find.byKey(const ValueKey('census-part-observation'));
Finder _chip(String word) => find.byKey(ValueKey('observed-from-$word'));

/// The word of the chip selected, or null.
String? _selected(WidgetTester tester) {
  final selected = [
    for (final word in ObservedFromWords.all)
      if (tester.widget<ChoiceChip>(_chip(word)).selected) word,
  ];
  expect(selected.length, lessThanOrEqualTo(1));
  return selected.isEmpty ? null : selected.single;
}

String _textOf(WidgetTester tester, String label) => tester
    .widget<EditableText>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .controller
    .text;

/// "Home Ranch" with "Incidental observations" (each) and "Camera survey"
/// (typed by hand), and a feeder "North feeder" on its map.
Future<(FeatureTestApp, String, List<PlannedPractice>, String)> _ranch() async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  final (_, practices) = await map.app.addPlan(
    property.id,
    practices: [
      censusPractice(
        'Incidental observations',
        catalogKey: 'incidental_observations',
      ),
      censusPractice('Camera survey'),
    ],
  );
  final feeder = await map.feeder(property.id, 'North feeder');
  return (map, property.id, practices, feeder.id);
}

/// Logs an observation from [observedFrom] under [practice].
Future<CensusRecord> _observe(
  TestApp app,
  String propertyId,
  PlannedPractice practice, {
  String? observedFrom,
  Map<CountKey, int> counts = const {},
}) {
  app.now = app.now.add(const Duration(seconds: 1));
  return censusServiceOf(app).add(
    EntryFields(
      propertyId: propertyId,
      practiceKey: practice.practiceKey,
      activity: Activity.census,
      startDate: DateTime.utc(2026, 8, 3),
      amount: 1,
      unit: PracticeUnit.each,
    ),
    SurveyFields(method: CensusMethods.incidental, observedFrom: observedFrom),
    counts: counts,
  );
}

void main() {
  group('QA S07-10 AC3, AC5 (round 5): proposals after the merge', () {
    testWidgets('QA S07-10 AC3, AC5 (round 5): unplanned census work with a '
        'feeder chosen in "Location on map" first: the row adds the '
        'observation, "Observed from" is proposed "Feeder" and "What was '
        'done" "Incidental observation", each once; Save writes both', (
      tester,
    ) async {
      useTallScreen(tester);
      final (map, _, _, feederId) = await _ranch();
      await pumpCensusApp(tester, map.app);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
      await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
      await tester.tap(find.byKey(ValueKey('picker-feature-$feederId')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tapShown(tester, censusRow);
      await tester.tap(kindOption(CensusKind.observation));
      await tester.pumpAndSettle();
      expect(_part, findsOneWidget);
      expect(_selected(tester), ObservedFromWords.feeder);
      expect(_textOf(tester, 'What was done'), 'Incidental observation');
      // Cleared by the user, not proposed again when the features change.
      await tapShown(tester, _chip(ObservedFromWords.feeder));
      expect(_selected(tester), isNull);
      await tapShown(tester, find.byKey(const ValueKey('location-on-map')));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(_selected(tester), isNull);
      await tapShown(tester, _chip(ObservedFromWords.vehicle));
      await tapSave(tester);
      final entry = (await liveEntries(map.app)).single;
      expect(entry.description, 'Incidental observation');
      final survey = (await surveysOf(map.app, entry.id)).single;
      expect(survey.method, CensusMethods.incidental);
      expect(survey.observedFrom, ObservedFromWords.vehicle);
      expect(await map.linked(entry.id), {feederId});
    });

    testWidgets('QA S07-10 AC3, AC5 (round 5): "Log work here" on a feeder '
        'proposes "Feeder" and "Counts as" 1; leaving asks nothing; Save '
        'writes the place, the amount and the link', (tester) async {
      useTallScreen(tester);
      final (map, _, practices, feederId) = await _ranch();
      await pumpCensusApp(tester, map.app);
      final route = AppRoutes.logPractice(
        practices[0].practiceKey,
        mapFeatureId: feederId,
      );
      await pushTo(tester, route);
      expect(_selected(tester), ObservedFromWords.feeder);
      await tapShown(tester, moreDetails);
      expect(_textOf(tester, 'Counts as'), '1');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);
      expect(_part, findsNothing);

      await pushTo(tester, route);
      await tapSave(tester);
      final entry = (await liveEntries(map.app)).single;
      expect(entry.amount, 1);
      expect(
        (await surveysOf(map.app, entry.id)).single.observedFrom,
        ObservedFromWords.feeder,
      );
      expect(await map.linked(entry.id), {feederId});
    });
  });

  group('QA S07-10 AC4 (round 5): "Observed from" on "Edit entry"', () {
    testWidgets('QA S07-10 AC4 (round 5): a known place cleared by tapping '
        'its chip is saved as not recorded, and the Entry screen then shows '
        'no line', (tester) async {
      useTallScreen(tester);
      final (map, propertyId, practices, _) = await _ranch();
      final record = await _observe(
        map.app,
        propertyId,
        practices[0],
        observedFrom: ObservedFromWords.foodPlot,
        counts: {deerDoes: 2},
      );
      await pumpCensusApp(tester, map.app);
      await pushTo(tester, AppRoutes.entry(record.entry.id));
      expect(find.text('Observed from: Food plot'), findsOneWidget);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      expect(_selected(tester), ObservedFromWords.foodPlot);
      await tapShown(tester, _chip(ObservedFromWords.foodPlot));
      expect(_selected(tester), isNull);
      await tapSave(tester);
      expect(
        (await surveysOf(map.app, record.entry.id)).single.observedFrom,
        isNull,
      );
      expect(find.textContaining('Observed from'), findsNothing);
      expect(find.text('White-tailed deer: 2 does (2)'), findsOneWidget);
    });

    testWidgets("QA S07-10 AC4 (round 5): a stored word this build doesn't "
        'know stays when a chip is tapped and tapped again (none selected), '
        'and leaving after that asks nothing', (tester) async {
      useTallScreen(tester);
      final (map, propertyId, practices, _) = await _ranch();
      final record = await _observe(
        map.app,
        propertyId,
        practices[0],
        observedFrom: 'treeStand',
      );
      final stored = (await surveysOf(map.app, record.entry.id)).single;
      await pumpCensusApp(tester, map.app);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tapShown(tester, _chip(ObservedFromWords.blind));
      await tapShown(tester, _chip(ObservedFromWords.blind));
      expect(_selected(tester), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsNothing);

      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await tapShown(tester, _chip(ObservedFromWords.blind));
      await tapShown(tester, _chip(ObservedFromWords.blind));
      await tester.enterText(field('Notes'), 'Seen at dusk');
      await tapSave(tester);
      final survey = (await surveysOf(map.app, record.entry.id)).single;
      expect(survey.observedFrom, 'treeStand');
      expect(survey.updatedAt, stored.updatedAt);
    });

    testWidgets("QA S07-10 AC4 (round 5): the Entry screen's line for each "
        'place, before the counts', (tester) async {
      useTallScreen(tester);
      final (map, propertyId, practices, _) = await _ranch();
      final labels = {
        ObservedFromWords.feeder: 'Feeder',
        ObservedFromWords.foodPlot: 'Food plot',
        ObservedFromWords.blind: 'Blind',
        ObservedFromWords.vehicle: 'Vehicle',
        ObservedFromWords.other: 'Other',
      };
      final records = {
        for (final word in labels.keys)
          word: await _observe(
            map.app,
            propertyId,
            practices[0],
            observedFrom: word,
            counts: {deerBucks: 1},
          ),
      };
      await pumpCensusApp(tester, map.app);
      for (final MapEntry(key: word, value: record) in records.entries) {
        await pushTo(tester, AppRoutes.entry(record.entry.id));
        final line = find.text('Observed from: ${labels[word]}');
        expect(line, findsOneWidget, reason: word);
        final counts = find.text('White-tailed deer: 1 buck (1)');
        expect(counts, findsOneWidget, reason: word);
        expect(
          tester.getTopLeft(line).dy,
          lessThan(tester.getTopLeft(counts).dy),
          reason: word,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  });

  group("QA S07-10 AC2 (round 5): the observation's form at 320 dp and 200% "
      'text', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S07-10 AC2 (round 5, ${brightness.name}): "Observed '
          'from" wraps its chips, none overflows or is cut, and each is at '
          'least 48 dp high', (tester) async {
        final (map, _, practices, _) = await _ranch();
        await useNarrowLargeText(tester, brightness);
        await pumpCensusApp(tester, map.app);
        await pushTo(tester, AppRoutes.logPractice(practices[0].practiceKey));
        expect(tester.takeException(), isNull);
        for (final word in ObservedFromWords.all) {
          await tester.ensureVisible(_chip(word));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(_chip(word)).height,
            greaterThanOrEqualTo(48),
            reason: word,
          );
          expect(
            tester.getTopRight(_chip(word)).dx,
            lessThanOrEqualTo(320),
            reason: word,
          );
        }
        expectNoClippedText(
          tester,
          find.byKey(const ValueKey('observed-from')),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
