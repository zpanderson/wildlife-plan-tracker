// S07-12: the season's herd figures on a spotlight count's Entry screen
// (season_view.dart), under the count's own: the heading for the calendar
// year of the count's date, each deer species' pooled figures, the ratios
// with daylight observations, last year's line, TPWD's note and the
// season's advice (AC2), with design 6.3's examples on screen (AC4).
// S09-6 (2026-12-21; ux-review.md E2): the figures sit in one small
// table, a cell holding the value alone; no visible acres is a dash
// (said once at the top of the count's part), and the route line drops
// "· No visible acres".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/census_helpers.dart' show buck;
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo;
import '../../../support/species_helpers.dart'
    show expectNoClippedText, useNarrowLargeText;
import '../../../support/test_dates.dart' show localMoment;

Finder get seasonBlock => find.byKey(const ValueKey('season-figures'));
Finder get seasonAdvice => find.byKey(const ValueKey('season-advice'));

/// The text of the line keyed [key], scrolled into view first.
Future<String> seasonText(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  return tester.widget<Text>(finder).data!;
}

/// Opens entry [entryId]'s Entry screen and scrolls to the season.
Future<void> openSeason(WidgetTester tester, String entryId) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.scrollUntilVisible(
    seasonBlock,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

/// The season's advice texts, in order.
List<String> adviceTexts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: seasonAdvice, matching: find.byType(Text)),
  ))
    ?text.data,
];

const _deer = 'white_tailed_deer';
const _note =
    "TPWD: spotlight counts aren't a reliable way to estimate deer density on "
    'small acreages.';
const _methods =
    'For deer, TPWD asks for spotlight counts, daylight or incidental '
    'observations, and harvest data together.';

