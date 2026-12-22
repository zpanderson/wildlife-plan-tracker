// QA for a count's herd figures on its Entry screen
// (features/log/census/herd_figures_view.dart, with season_view.dart
// beside it), filed by unit (T1); helpers only from test/support/ (T2).
//
// QA Sprint 7 round 7 (2026-12-17), S07-12: AC2's last clause (analyst,
// 2026-12-16, readings 10 and 11): nothing shows while the season loads;
// when it can't be read, "The herd figures couldn't be loaded." and no
// season, the count's own part still there. AC3 and AC5: the season's
// provider isn't built on an observation's Entry screen, nor on a count's
// "Edit entry".
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/census_survey_repository.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/count_form_helpers.dart';
import '../../../support/home_helpers.dart' show useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo;

Finder get _herdBlock => find.byKey(const ValueKey('herd-figures'));
Finder get _seasonBlock => find.byKey(const ValueKey('season-figures'));

/// Census surveys whose census records by year are [years] (an error, or
/// a stream that never answers).
class _Years extends CountingSurveyRepository {
  _Years(super.app, this.years);

  final Stream<List<DatedCensusSummary>> Function() years;

  @override
  Stream<List<DatedCensusSummary>> watchSummariesInYears(
    String propertyId, {
    required int fromYear,
    required int toYear,
  }) => years();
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

/// A count of North Loop on Aug 12 with 30 deer, on [ranch].
Future<String> _count(CountRanch ranch) async => (await ranch.logCount(
  date: DateTime.utc(2026, 8, 12),
  featureIds: {ranch.northLoop.id},
  counts: {deerUnknown: 30},
)).entry.id;

/// Opens entry [entryId]'s Entry screen and scrolls to its census part.
Future<void> _openEntry(WidgetTester tester, String entryId) async {
  await pushTo(tester, AppRoutes.entry(entryId));
  await tester.scrollUntilVisible(
    find.byKey(const ValueKey('entry-census')),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

void main() {
  group("QA S07-12 AC2 (round 7): while the season loads, and when it can't "
      'be read', () {
    testWidgets("QA S07-12 AC2 (round 7): the year's records can't be read: "
        '"Herd figures" says "The herd figures couldn\'t be loaded.", no '
        "season shows, and the count's own part (its route and counts) "
        'stays', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final id = await _count(ranch);
      await ranch.pump(
        tester,
        extra: [
          censusServiceProvider.overrideWithValue(
            censusServiceWith(
              ranch.app,
              _Years(
                ranch.app,
                () => Stream.error(Exception('the records failed')),
              ),
            ),
          ),
        ],
      );
      await _openEntry(tester, id);
      await tester.scrollUntilVisible(
        _herdBlock,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: _herdBlock,
          matching: find.text("The herd figures couldn't be loaded."),
        ),
        findsOneWidget,
      );
      expect(find.text('Herd figures'), findsOneWidget);
      expect(_seasonBlock, findsNothing);
      expect(find.textContaining('2026 season'), findsNothing);
      expect(find.textContaining('North Loop · 7.70 miles'), findsWidgets);
      expect(find.textContaining('30 unidentified'), findsWidgets);
    });

    testWidgets('QA S07-12 AC2 (round 7): while the season loads (its '
        "records never answer), neither block shows, and the count's own "
        'part does', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final id = await _count(ranch);
      final never = StreamController<List<DatedCensusSummary>>();
      addTearDown(never.close);
      await ranch.pump(
        tester,
        extra: [
          censusServiceProvider.overrideWithValue(
            censusServiceWith(ranch.app, _Years(ranch.app, () => never.stream)),
          ),
        ],
      );
      await _openEntry(tester, id);
      expect(find.textContaining('North Loop · 7.70 miles'), findsWidgets);
      expect(find.textContaining('30 unidentified'), findsWidgets);
      expect(_herdBlock, findsNothing);
      expect(_seasonBlock, findsNothing);
      expect(find.text('Herd figures'), findsNothing);
      expect(find.text("The herd figures couldn't be loaded."), findsNothing);
    });
  });

  group("QA S07-12 AC3, AC5 (round 7): only a count's Entry screen builds "
      'the season', () {
    testWidgets("QA S07-12 AC3, AC5 (round 7): an observation's Entry screen "
        "and a count's \"Edit entry\" don't build the season's provider; "
        "the count's Entry screen does, for its year", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final count = await _count(ranch);
      final observation = (await logObservations(
        ranch.app,
        ranch.property.id,
        count: 1,
      )).single;
      final watch = _SeasonWatch();
      await tester.pumpWidget(
        ProviderScope(
          observers: [watch],
          overrides: ranch.overrides(),
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();

      await _openEntry(tester, observation);
      expect(_herdBlock, findsNothing);
      expect(watch.built, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await pushTo(tester, AppRoutes.editEntry(count));
      expect(countPart, findsOneWidget);
      expect(watch.built, isEmpty);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await _openEntry(tester, count);
      expect(watch.built, [(propertyId: ranch.property.id, year: 2026)]);
    });
  });

  group('QA Sprint 9 round 1 (2026-12-22)', () {
    for (final brightness in Brightness.values) {
      testWidgets('QA S09-6 E2: the herd table, this count beside its '
          'season, fits a 320 dp phone at 2.0x text with no overflow '
          '(${brightness.name})', (tester) async {
        tester.view.physicalSize = const Size(320 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final ranch = await CountRanch.make();
        final count = await ranch.logCount(
          date: DateTime.utc(2026, 8, 13),
          featureIds: {ranch.creekRoad.id},
          counts: {deerBucks: 4, deerDoes: 11, deerFawns: 6},
        );
        await ranch.pump(tester);
        await pushTo(tester, AppRoutes.entry(count.entry.id));
        final table = find.byKey(
          const ValueKey('herd-table-white_tailed_deer'),
        );
        await tester.scrollUntilVisible(
          table,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(table);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(320));
        for (final key in [
          'herd-bucks-to-does-white_tailed_deer',
          'season-bucks-to-does-white_tailed_deer',
        ]) {
          final cell = tester.getRect(find.byKey(ValueKey(key)));
          expect(cell.right, lessThanOrEqualTo(320), reason: key);
        }
      });
    }
  });
}
