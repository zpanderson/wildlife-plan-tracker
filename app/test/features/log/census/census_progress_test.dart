// S07-7 AC12: census entries count as any entry (LOG-5, LOG-7, LOG-8,
// PLN-11): practice progress, the 3 of 7, "Late", "Unplanned" and the
// advice on a year the plan doesn't cover, with census entries saved
// through CensusService and through the census form.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';

import '../../../support/census_form_helpers.dart';
import '../../../support/home_helpers.dart'
    show inRow, navTab, threeOfSevenCard, useTallScreen;
import '../../../support/schedule_helpers.dart' show pushTo;

/// The 3-of-7 card's state for [activity].
Finder activityState(Activity activity) =>
    find.byKey(ValueKey('activity-state-${activity.name}'));

/// The chips of entry [entryId]'s tile.
Finder chipOf(String entryId, String label) => find.descendant(
  of: find.byKey(ValueKey('entry-$entryId')),
  matching: find.text(label),
);

void main() {
  testWidgets('S07-7 AC12: "Spotlight counts, 3 each" reads "2 of 3 each" '
      'after two runs and Done after three, the third saved by the census '
      'form', (tester) async {
    useTallScreen(tester);
    final (app, property, practices) = await censusApp();
    final spotlight = practices[0];
    for (final day in [3, 17]) {
      await logOtherSurvey(
        app,
        property.id,
        practice: spotlight,
        date: DateTime.utc(2026, 8, day),
        amount: 1,
      );
    }
    await pumpCensusApp(tester, app, parts: spotlightOpensOtherSurvey);
    expect(inRow(spotlight, find.text('2 of 3 each')), findsOneWidget);

    await pushTo(tester, AppRoutes.logPractice(spotlight.practiceKey));
    await tapSave(tester);
    final third = (await liveEntries(app)).last;
    expect(third.amount, 1);
    expect(await surveysOf(app, third.id), hasLength(1));
    expect(inRow(spotlight, find.text('3 of 3 each')), findsOneWidget);
    expect(inRow(spotlight, find.text('Done')), findsOneWidget);
  });

  testWidgets('S07-7 AC12: Census is one activity of the 3 of 7 however many '
      'kinds are logged', (tester) async {
    useTallScreen(tester);
    final (app, property, practices) = await censusApp();
    await logOtherSurvey(
      app,
      property.id,
      practice: practices[0],
      date: DateTime.utc(2026, 8, 3),
      amount: 3,
    );
    await logOtherSurvey(
      app,
      property.id,
      practice: practices[1],
      date: DateTime.utc(2026, 8, 4),
      amount: 1,
    );
    app.now = app.now.add(const Duration(seconds: 1));
    await censusServiceOf(app).add(
      EntryFields(
        propertyId: property.id,
        practiceKey: practices[1].practiceKey,
        activity: Activity.census,
        startDate: DateTime.utc(2026, 11, 14),
        amount: 1,
        unit: practices[1].unit,
      ),
      const HarvestFields(
        speciesKey: 'white_tailed_deer',
        sex: HarvestSexes.male,
      ),
    );
    await pumpCensusApp(tester, app);

    final card = threeOfSevenCard();
    expect(
      find.descendant(of: card, matching: find.text('1 of 7')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: activityState(Activity.census),
        matching: find.text('Met'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('S07-7 AC12: a census entry for 2026 logged in 2027 shows '
      '"Late"', (tester) async {
    useTallScreen(tester);
    final (app, property, practices) = await censusApp(
      now: DateTime.utc(2027, 1, 5, 15),
    );
    final record = await logOtherSurvey(
      app,
      property.id,
      practice: practices[1],
      date: DateTime.utc(2026, 12, 20),
      amount: 1,
    );
    await pumpCensusApp(tester, app);
    await pushTo(tester, AppRoutes.entry(record.entry.id));
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('entry-chips')),
        matching: find.text('Late'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('entry-census')), findsOneWidget);
  });

  testWidgets('S07-7 AC12: unplanned census work shows "Unplanned" and '
      "doesn't count (PLN-11)", (tester) async {
    useTallScreen(tester);
    final (app, property, practices) = await censusApp();
    final record = await logOtherSurvey(
      app,
      property.id,
      date: DateTime.utc(2026, 8, 3),
      counts: {deerDoes: 2},
    );
    await pumpCensusApp(tester, app);
    expect(inRow(practices[0], find.text('0 of 3 each')), findsOneWidget);
    expect(
      find.descendant(
        of: activityState(Activity.census),
        matching: find.text('Met'),
      ),
      findsNothing,
    );

    await tester.tap(navTab('Entries'));
    await tester.pumpAndSettle();
    expect(chipOf(record.entry.id, 'Unplanned'), findsOneWidget);
    expect(
      find.byKey(ValueKey('entry-census-${record.entry.id}')),
      findsOneWidget,
    );
  });

  testWidgets('S07-7 AC12: unplanned census work from the form saves as '
      'unplanned, with "What was done" proposed', (tester) async {
    useTallScreen(tester);
    final (app, _, _) = await censusApp();
    await pumpCensusApp(tester, app);
    await pushTo(tester, AppRoutes.logUnplannedWork(Activity.census));
    await addOtherSurvey(tester);
    await tester.enterText(surveyNameField, 'Quail covey count');
    await tapSave(tester);
    final entry = (await liveEntries(app)).single;
    expect(entry.practiceKey, isNull);
    expect(entry.activity, Activity.census);
    expect(entry.description, 'Census survey');
    expect(
      (await surveysOf(app, entry.id)).single.methodName,
      'Quail covey count',
    );
  });

  testWidgets("S07-7 AC12: a date in a year the plan doesn't cover gets the "
      'existing advice on the census form', (tester) async {
    useTallScreen(tester);
    final (app, property, practices) = await censusApp(
      practices: [
        censusPractice('Camera survey'),
        ...censusPractices().skip(2),
      ],
      startYear: 2025,
    );
    // Moved into 2025, where the practice is, then edited: a version from
    // 2026 only.
    final record = await logOtherSurvey(
      app,
      property.id,
      practice: practices[0],
      date: DateTime.utc(2026, 8, 3),
    );
    await app.db
        .update(app.db.plannedPractices)
        .write(const PlannedPracticesCompanion(years: Value([2026])));
    await pumpCensusApp(tester, app);
    await pushTo(tester, AppRoutes.editEntry(record.entry.id));
    expect(find.byKey(const ValueKey('plan-year-advice')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('date-Date')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to input'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.byType(TextField),
      ),
      '08/03/2025',
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('plan-year-advice')),
        matching: find.textContaining(
          "Camera survey isn't in your plan for 2025",
        ),
      ),
      findsOneWidget,
    );
    await tapSave(tester);
    final entry = (await liveEntries(app)).single;
    expect(entry.startDate, DateTime.utc(2025, 8, 3));
    expect(entry.practiceKey, practices[0].practiceKey);
  });
}
