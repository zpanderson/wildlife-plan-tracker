// QA for the harvest record's part of the Log work form
// (features/log/census/harvest_part.dart), S07-11, round 6: AC12's dates
// either side of midnight on Dec 31 with the plan version that starts Jan
// 1; AC5's known key stored as something that isn't a number, kept until
// the field is typed in; AC9's advice with its source on the form and the
// Entry screen.
//
// Imports only `lib/`, packages and `test/support/` (T2).
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/census/herd_figures.dart'
    show censusYearOf;

import '../../../support/census_form_helpers.dart';
import '../../../support/harvest_helpers.dart';
import '../../../support/home_helpers.dart' show inRow, useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/source_links.dart';
import '../../../support/test_dates.dart';

/// A ranch whose plan has version 1 from 2026 (with a harvest of Nov 14,
/// 2026 under it) and version 2 from Jan 1, 2027, on a clock at [now]
/// (local time). Returns the ranch and the two versions' ids.
Future<(HarvestRanch, String, String)> _twoVersions(DateTime now) async {
  final ranch = await HarvestRanch.make(now: localMoment(2026, 11, 28));
  await ranch.logHarvest(
    const HarvestFields(speciesKey: 'white_tailed_deer'),
    date: DateTime.utc(2026, 11, 14),
    amount: 1,
  );
  final v1 = (await liveEntries(ranch.app)).single.planVersionId!;
  ranch.app.now = now;
  final draft = await ranch.app.plans.startEdit(ranch.property.id);
  final v2 = await ranch.app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2027, 1, 1),
    changeNote: 'New targets',
  );
  return (ranch, v1, v2.version.id);
}

/// "Log work", "Harvest records", "Doe", "Save" from Home.
Future<void> _logDoeFromHome(WidgetTester tester, HarvestRanch ranch) async {
  await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Harvest records').first);
  await tester.pumpAndSettle();
  await tapShown(tester, sexChip(HarvestSexes.female));
  await tapSave(tester);
}

