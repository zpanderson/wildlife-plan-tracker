// QA: the box screen (box_check_screen.dart, box_card.dart) with what it
// joins: the round's Entry screen, Entries, the report, TPWD's form, the
// CSV and the map; and what the user typed on it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/data/place_writes.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/census/nest_box_check.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_shown.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_views.dart'
    show featureHistory;
import 'package:wildlife_plan_tracker/core/domain/report/csv_text.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/nest_box_columns.dart';
import 'package:wildlife_plan_tracker/core/domain/report/nest_box_section.dart';
import 'package:wildlife_plan_tracker/core/domain/report/year_report.dart';
import 'package:wildlife_plan_tracker/core/widgets/species_picker.dart';
import 'package:wildlife_plan_tracker/features/log/census/box_check_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entry_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/feature_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/nest_box_helpers.dart';
import '../../../support/system_bar_checks.dart' show GuardView;

final _today = DateTime.utc(2026, 11, 28);

Finder _field(String label) => find.descendant(
  of: key('box-number-$label'),
  matching: find.byType(TextField),
);

Future<void> _tapSave(WidgetTester tester) async {
  await tester.tap(saveBox);
  await tester.pumpAndSettle();
}

/// [year]'s report, as the Report screen has it now.
Future<YearReport> _report(
  WidgetTester tester,
  BoxRanch ranch,
  int year,
) async {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(WildlifePlanTrackerApp)),
  );
  final read = container.listen(
    yearReportProvider((propertyId: ranch.property.id, year: year)),
    (_, _) {},
  );
  for (var i = 0; i < 50 && !read.read().hasValue; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  final report = read.read().requireValue!;
  read.close();
  await tester.pumpAndSettle();
  return report;
}

String _form(YearReport report, String field) =>
    report.filledForm['pwd888.census.nongame.$field']!.value;