void main() {
  group("S07-12 AC2: the season's block", () {
    testWidgets('S07-12 AC2: "2026 season · 3 counts · 23.10 miles", the '
        'pooled figures (Examples B and C) with the note, and the advice: '
        '72 identified, the methods', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final ids = <String>[];
      for (final (date, counts) in [
        (
          DateTime.utc(2026, 8, 12),
          {deerBucks: 5, deerDoes: 12, deerFawns: 8, deerUnknown: 3},
        ),
        (
          DateTime.utc(2026, 8, 26),
          {deerBucks: 5, deerDoes: 14, deerFawns: 8, deerUnknown: 8},
        ),
        (
          DateTime.utc(2026, 9, 9),
          {deerBucks: 4, deerDoes: 10, deerFawns: 6, deerUnknown: 7},
        ),
      ]) {
        ids.add(
          (await ranch.logCount(
            date: date,
            featureIds: {ranch.northLoop.id},
            counts: counts,
          )).entry.id,
        );
      }
      await ranch.pump(tester);
      await openSeason(tester, ids[1]);

      expect(
        await seasonText(tester, 'season-heading'),
        '2026 season · 3 counts · 23.10 miles',
      );
      expect(
        // S09-6 (2026-12-21): the season's figures are a column of the
        // herd table, under the species' one heading.
        await seasonText(tester, 'herd-species-$_deer'),
        'White-tailed deer',
      );
      expect(await seasonText(tester, 'season-acres-per-deer-$_deer'), '14.00');
      // TPWD's note, once beside the table (the count's or the season's).
      expect(find.text(_note), findsOneWidget);
      // S09-6, QA round 1 (2026-12-22): the ratio alone, the counts
      // on a smaller line under it.
      expect(
        await seasonText(tester, 'season-bucks-to-does-$_deer'),
        '1 : 2.57',
      );
      expect(
        await seasonText(tester, 'season-bucks-to-does-counts-$_deer'),
        '14 bucks, 36 does',
      );
      expect(await seasonText(tester, 'season-fawns-per-doe-$_deer'), '0.61');
      // No observations, no last year.
      expect(
        find.byKey(const ValueKey('season-daylight-$_deer')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('season-last-year-$_deer')),
        findsNothing,
      );
      // The count's own figure is its own: 420 / 35.
      expect(await seasonText(tester, 'herd-acres-per-deer-$_deer'), '12.00');
      await tester.scrollUntilVisible(
        seasonAdvice,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        adviceTexts(tester),
        containsAllInOrder(<String>[
          '72 white-tailed deer identified. TPWD recommends at least 100 for '
              'the ratios.',
          _methods,
        ]),
      );
      expect(
        find.descendant(
          of: seasonAdvice,
          matching: find.textContaining('of 3 counts'),
        ),
        findsNothing,
      );
    });

    testWidgets('S07-12 AC2: "With daylight observations: …" when the year '
        "has observations, last year's line when it had counts, and the "
        'methods complete with a harvest', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final count = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerBucks: 14, deerDoes: 36, deerFawns: 22, deerUnknown: 18},
      );
      await ranch.logCount(
        date: DateTime.utc(2025, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerBucks: 5, deerDoes: 14, deerFawns: 8, deerUnknown: 3},
      );
      await ranch.logCount(
        date: DateTime.utc(2025, 9, 1),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 26},
      );
      await logObservations(ranch.app, ranch.property.id, count: 1);
      ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
      await censusServiceOf(ranch.app).add(
        EntryFields(
          propertyId: ranch.property.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 14),
          description: 'Harvest record',
        ),
        buck,
      );
      await ranch.pump(tester);
      await openSeason(tester, count.entry.id);

      expect(
        await seasonText(tester, 'season-heading'),
        '2026 season · 1 count · 7.70 miles',
      );
      expect(
        await seasonText(tester, 'season-daylight-$_deer'),
        'With daylight observations: bucks to does 1 : 2.56; 0.61 fawns per '
        'doe',
      );
      expect(
        await seasonText(tester, 'season-last-year-$_deer'),
        '2025 season · 2 counts: 15.00 acres per deer; bucks to does 1 : '
        '2.80; 0.57 fawns per doe',
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('season-last-year-note-$_deer')),
          matching: find.text(_note),
        ),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        seasonAdvice,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      // 72 + 10 identified with the observation; all three methods.
      expect(
        adviceTexts(tester),
        containsAllInOrder(<String>[
          '1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
              'miles, each year.',
          '82 white-tailed deer identified. TPWD recommends at least 100 for '
              'the ratios.',
        ]),
      );
      expect(adviceTexts(tester), isNot(contains(_methods)));
    });

    testWidgets('S07-12 AC2: two counts of one route on one date: the season '
        "names them on a third count's screen; on theirs, only the count's "
        'own part does', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final first = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 20},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 22},
      );
      final third = await ranch.logCount(
        date: DateTime.utc(2026, 8, 20),
        featureIds: {ranch.creekRoad.id},
        counts: {deerUnknown: 4},
      );
      await ranch.pump(tester);
      const twice =
          'Two counts of North Loop on Aug 12. If they are one count, delete '
          'one: each adds its acres.';

      await openSeason(tester, third.entry.id);
      await tester.scrollUntilVisible(
        seasonAdvice,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(adviceTexts(tester), contains(twice));
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openSeason(tester, first.entry.id);
      await tester.scrollUntilVisible(
        seasonAdvice,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(adviceTexts(tester), isNot(contains(twice)));
      expect(find.text(twice), findsOneWidget);
    });
  });

  group("S07-12 AC4: design 6.3's examples on screen", () {
    testWidgets('S07-12 AC4: a year with counts on two routes, one without '
        'acres (Example E): "Acres per deer: 14.00 (from 1 of 2 counts)", '
        'the ratios over both, "2 of 3 counts"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final north = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 30},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 26),
        featureIds: {ranch.creekRoad.id},
        counts: {deerBucks: 4, deerDoes: 10, deerUnknown: 11},
      );
      await ranch.pump(tester);
      await openSeason(tester, north.entry.id);
      expect(
        await seasonText(tester, 'season-heading'),
        '2026 season · 2 counts · 11.80 miles',
      );
      expect(
        await seasonText(tester, 'season-acres-per-deer-$_deer'),
        '14.00 (from 1 of 2 counts)',
      );
      // S09-6, QA round 1 (2026-12-22): the ratio alone, the counts
      // on a smaller line under it.
      expect(
        await seasonText(tester, 'season-bucks-to-does-$_deer'),
        '1 : 2.50',
      );
      expect(
        await seasonText(tester, 'season-bucks-to-does-counts-$_deer'),
        '4 bucks, 10 does',
      );
      await tester.scrollUntilVisible(
        seasonAdvice,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        adviceTexts(tester).first,
        '2 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
        'miles, each year.',
      );
    });

    testWidgets('S07-12 AC4: one count (Example H): the season is that '
        'count; a count with no route: "2026 season · 1 count", "Acres per '
        'deer: No route"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final only = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 28},
      );
      await ranch.pump(tester);
      await openSeason(tester, only.entry.id);
      expect(
        await seasonText(tester, 'season-heading'),
        '2026 season · 1 count · 7.70 miles',
      );
      expect(await seasonText(tester, 'season-acres-per-deer-$_deer'), '15.00');
      expect(await seasonText(tester, 'herd-acres-per-deer-$_deer'), '15.00');
      await tester.scrollUntilVisible(
        seasonAdvice,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        adviceTexts(tester).first,
        '1 of 3 counts. TPWD: a minimum of three counts, or 15 surveyed '
        'miles, each year.',
      );
    });

    testWidgets('S07-12 AC4: a count with no route: its season has no miles '
        'and no acres per deer', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final none = await ranch.logCount(
        date: DateTime.utc(2026, 11, 22),
        counts: {deerBucks: 2, deerDoes: 3},
      );
      await ranch.pump(tester);
      await openSeason(tester, none.entry.id);
      expect(
        await seasonText(tester, 'season-heading'),
        '2026 season · 1 count',
      );
      expect(
        await seasonText(tester, 'season-acres-per-deer-$_deer'),
        'No route',
      );
      expect(find.byKey(const ValueKey('season-note-$_deer')), findsNothing);
      // S09-6, QA round 1 (2026-12-22): the ratio alone, the counts
      // on a smaller line under it.
      expect(
        await seasonText(tester, 'season-bucks-to-does-$_deer'),
        '1 : 1.50',
      );
      expect(
        await seasonText(tester, 'season-bucks-to-does-counts-$_deer'),
        '2 bucks, 3 does',
      );
    });

    testWidgets('S07-12 AC4: a count that crosses midnight stays on the '
        'night it started: 11:40 PM on Dec 31 to 12:50 AM is in its year\'s '
        'season', (tester) async {
      useTallScreen(tester);
      // Today is Jan 2, 2027 in every zone (3 PM local time).
      final ranch = await CountRanch.make(now: localMoment(2027, 1, 2));
      final night = await ranch.logCount(
        date: DateTime.utc(2026, 12, 31),
        featureIds: {ranch.northLoop.id},
        startMinute: 23 * 60 + 40,
        endMinute: 50,
        counts: {deerUnknown: 20},
      );
      await ranch.logCount(
        date: DateTime.utc(2027, 1, 1),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 10},
      );
      await ranch.pump(tester);
      await openSeason(tester, night.entry.id);
      expect(
        await seasonText(tester, 'count-view-time'),
        '11:40 PM to 12:50 AM (1 h 10 min)',
      );
      expect(
        await seasonText(tester, 'season-heading'),
        '2026 season · 1 count · 7.70 miles',
      );
      expect(await seasonText(tester, 'season-acres-per-deer-$_deer'), '21.00');
    });
  });

  group('S07-12: the herd figures at 320 dp and 200% text', () {
    for (final brightness in Brightness.values) {
      testWidgets('S07-12 AC1, AC2 (${brightness.name}): the blocks wrap: '
          'nothing overflows and no text is cut', (tester) async {
        final ranch = await CountRanch.make();
        final count = await ranch.logCount(
          date: DateTime.utc(2026, 8, 12),
          featureIds: {ranch.northLoop.id},
          counts: {deerBucks: 14, deerDoes: 36, deerFawns: 22, deerUnknown: 18},
        );
        await ranch.logCount(
          date: DateTime.utc(2025, 8, 12),
          featureIds: {ranch.northLoop.id},
          counts: {deerBucks: 5, deerDoes: 14, deerFawns: 8},
        );
        await logObservations(ranch.app, ranch.property.id, count: 1);
        await useNarrowLargeText(tester, brightness);
        await ranch.pump(tester);
        await pushTo(tester, AppRoutes.entry(count.entry.id));
        await tester.scrollUntilVisible(
          seasonAdvice,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final block in [
          find.byKey(const ValueKey('herd-figures')),
          seasonBlock,
        ]) {
          await tester.ensureVisible(block);
          await tester.pumpAndSettle();
          expectNoClippedText(tester, block);
          expect(tester.getSize(block).width, lessThanOrEqualTo(320));
        }
      });
    }
  });
}
