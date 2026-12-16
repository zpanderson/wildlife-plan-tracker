// S07-9 AC11, AC14 (O82): the banner of a count in progress
// (core/widgets/count_banner.dart) on Home and Entries, over
// `countInProgressProvider`; a stale `census.activeRun` cleared, and the
// tally never opened by itself.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/features/home/home_screen.dart';
import 'package:wildlife_plan_tracker/features/log/entries_screen.dart';

import '../../support/census_form_helpers.dart';
import '../../support/count_form_helpers.dart';
import '../../support/home_helpers.dart' show navTab, useTallScreen;
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/tally_helpers.dart';
import '../../support/test_dates.dart';

/// The banner shown inside [screen]'s Scaffold.
Finder bannerIn(Type screen) =>
    find.descendant(of: find.byType(screen), matching: countBanner);

void main() {
  group('S07-9 AC11: the banner on Home and Entries', () {
    testWidgets('S07-9 AC11: Home and Entries show "Count in progress · North '
        'Loop · started 9:42 PM" with "Continue", which opens the tally', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await countInProgress(
        ranch,
        startMinute: 21 * 60 + 42,
        featureIds: {ranch.northLoop.id},
      );
      await ranch.pump(tester);
      expect(bannerIn(HomeScreen), findsOneWidget);
      expect(
        bannerText(tester),
        'Count in progress · North Loop · started 9:42 PM',
      );
      expect(
        find.descendant(of: countBanner, matching: find.text('Continue')),
        findsOneWidget,
      );
      // At the top of the tab.
      expect(
        tester.getTopLeft(countBanner).dy,
        lessThan(tester.getTopLeft(find.text('Spotlight counts').first).dy),
      );

      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(bannerIn(EntriesScreen), findsOneWidget);
      expect(
        bannerText(tester),
        'Count in progress · North Loop · started 9:42 PM',
      );
      await tapAndSettle(tester, bannerContinue);
      expect(tally, findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntriesScreen), findsOneWidget);
    });

    testWidgets('S07-9 AC11: it leaves out the route when there is none, and '
        "names the start's date when it isn't today", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await countInProgress(
        ranch,
        date: localDateAfter(ranch.app.now, -1),
        startMinute: 22 * 60 + 40,
      );
      await ranch.pump(tester);
      expect(
        bannerText(tester),
        'Count in progress · started Nov 27, 10:40 PM',
      );
    });

    testWidgets('S07-9 AC11: it names the property when it isn\'t the current '
        'one', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await countInProgress(
        ranch,
        startMinute: 21 * 60 + 42,
        featureIds: {ranch.northLoop.id},
      );
      final other = await ranch.app.addProperty('Hilltop Ranch');
      await ranch.app.setLastProperty(other.id);
      await ranch.pump(tester);
      expect(find.text('Hilltop Ranch'), findsWidgets);
      expect(
        bannerText(tester),
        'Count in progress · Home Ranch · North Loop · started 9:42 PM',
      );
      await tapAndSettle(tester, bannerContinue);
      expect(tally, findsOneWidget);
    });

    testWidgets('S07-9 AC11: with no count in progress it isn\'t there', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.logCount(date: localDate(ranch.app.now), startMinute: 840);
      await ranch.pump(tester);
      expect(countBanner, findsNothing);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(countBanner, findsNothing);
    });

    testWidgets('S07-9 AC11: it sits in the tab\'s own Scaffold beside "Log '
        'work", so a message of that tab still shows', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await countInProgress(ranch);
      await ranch.pump(tester);
      final scaffold = find.ancestor(
        of: countBanner,
        matching: find.byType(Scaffold),
      );
      expect(
        find.descendant(
          of: scaffold.first,
          matching: find.widgetWithText(FloatingActionButton, 'Log work'),
        ),
        findsOneWidget,
      );
      // "Entry saved" from Home's "Log work".
      await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
      await tester.pumpAndSettle();
      await tapShown(tester, find.text('Camera survey').first);
      await tapSave(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Entry saved'), findsOneWidget);
      expect(countBanner, findsOneWidget);
    });
  });

  group('S07-9 AC14: a value that names nothing in progress', () {
    testWidgets('S07-9 AC14: census.activeRun naming a count since deleted is '
        'cleared, and the banner, the chip and "Continue counting" go', (
      tester,
    ) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await countInProgress(ranch);
      await ranch.pump(tester);
      await tester.tap(navTab('Entries'));
      await tester.pumpAndSettle();
      expect(countBanner, findsOneWidget);
      expect(inProgressChip(record.entry.id), findsOneWidget);
      await tapAndSettle(
        tester,
        find.byKey(ValueKey('entry-${record.entry.id}')),
      );
      expect(continueCountingButton, findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('Delete entry'));
      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Delete'));
      expect(await activeRun(ranch.app), isNull);
      expect(countBanner, findsNothing);
      // "Undo" brings the count back, but not as the count in progress.
      await tapAndSettle(tester, find.widgetWithText(SnackBarAction, 'Undo'));
      expect(await liveEntries(ranch.app), hasLength(1));
      expect(countBanner, findsNothing);
      expect(inProgressChip(record.entry.id), findsNothing);
      await tapAndSettle(
        tester,
        find.byKey(ValueKey('entry-${record.entry.id}')),
      );
      expect(continueCountingButton, findsNothing);
    });

    testWidgets('S07-9 AC14: a count finished in its form (an end time saved) '
        'is no longer in progress', (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      final record = await countInProgress(ranch);
      await ranch.pump(tester);
      expect(countBanner, findsOneWidget);
      await pushTo(tester, AppRoutes.editEntry(record.entry.id));
      await pickTime(tester, endTimeField, 15, 30);
      await tapSave(tester);
      expect(await activeRun(ranch.app), isNull);
      expect(countBanner, findsNothing);
    });

    testWidgets('S07-9 AC14: a value naming nothing live is cleared; the app '
        "doesn't open the tally by itself when it starts", (tester) async {
      useTallScreen(tester);
      final ranch = await CountRanch.make();
      await ranch.app.settings.setValue(
        SettingKeys.censusActiveRun,
        'not-an-entry',
      );
      await ranch.pump(tester);
      expect(countBanner, findsNothing);
      expect(await activeRun(ranch.app), isNull);

      final record = await countInProgress(ranch);
      await tester.pumpWidget(const SizedBox());
      await ranch.pump(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(tally, findsNothing);
      expect(countBanner, findsOneWidget);
      expect(await activeRun(ranch.app), record.entry.id);
    });
  });
}