void main() {
  group('QA S17: from Log work to the report', () {
    testWidgets('QA S17-5, S17-6, S17-8: a round of an empty box, bluebird '
        'eggs and a skipped box reads the same on the Entry screen, in '
        'Entries, the report, the form and the CSV', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      await ranch.box('Box 1', target: bluebird);
      final two = await ranch.box('Box 2', target: bluebird);
      await ranch.box('Box 3', target: bluebird);
      await ranch.map.pump(tester);
      await pushTo(
        tester,
        AppRoutes.logPractice(ranch.nestBoxChecks.practiceKey, dateToday: true),
      );
      await tapShown(tester, checkBoxes);
      expect(boxShown(tester), 'Box 1, 1 of 3');
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      await tapShown(tester, status('eggs'));
      await tapShown(tester, speciesChip(bluebird));
      await tester.enterText(_field('Eggs'), '4');
      await _tapSave(tester);
      expect(boxShown(tester), 'Box 3, 3 of 3');
      await tester.tap(skipBox);
      await tester.pumpAndSettle();

      expect(find.byType(EntryScreen), findsOneWidget);
      const line = 'Nest box check · 2 boxes · 1 in use';
      expect(textAt(tester, 'nest-box-round-line'), line);
      expect(
        textAt(tester, 'nest-box-others'),
        '1 other box on the map is not checked.',
      );
      expect(
        textAt(tester, 'round-box-finding-$two'),
        'Eastern bluebird · 4 eggs',
      );
      expect(textAt(tester, 'nest-box-Boxes checked'), '2');
      expect(textAt(tester, 'nest-box-Boxes used'), '1');

      await goTo(tester, AppRoutes.home);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(find.textContaining(line), findsOneWidget);

      final report = await _report(tester, ranch, 2026);
      final section = report.nestBoxes!;
      expect(section.season.boxesChecked, 2);
      expect(section.season.boxesUsed, 1);
      expect(
        nestBoxRoundLines(
          section.rounds.single,
          section.speciesList,
        ).map((l) => l.text),
        ['Box 2: Eastern bluebird · 4 eggs', 'Empty: Box 1'],
      );
      expect(_form(report, 'species'), 'Eastern bluebird');
      expect(_form(report, 'method_dates'), 'Nest box checks: Nov 28');
      expect(
        [
          for (final row in exportedBoxChecks(report))
            (row.row.box.name, row.finding.status, row.finding.eggs),
        ],
        [('Box 1', 'empty', null), ('Box 2', 'eggs', 4)],
      );
      expect(
        csvBytes(nestBoxCheckColumns, exportedBoxChecks(report)),
        isNotEmpty,
      );
    });
  });

  group('QA S17: a saved round changed later', () {
    testWidgets('QA S17-1, S17-7, S17-8: moved to last year, a box taken out, '
        'deleted and undone: the last check, the season and the report '
        'follow', (tester) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final two = await ranch.box('Box 2');
      ranch.map.app.now = DateTime(2027, 1, 5, 9);
      final id = await ranch.round(
        DateTime.utc(2027, 1, 5),
        found: {one: emptyBox(), two: nestOf(bluebird, eggs: 4)},
      );
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.entry(id));
      expect(find.text('2027 season'), findsOneWidget);

      // The date moves on the form.
      await pushTo(tester, AppRoutes.editEntry(id));
      await tapShown(tester, find.widgetWithText(TextFormField, 'Date'));
      await enterPickerDate(tester, DateTime(2026, 12, 20));
      await tapSave(tester);
      expect(find.text('2026 season'), findsOneWidget);
      expect(textAt(tester, 'nest-box-Checks'), '2');
      expect((await _report(tester, ranch, 2027)).nestBoxes, isNull);
      var report = await _report(tester, ranch, 2026);
      expect(report.nestBoxes!.season.checks, 2);

      // Box 2 leaves the round, and its eggs with it.
      await ranch.map.links.setFeatures(id, [one]);
      await tester.pumpAndSettle();
      expect(textAt(tester, 'nest-box-Checks'), '1');
      expect(textAt(tester, 'nest-box-Boxes used'), '0');
      report = await _report(tester, ranch, 2026);
      expect(exportedBoxChecks(report).single.row.box.name, 'Box 1');
      await ranch.map.links.setFeatures(id, [one, two]);

      final deletion = await ranch.entries.softDelete(id);
      await tester.pumpAndSettle();
      expect((await _report(tester, ranch, 2026)).nestBoxes, isNull);
      expect(await ranch.checks.getForProperty(ranch.property.id), isEmpty);
      await ranch.entries.restore(deletion!);
      await tester.pumpAndSettle();
      report = await _report(tester, ranch, 2026);
      expect(report.nestBoxes!.season.nesting.eggs, 4);

      await goTo(tester, AppRoutes.home);
      await openMapTab(tester);
      ranch.map.surface.tapFeature(two);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Last check Dec 20, 2026: Eastern bluebird'),
        findsOneWidget,
      );
    });
  });

  group('QA S17-6: what was typed on a box', () {
    /// A new round on [view], on Box 1's card.
    Future<(BoxRanch, String, String)> open(
      WidgetTester tester,
      GuardView view,
    ) async {
      await view.apply(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final id = await ranch.round(_today);
      await ranch.map.pump(tester);
      await pushTo(tester, AppRoutes.checkBoxes(id));
      return (ranch, id, one);
    }

    Finder list() => find
        .descendant(of: find.byType(Form), matching: find.byType(Scrollable))
        .first;

    for (final view in const [
      GuardView.phone,
      GuardView('360 x 640, 1.0x text, keyboard up', keyboard: 280),
      GuardView.narrowLargeText,
    ]) {
      testWidgets(
        'QA S17-6 (D17-2): ${view.label}: a note with nothing chosen: Save '
        'says what is missing',
        (tester) async {
          final (ranch, id, _) = await open(tester, view);
          await tester.scrollUntilVisible(
            key('box-note'),
            80,
            scrollable: list(),
          );
          await tester.enterText(key('box-note'), 'Door is loose');
          await tester.pumpAndSettle();
          await tester.drag(list(), const Offset(0, -3000));
          await tester.pumpAndSettle();
          await _tapSave(tester);
          expect(tester.takeException(), isNull);
          expect(await ranch.found(id), isEmpty);
          expect(
            find.text("Choose what's in the box, or skip it."),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'QA S17-6 (D17-1): ${view.label}: eggs typed as 2.5, then a note: '
        'Save is stopped, the number is not dropped',
        (tester) async {
          final (ranch, id, _) = await open(tester, view);
          await tester.scrollUntilVisible(
            status('eggs'),
            80,
            scrollable: list(),
          );
          await tester.tap(status('eggs'));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            _field('Eggs'),
            80,
            scrollable: list(),
          );
          await tester.enterText(_field('Eggs'), '2.5');
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            key('box-action-removedNest'),
            80,
            scrollable: list(),
          );
          await tester.drag(list(), const Offset(0, -100));
          await tester.pumpAndSettle();
          await tester.tap(key('box-action-removedNest'));
          await tester.pumpAndSettle();
          expect(chosen(tester, key('box-action-removedNest')), isTrue);
          await tester.scrollUntilVisible(
            key('box-note'),
            80,
            scrollable: list(),
          );
          await tester.enterText(
            key('box-note'),
            'Door is loose. Wasps under the roof.\nPole leans to the east.',
          );
          await tester.pumpAndSettle();
          await tester.drag(list(), const Offset(0, -3000));
          await tester.pumpAndSettle();
          await _tapSave(tester);
          expect(tester.takeException(), isNull);
          expect([
            for (final finding in (await ranch.found(id)).values)
              (finding.status, finding.eggs),
          ], isEmpty);
          expect(find.byType(BoxCheckScreen), findsOneWidget);
        },
      );
    }

    testWidgets('QA S17-6: a species added from "Other" keeps what was typed '
        'and is chosen', (tester) async {
      final (ranch, id, one) = await open(tester, GuardView.phone);
      await tester.tap(status('eggs'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(_field('Eggs'), 80, scrollable: list());
      await tester.enterText(_field('Eggs'), '3');
      await tapShown(tester, speciesChip('other'));
      await tester.scrollUntilVisible(
        key('species-add'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(SpeciesPicker),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tapShown(tester, key('species-add'));
      await tester.enterText(key('species-box-name'), 'Brown bark bird');
      await tapShown(tester, key('species-box-save'));
      expect(find.byType(BoxCheckScreen), findsOneWidget);
      await _tapSave(tester);
      final finding = (await ranch.found(id))[one]!;
      expect((finding.status, finding.eggs), (BoxStatuses.eggs, 3));
      expect(find.textContaining('Brown bark bird'), findsWidgets);
    });

    testWidgets('QA S17-6: turning the phone keeps every tap and text', (
      tester,
    ) async {
      final (ranch, id, one) = await open(tester, GuardView.phone);
      await tester.tap(status('eggs'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(_field('Eggs'), 80, scrollable: list());
      await tester.enterText(_field('Eggs'), '3');
      final size = tester.view.physicalSize;
      tester.view.physicalSize = Size(size.height, size.width);
      await tester.pumpAndSettle();
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      await _tapSave(tester);
      final finding = (await ranch.found(id))[one]!;
      expect((finding.status, finding.eggs), (BoxStatuses.eggs, 3));
    });
  });

  group('QA S17-6, S17-7: "Check this box"', () {
    testWidgets('QA S17-6: with the map on an earlier year it still checks '
        'today\'s box, and a box no longer there has no button', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await BoxRanch.make();
      final one = await ranch.box('Box 1');
      final gone = await ranch.box('Box 2');
      final box = (await ranch.map.features.getFeature(gone))!.info;
      await ranch.map.features.places.notThereFrom(
        gone,
        ShownDates.of(featureHistory(box).today!),
        date: DateTime.utc(2026, 5, 1),
        view: MapShown.today,
      );
      await ranch.round(
        DateTime.utc(2025, 4, 10),
        found: {one: nestOf(bluebird, eggs: 4)},
      );
      await MapFilterStore(
        LocalSettingsRepository(ranch.db, clock: ranch.map.app.clock),
      ).save(ranch.property.id, MapFilter(year: 2025));
      await ranch.map.pump(tester);
      await openMapTab(tester);
      ranch.map.surface.tapFeature(one);
      await tester.pumpAndSettle();
      expect(find.textContaining('Last check Apr 10'), findsOneWidget);
      await tapShown(tester, key('feature-sheet-check-box'));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(await liveEntries(ranch.map.app), hasLength(1));
      await tapShown(tester, key('feature-sheet-check-box'));
      await tapShown(tester, status('empty'));
      await _tapSave(tester);
      final added = (await liveEntries(ranch.map.app)).last;
      expect(added.startDate, _today);
      expect((await ranch.found(added.id)).keys, [one]);

      await tester.pageBack();
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(FeatureSheet))).pop();
      await tester.pumpAndSettle();
      ranch.map.surface.tapFeature(gone);
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
      expect(key('feature-sheet-check-box'), findsNothing);
    });
  });
}
