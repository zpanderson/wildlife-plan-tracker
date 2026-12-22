// S07-7 AC10: the entry tile's census line (entry_tile.dart), in the
// Entries tab, Home's "Recent entries" and a map feature's "Log entries",
// each list's lines read from one query (census_providers.dart,
// year_providers.dart, feature_sheet.dart's rows). S07-10 AC6: a year of
// 500 observations. S07-9 AC13: the "In progress" chip of the count in
// progress on this phone.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_tile.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart' show CountRanch;
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart' show FeatureTestApp, gp, openMapTab;
import '../../support/home_helpers.dart' show navTab, useTallScreen;
import '../../support/tally_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';

/// Entry [entryId]'s tile's census line, or null with none.
String? censusLineOf(WidgetTester tester, String entryId) {
  final line = find.byKey(ValueKey('entry-census-$entryId'));
  if (line.evaluate().isEmpty) return null;
  return tester.widget<Text>(line.first).data;
}

/// Deer counted 14, 36, 22 and 18; two feral hogs; a coyote.
const ninetyDeer = {
  deerBucks: 14,
  deerDoes: 36,
  deerFawns: 22,
  deerUnknown: 18,
  hogsUnknown: 2,
  (speciesKey: 'coyote', classKey: 'unidentified'): 1,
};

/// A survey with [ninetyDeer], a survey with nothing counted, a harvest
/// record and a plain entry, logged on [property]'s plan.
Future<({String counted, String empty, String harvest, String plain})>
seedEntries(TestApp app, String propertyId, CensusService census) async {
  final counted = await logOtherSurvey(
    app,
    propertyId,
    date: DateTime.utc(2026, 8, 3),
    counts: ninetyDeer,
  );
  final empty = await logOtherSurvey(
    app,
    propertyId,
    date: DateTime.utc(2026, 8, 4),
  );
  app.now = app.now.add(const Duration(seconds: 1));
  final harvest = await census.add(
    EntryFields(
      propertyId: propertyId,
      activity: Activity.census,
      startDate: DateTime.utc(2026, 11, 14),
      description: 'Harvest record',
    ),
    const HarvestFields(
      speciesKey: 'white_tailed_deer',
      sex: HarvestSexes.male,
      ageYears: 3.5,
      weightLb: 142,
    ),
  );
  final plain = await app.logWork(
    propertyId: propertyId,
    activity: Activity.census,
    description: 'Counted turkeys',
    date: DateTime.utc(2026, 8, 5),
  );
  return (
    counted: counted.entry.id,
    empty: empty.entry.id,
    harvest: harvest.entry.id,
    plain: plain.id,
  );
}

const ninetyDeerLine =
    '90 white-tailed deer: 14 bucks, 36 does, 22 fawns, 18 unidentified; '
    '2 feral hogs; 1 coyote';

