// S07-12: a spotlight count's own herd figures on its Entry screen
// (herd_figures_view.dart): the route, its miles and visible acres, where
// the acres come from, and each deer species' three figures with their
// reasons when absent (AC1, AC4); none on another kind's Entry screen
// (AC5); the season follows the count's date (AC6); only a count's Entry
// screen builds the season's provider (AC3).
// S09-6 (2026-12-21; ux-review.md E2): the figures sit in one small
// table, a cell holding the value alone; no visible acres is a dash
// (said once at the top of the count's part), and the route line drops
// "· No visible acres".
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/route_visibility_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/census_helpers.dart' show buck;
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo, routerOf;

/// The herd figures' block, and the season's.
Finder get herdBlock => find.byKey(const ValueKey('herd-figures'));
Finder get seasonBlock => find.byKey(const ValueKey('season-figures'));

/// The text of the line keyed [key], scrolled into view first.
Future<String> herdText(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  return tester.widget<Text>(finder).data!;
}

/// Opens entry [entryId]'s Entry screen and scrolls to its herd figures.
Future<void> openCount(WidgetTester tester, String entryId) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.scrollUntilVisible(
    herdBlock,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

const _deer = 'white_tailed_deer';
const _note =
    "TPWD: spotlight counts aren't a reliable way to estimate deer density on "
    'small acreages.';

void main() {
  group("S07-12 AC1: a count's own herd figures", () {
    testWidgets('S07-12 AC1: under its counts, "Herd figures": the route '
        'with its miles and visible acres, where they come from, and the '
        'three figures with TPWD\'s note beside acres per deer', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerBucks: 5, deerDoes: 12, deerFawns: 8, deerUnknown: 3},
      );
      await ranch.pump(tester);
      await openCount(tester, record.entry.id);

      expect(
        find.descendant(of: herdBlock, matching: find.text('Herd figures')),
        findsOneWidget,
      );
      expect(
        await herdText(tester, 'herd-route'),
        'North Loop · 7.70 miles · 420.00 visible acres',
      );
      expect(
        await herdText(tester, 'herd-acres-source'),
        'Entered, in effect from the beginning',
      );
      expect(
        await herdText(tester, 'herd-species-$_deer'),
        'White-tailed deer',
      );
      expect(await herdText(tester, 'herd-acres-per-deer-$_deer'), '15.00');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('herd-note-$_deer')),
          matching: find.text(_note),
        ),
        findsOneWidget,
      );
      // S09-6, QA round 1 (2026-12-22): the ratio alone, the counts
      // on a smaller line under it.
      expect(await herdText(tester, 'herd-bucks-to-does-$_deer'), '1 : 2.40');
      expect(
        await herdText(tester, 'herd-bucks-to-does-counts-$_deer'),
        '5 bucks, 12 does',
      );
      expect(await herdText(tester, 'herd-fawns-per-doe-$_deer'), '0.67');
      // Under the counts: the block follows the count's last line.
      expect(
        tester.getTopLeft(herdBlock).dy,
        greaterThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('entry-census-line-0')))
              .dy,
        ),
      );
    });

    testWidgets('S07-12 AC1: acres from readings read "From 78 visibility '
        'readings, measured Jul 20, 2026"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await RouteVisibilityRepository(
        ranch.db,
        clock: ranch.app.clock,
        currentUserId: () async => 'local:test-user',
      ).add(
        propertyId: ranch.property.id,
        featureId: ranch.creekRoad.id,
        fields: MeasurementFields(
          effectiveFrom: DateTime.utc(2026, 7, 20),
          routeMiles: 7.7,
          readings: [
            for (var i = 0; i < 77; i++) (left: 30, right: 31),
            (left: 23, right: 24),
          ],
        ),
      );
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.creekRoad.id},
        counts: {deerUnknown: 10},
      );
      await ranch.pump(tester);
      await openCount(tester, record.entry.id);
      expect(
        await herdText(tester, 'herd-route'),
        'Creek Road · 7.70 miles · 170.30 visible acres',
      );
      expect(
        await herdText(tester, 'herd-acres-source'),
        'From 78 visibility readings, measured Jul 20, 2026',
      );
      expect(await herdText(tester, 'herd-acres-per-deer-$_deer'), '17.03');
    });

    testWidgets('S07-12 AC1: each deer species counted, most first, and no '
        'hog; with no deer counted, the main species', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      const axisDoes = (speciesKey: 'axis_deer', classKey: 'adultFemale');
      final both = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 4, axisDoes: 6, hogsUnknown: 20},
      );
      final hogs = await ranch.logCount(
        date: DateTime.utc(2026, 8, 13),
        featureIds: {ranch.northLoop.id},
        counts: {hogsUnknown: 3},
      );
      await ranch.pump(tester);
      await openCount(tester, both.entry.id);
      final axis = await herdText(tester, 'herd-species-axis_deer');
      final white = await herdText(tester, 'herd-species-$_deer');
      expect([axis, white], ['Axis deer', 'White-tailed deer']);
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('herd-species-axis_deer')))
            .dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('herd-species-$_deer')))
              .dy,
        ),
      );
      expect(await herdText(tester, 'herd-acres-per-deer-axis_deer'), '70.00');
      expect(
        find.byKey(const ValueKey('herd-species-feral_hog')),
        findsNothing,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openCount(tester, hogs.entry.id);
      expect(
        await herdText(tester, 'herd-species-$_deer'),
        'White-tailed deer',
      );
      expect(
        await herdText(tester, 'herd-acres-per-deer-$_deer'),
        'No deer counted',
      );
      expect(find.byKey(const ValueKey('herd-note-$_deer')), findsNothing);
    });
  });

  group('S07-12 AC4: a count with no route, without acres, with no does', () {
    testWidgets('S07-12 AC4: no route reads "No route" twice; a route without '
        'a measurement "No visible acres for this route"; Example G "3 '
        'bucks, 0 does" and "No does identified"', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final none = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        counts: {deerBucks: 3, deerFawns: 2},
      );
      final creek = await ranch.logCount(
        date: DateTime.utc(2026, 8, 13),
        featureIds: {ranch.creekRoad.id},
        counts: {deerUnknown: 5},
      );
      await ranch.pump(tester);

      await openCount(tester, none.entry.id);
      expect(await herdText(tester, 'herd-route'), 'No route');
      expect(find.byKey(const ValueKey('herd-acres-source')), findsNothing);
      expect(await herdText(tester, 'herd-acres-per-deer-$_deer'), 'No route');
      expect(find.byKey(const ValueKey('herd-note-$_deer')), findsNothing);
      expect(
        await herdText(tester, 'herd-bucks-to-does-$_deer'),
        '3 bucks, 0 does',
      );
      expect(
        await herdText(tester, 'herd-fawns-per-doe-$_deer'),
        'No does identified',
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openCount(tester, creek.entry.id);
      expect(await herdText(tester, 'herd-route'), 'Creek Road · 4.10 miles');
      expect(await herdText(tester, 'herd-acres-per-deer-$_deer'), '—');
    });
  });

  group('S07-12 AC5: no herd figures on another kind', () {
    testWidgets("S07-12 AC5: an observation's, another survey's and a "
        "harvest's Entry screens show no herd figures", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      // A count, so the season has a run to show.
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 5},
      );
      final observation = (await logObservations(
        ranch.app,
        ranch.property.id,
        count: 1,
      )).single;
      final survey = await logOtherSurvey(
        ranch.app,
        ranch.property.id,
        practice: ranch.camera,
        date: DateTime.utc(2026, 8, 3),
        name: 'Camera survey',
        counts: {deerBucks: 2},
      );
      ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
      final harvest = await censusServiceOf(ranch.app).add(
        EntryFields(
          propertyId: ranch.property.id,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 14),
          description: 'Harvest record',
        ),
        buck,
      );
      await ranch.pump(tester);
      for (final id in [observation, survey.entry.id, harvest.entry.id]) {
        await pushTo(tester, AppRoutes.entry(id));
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('entry-census')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(herdBlock, findsNothing, reason: id);
        expect(seasonBlock, findsNothing, reason: id);
        expect(find.text('Herd figures'), findsNothing, reason: id);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  });

  group("S07-12 AC6: the season follows the count's date", () {
    testWidgets("S07-12 AC6: a count's date changed to another year: its "
        "Entry screen's season is the new year's", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final moved = await ranch.logCount(
        date: DateTime.utc(2026, 8, 12),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 30},
      );
      await ranch.logCount(
        date: DateTime.utc(2026, 8, 26),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 30},
      );
      await ranch.logCount(
        date: DateTime.utc(2025, 9, 1),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 20},
      );
      await ranch.pump(tester);
      await openCount(tester, moved.entry.id);
      expect(
        await herdText(tester, 'season-heading'),
        '2026 season · 2 counts · 15.40 miles',
      );

      final row = await ranch.app.entries.getEntry(moved.entry.id);
      await tester.runAsync(
        () => ranch.app.entries.update(
          moved.entry.id,
          EntryFields(
            propertyId: row!.propertyId,
            practiceKey: row.practiceKey,
            activity: Activity.census,
            startDate: DateTime.utc(2025, 8, 12),
            amount: row.amount,
            unit: row.unit,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        await herdText(tester, 'season-heading'),
        '2025 season · 2 counts · 15.40 miles',
      );
      expect(await herdText(tester, 'season-acres-per-deer-$_deer'), '16.80');
    });
  });

  group('S07-12 AC3: only a count\'s Entry screen reads the season', () {
    testWidgets('S07-12 AC3: Home and Entries, with a count among their '
        "entries, don't build the season's provider; the count's Entry "
        'screen does', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await ranch.logCount(
        date: DateTime.utc(2026, 11, 20),
        featureIds: {ranch.northLoop.id},
        counts: {deerUnknown: 30},
      );
      final watch = _SeasonWatch();
      await tester.pumpWidget(
        ProviderScope(
          observers: [watch],
          overrides: ranch.overrides(),
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      // Home's recent entries show the count's tile.
      expect(find.textContaining('30 white-tailed deer'), findsWidgets);
      expect(watch.built, isEmpty);

      routerOf(tester).go(AppRoutes.entries);
      await tester.pumpAndSettle();
      expect(find.textContaining('30 white-tailed deer'), findsWidgets);
      expect(watch.built, isEmpty);

      await openCount(tester, record.entry.id);
      expect(watch.built, [(propertyId: ranch.property.id, year: 2026)]);
    });
  });

  group('S09-6: a calmer count Entry screen (E2)', () {
    testWidgets('S09-6 E2: a route without acres says so once, at the top '
        'of the count\'s part, with "Add visible acres"; the herd figures '
        'are one table, this count beside its season', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final creek = await ranch.logCount(
        date: DateTime.utc(2026, 8, 13),
        featureIds: {ranch.creekRoad.id},
        counts: {deerBucks: 4, deerDoes: 11, deerFawns: 6},
      );
      await ranch.pump(tester);
      await openCount(tester, creek.entry.id);

      final top = find.byKey(const ValueKey('count-view-acres'));
      expect(top, findsOneWidget);
      expect(
        find.descendant(
          of: top,
          matching: find.byKey(const ValueKey('count-add-visible-acres')),
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(top).dy,
        lessThan(
          tester
              .getTopLeft(find.byKey(const ValueKey('entry-census-line-0')))
              .dy,
        ),
      );
      expect(find.textContaining('No visible acres'), findsNothing);
      expect(
        find.text("Acres per deer needs the route's visible acres."),
        findsOneWidget,
      );

      final table = find.byKey(const ValueKey('herd-table-$_deer'));
      expect(table, findsOneWidget);
      expect(
        find.descendant(of: table, matching: find.text('This count')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: table, matching: find.text('2026 season')),
        findsOneWidget,
      );
      for (final id in ['acres-per-deer', 'bucks-to-does', 'fawns-per-doe']) {
        for (final column in ['herd', 'season']) {
          expect(
            find.descendant(
              of: table,
              matching: find.byKey(ValueKey('$column-$id-$_deer')),
            ),
            findsOneWidget,
            reason: '$column $id',
          );
        }
      }
      expect(await herdText(tester, 'herd-acres-per-deer-$_deer'), '—');
      expect(await herdText(tester, 'herd-fawns-per-doe-$_deer'), '0.55');
      // QA round 1 (2026-12-22): the ratio alone, the counts under it; the
      // season the column is for above the table, and the block below it
      // named "Season notes".
      expect(await herdText(tester, 'herd-bucks-to-does-$_deer'), '1 : 2.75');
      expect(
        await herdText(tester, 'herd-bucks-to-does-counts-$_deer'),
        '4 bucks, 11 does',
      );
      final seasonLine = find.byKey(const ValueKey('season-heading'));
      expect(
        find.descendant(of: herdBlock, matching: seasonLine),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(seasonLine).dy,
        lessThan(tester.getTopLeft(table).dy),
      );
      expect(await herdText(tester, 'season-notes-heading'), 'Season notes');
    });
  });
}

/// Records each family argument of [censusSeasonProvider] built.
final class _SeasonWatch extends ProviderObserver {
  final built = <Object?>[];

  @override
  void didAddProvider(ProviderObserverContext context, Object? value) {
    if (context.provider.from == censusSeasonProvider) {
      built.add(context.provider.argument);
    }
  }
}
