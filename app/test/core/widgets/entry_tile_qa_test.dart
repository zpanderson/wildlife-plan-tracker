// QA for the entry tile (core/widgets/entry_tile.dart). Sprint 7 round 6,
// S07-9 AC13 with S07-11 AC8 as merged: in one list, the count in progress
// carries its chip with its census line, and a harvest record of the same
// night carries its harvest line and no chip.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart' show CountRanch;
import '../../support/home_helpers.dart' show navTab, useTallScreen;
import '../../support/tally_helpers.dart';
import '../../support/test_dates.dart';

/// The texts inside entry [entryId]'s tile.
List<String> _tileTexts(WidgetTester tester, String entryId) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(ValueKey('entry-$entryId')),
      matching: find.byType(Text),
    ),
  ))
    ?text.data,
];

void main() {
  testWidgets('QA S07-9 AC13, S07-11 AC8 (round 6): on Entries, the count in '
      'progress shows "In progress" and its counts; the harvest of the same '
      'night shows its line and no chip; both lines are their own', (
    tester,
  ) async {
    useTallScreen(tester);
    final ranch = await CountRanch.make();
    final today = localDate(ranch.app.now);
    final running = await countInProgress(
      ranch,
      featureIds: {ranch.northLoop.id},
      counts: {deerDoes: 3, hogsUnknown: 2},
    );
    ranch.app.now = ranch.app.now.add(const Duration(seconds: 1));
    final harvest = await censusServiceOf(ranch.app).add(
      EntryFields(
        propertyId: ranch.property.id,
        activity: Activity.census,
        startDate: today,
        description: 'Harvest record',
      ),
      const HarvestFields(
        speciesKey: 'white_tailed_deer',
        sex: HarvestSexes.male,
        ageYears: 3.5,
        weightLb: 142,
      ),
    );
    await ranch.pump(tester);
    await tester.tap(navTab('Entries'));
    await tester.pumpAndSettle();

    expect(inProgressChip(running.entry.id), findsOneWidget);
    expect(inProgressChip(harvest.entry.id), findsNothing);
    final count = _tileTexts(tester, running.entry.id);
    expect(count, contains('In progress'));
    expect(count, contains('3 white-tailed deer: 3 does; 2 feral hogs'));
    final harvested = _tileTexts(tester, harvest.entry.id);
    expect(
      harvested,
      contains('White-tailed deer · Buck · 3.5 years · 142 lb'),
    );
    expect(harvested, isNot(contains('In progress')));
    // The banner names the count, on Entries too.
    expect(
      bannerText(tester),
      'Count in progress · North Loop · started 2:00 PM',
    );
  });
}