void main() {
  testWidgets('S07-7 AC10: the Entries tab\'s census tiles carry their census '
      'line, read from one query for the whole list; a plain entry has '
      'none', (tester) async {
    useTallScreen(tester);
    final (app, property, _) = await censusApp();
    final surveys = CountingSurveyRepository(app);
    final census = censusServiceWith(app, surveys);
    final ids = await seedEntries(app, property.id, census);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          censusServiceProvider.overrideWithValue(census),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(navTab('Entries'));
    await tester.pumpAndSettle();

    expect(censusLineOf(tester, ids.counted), ninetyDeerLine);
    expect(censusLineOf(tester, ids.empty), 'Nothing counted');
    expect(
      censusLineOf(tester, ids.harvest),
      'White-tailed deer · Buck · 3.5 years · 142 lb',
    );
    expect(censusLineOf(tester, ids.plain), isNull);
    // One query for the year's four census entries (the plain one may
    // gain a detail row), none per tile: Home's "Recent entries" and the
    // Entries tab show the same list.
    expect(surveys.watched, hasLength(1));
    expect(surveys.watched.single.toSet(), {
      ids.counted,
      ids.empty,
      ids.harvest,
      ids.plain,
    });
    expect(surveys.reads, 0);
  });

  testWidgets('S07-7 AC10: the line follows the counts as a line is added', (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, property, _) = await censusApp();
    final record = await logOtherSurvey(
      app,
      property.id,
      date: DateTime.utc(2026, 8, 3),
      counts: {deerDoes: 2},
    );
    await pumpCensusApp(tester, app);
    await tester.tap(navTab('Entries'));
    await tester.pumpAndSettle();
    expect(
      censusLineOf(tester, record.entry.id),
      '2 white-tailed deer: 2 does',
    );

    await settle(
      tester,
      censusServiceOf(app).addTap(record.detailId, deerBucks),
    );
    await tester.pumpAndSettle();
    expect(
      censusLineOf(tester, record.entry.id),
      '3 white-tailed deer: 1 buck, 2 does',
    );
  });

  testWidgets('S07-7 AC10: Home\'s "Recent entries" tiles carry the same '
      'lines', (tester) async {
    useTallScreen(tester);
    final (app, property, _) = await censusApp();
    final ids = await seedEntries(app, property.id, censusServiceOf(app));
    await pumpCensusApp(tester, app);

    expect(censusLineOf(tester, ids.counted), ninetyDeerLine);
    expect(censusLineOf(tester, ids.empty), 'Nothing counted');
    expect(
      censusLineOf(tester, ids.harvest),
      'White-tailed deer · Buck · 3.5 years · 142 lb',
    );
    expect(censusLineOf(tester, ids.plain), isNull);
  });

  testWidgets('S07-7 AC10: a map feature\'s "Log entries" tiles carry the '
      'line, from one query for the sheet\'s list', (tester) async {
    useTallScreen(tester);
    final map = FeatureTestApp();
    final property = await map.property('Home Ranch');
    await map.app.addPlan(
      property.id,
      practices: [censusPractice('Camera survey')],
    );
    final stand = await map.add(
      property.id,
      'Stand 3',
      PointGeometry(gp(30.75, -98.67)),
      activity: Activity.census,
    );
    final surveys = CountingSurveyRepository(map.app);
    final census = censusServiceWith(map.app, surveys);
    final first = await logOtherSurvey(
      map.app,
      property.id,
      date: DateTime.utc(2025, 8, 3),
      counts: {deerDoes: 4},
    );
    final second = await logOtherSurvey(
      map.app,
      property.id,
      date: DateTime.utc(2026, 8, 3),
      counts: ninetyDeer,
    );
    await map.links.setFeatures(first.entry.id, [stand.id]);
    await map.links.setFeatures(second.entry.id, [stand.id]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...map.app.overrides,
          ...mapOverrides(
            tiles: map.tiles,
            surface: map.surface,
            location: map.location,
          ),
          censusServiceProvider.overrideWithValue(census),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openMapTab(tester);
    surveys.watched.clear();
    map.surface.tapFeature(stand.id);
    await tester.pumpAndSettle();
    final tile = find.byKey(ValueKey('entry-census-${second.entry.id}'));
    await tester.scrollUntilVisible(
      tile,
      100,
      scrollable: find
          .descendant(
            of: find.byType(FeatureSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(censusLineOf(tester, second.entry.id), ninetyDeerLine);
    expect(censusLineOf(tester, first.entry.id), '4 white-tailed deer: 4 does');
    // The sheet's two entries, of two years, in one query.
    expect(surveys.watched, hasLength(1));
    expect(surveys.watched.single.toSet(), {first.entry.id, second.entry.id});
  });

  testWidgets('S07-10 AC6: a year of 500 observations: the Entries tab reads '
      "the tiles' lines with one query and builds within NFR-3's 1 s", (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, property, _) = await censusApp();
    final surveys = CountingSurveyRepository(app);
    final census = censusServiceWith(app, surveys);
    final ids = await logObservations(
      app,
      property.id,
      count: 500,
      census: census,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          censusServiceProvider.overrideWithValue(census),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    final clock = Stopwatch()..start();
    await tester.tap(navTab('Entries'));
    await tester.pumpAndSettle();
    clock.stop();

    // The newest observation's tile, with its line.
    expect(censusLineOf(tester, ids.first), observationTileLine);
    // One query for the year's 500 census entries, none per tile, shared
    // with Home's "Recent entries".
    expect(surveys.watched, hasLength(1));
    expect(surveys.watched.single.toSet(), ids.toSet());
    expect(surveys.reads, 0);
    // The list builds the tiles it shows, not 500.
    expect(
      find.byType(EntryTile, skipOffstage: false).evaluate().length,
      lessThan(100),
    );
    // No existing test of the Entries list has a time limit; NFR-3's home
    // screen limit (1 s with 5 years of data) stands in for it.
    expect(clock.elapsed, lessThan(const Duration(seconds: 1)));
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets(
    'S07-9 AC13: the count in progress carries the chip "In '
    'progress" on Entries and Home\'s "Recent entries"; other counts don\'t',
    (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final finished = await ranch.logCount(
        date: localDate(ranch.app.now),
        startMinute: 12 * 60,
        endMinute: 13 * 60,
      );
      final open = await ranch.logCount(
        date: localDate(ranch.app.now),
        startMinute: 13 * 60 + 30,
      );
      final running = await countInProgress(ranch);
      await ranch.pump(tester);
      expect(inProgressChip(running.entry.id), findsWidgets);
      expect(
        find.descendant(
          of: inProgressChip(running.entry.id).first,
          matching: find.text('In progress'),
        ),
        findsOneWidget,
      );
      expect(inProgressChip(open.entry.id), findsNothing);
      expect(inProgressChip(finished.entry.id), findsNothing);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(inProgressChip(running.entry.id), findsOneWidget);
      expect(inProgressChip(open.entry.id), findsNothing);
      expect(inProgressChip(finished.entry.id), findsNothing);
    },
  );
}