void main() {
  group('QA S07-11 AC12 (round 6): either side of midnight on Dec 31', () {
    testWidgets('QA S07-11 AC12 (round 6): at 11:55 PM on Dec 31, 2026 '
        '(local), the harvest is dated Dec 31, 2026, under version 1, in '
        "2026's entries and season, not 2027's", (tester) async {
      useTallScreen(tester);
      final (ranch, v1, v2) = await _twoVersions(
        localMoment(2026, 12, 31, 23, 55),
      );
      await ranch.pump(tester);
      expect(inRow(ranch.harvest, find.text('1 of 10 head')), findsOneWidget);
      await _logDoeFromHome(tester, ranch);

      final entry = (await liveEntries(ranch.app)).last;
      expect(entry.startDate, DateTime.utc(2026, 12, 31));
      expect(entry.planVersionId, v1);
      expect(entry.planVersionId, isNot(v2));
      expect(censusYearOf(entry.startDate), 2026);
      expect(inRow(ranch.harvest, find.text('2 of 10 head')), findsOneWidget);
      final in2026 = await ranch.app.entries.getForYear(
        ranch.property.id,
        2026,
      );
      final in2027 = await ranch.app.entries.getForYear(
        ranch.property.id,
        2027,
      );
      expect([for (final e in in2026) e.id], contains(entry.id));
      expect([for (final e in in2027) e.id], isNot(contains(entry.id)));
    });

    testWidgets('QA S07-11 AC12 (round 6): at 12:05 AM on Jan 1, 2027 '
        '(local), the harvest is dated Jan 1, 2027, under version 2, and '
        "counts toward 2027's progress", (tester) async {
      useTallScreen(tester);
      final (ranch, v1, v2) = await _twoVersions(localMoment(2027, 1, 1, 0, 5));
      await ranch.pump(tester);
      expect(inRow(ranch.harvest, find.text('0 of 10 head')), findsOneWidget);
      await _logDoeFromHome(tester, ranch);

      final entry = (await liveEntries(ranch.app)).last;
      expect(entry.startDate, DateTime.utc(2027, 1, 1));
      expect(entry.planVersionId, v2);
      expect(entry.planVersionId, isNot(v1));
      expect(censusYearOf(entry.startDate), 2027);
      expect(inRow(ranch.harvest, find.text('1 of 10 head')), findsOneWidget);
      final in2027 = await ranch.app.entries.getForYear(
        ranch.property.id,
        2027,
      );
      expect([for (final e in in2027) e.id], [entry.id]);
    });
  });

  group('QA S07-11 AC5 (round 6): a known key stored as text', () {
    testWidgets('QA S07-11 AC5 (round 6): "inside_spread_in": "wide" is shown '
        'as stored, kept by a Save of another field, and replaced only when '
        'the field is typed in; points are written as JSON integers', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final saved = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
        ),
      );
      await ranch.db.customStatement(
        'UPDATE harvest_records SET measurements = ? WHERE log_entry_id = ?',
        ['{"inside_spread_in":"wide","beard_length_in":10.5}', saved.entry.id],
      );
      await ranch.pump(tester);
      await pushTo(tester, AppRoutes.entry(saved.entry.id));
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('entry-census')),
          matching: find.text('inside_spread_in: "wide"'),
        ),
        findsOneWidget,
      );

      await pushTo(tester, AppRoutes.editEntry(saved.entry.id));
      await openMoreDetails(tester);
      expect(fieldText(tester, measureField('inside_spread_in')), '');
      await typeInto(tester, harvestField('harvest-age'), '4.5');
      await typeInto(tester, measureField('points_left'), '4');
      await tapSave(tester);
      var record = await ranch.recordOf(saved.entry.id);
      expect(
        record.measurements,
        '{"inside_spread_in":"wide","beard_length_in":10.5,"points_left":4}',
      );
      expect(record.ageYears, 4.5);

      await pushTo(tester, AppRoutes.editEntry(saved.entry.id));
      await openMoreDetails(tester);
      await typeInto(tester, measureField('inside_spread_in'), '16.5');
      await tapSave(tester);
      record = await ranch.recordOf(saved.entry.id);
      expect(
        record.measurements,
        '{"inside_spread_in":16.5,"beard_length_in":10.5,"points_left":4}',
      );
    });
  });

  group('QA S07-11 AC9 (round 6): the advice and its source', () {
    testWidgets('QA S07-11 AC9 (round 6): the form and the Entry screen show '
        '"Source: Appendix A: Census …" with the advice; a buck with its '
        'age, weight and one antler measure has none', (tester) async {
      useTallScreen(tester);
      final ranch = await HarvestRanch.make();
      final bare = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
        ),
      );
      final full = await ranch.logHarvest(
        const HarvestFields(
          speciesKey: 'white_tailed_deer',
          sex: HarvestSexes.male,
          ageYears: 3.5,
          weightLb: 142,
          measurements: {HarvestMeasureKeys.grossScoreIn: 120},
        ),
      );
      await ranch.pump(tester);
      const text =
          'TPWD asks for the age, weight and antler data of every deer '
          'harvested.';
      final source = sourceLinkContaining('Source: Appendix A: Census');

      await pushTo(tester, AppRoutes.entry(bare.entry.id));
      expect(find.text(text), findsOneWidget);
      expect(source, findsOneWidget);
      await pushTo(tester, AppRoutes.editEntry(bare.entry.id));
      expect(harvestAdvice, findsOneWidget);
      expect(
        find.descendant(of: harvestAdvice, matching: source),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(tester, AppRoutes.entry(full.entry.id));
      expect(find.text(text), findsNothing);
      await pushTo(tester, AppRoutes.editEntry(full.entry.id));
      expect(harvestAdvice, findsNothing);
    });
  });
}
