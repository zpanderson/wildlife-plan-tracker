// S02-16 AC7, AC8: Home's "Retired practices" section and the "Retired"
// chip in the Entries list, after a version saved from Jul 1, 2026 drops
// "Prescribed burning".
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

const retiredText =
    'Dropped from your plan this year. Work logged for these is kept but '
    "doesn't count toward this year's targets.";

/// "Home Ranch" with v1 (from Jan 1, 2026) holding [v1Practices], and v2
/// saved from Jul 1, 2026 without the practices named in [drop] and with
/// [add]. [beforeV2] logs work under v1 first, so the edit is a new
/// version. Today is Nov 28, 2026.
Future<(TestApp, Property, Map<String, PlannedPractice>)> appWithV2({
  required List<PracticeFields> v1Practices,
  required Set<String> drop,
  List<PracticeFields> add = const [],
  required Future<void> Function(
    TestApp app,
    Property property,
    Map<String, PlannedPractice> byName,
  )
  beforeV2,
}) async {
  final app = TestApp();
  final property = await app.addProperty('Home Ranch', totalAcres: 1250);
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(property.id, practices: v1Practices);
  final byName = {for (final p in added) p.description: p};
  await beforeV2(app, property, byName);
  final draft = await app.plans.startEdit(property.id);
  for (final copy in await app.plans.getPractices(draft.id)) {
    if (drop.contains(copy.description)) {
      await app.plans.deletePractice(copy.id);
    }
  }
  for (final fields in add) {
    await app.plans.addPractice(draft.id, fields);
  }
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      activities: Value([
        for (final activity in Activity.values)
          if ([...v1Practices, ...add].any((p) => p.activity == activity))
            activity,
      ]),
    ),
  );
  final result = await app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2026, 7, 1),
    changeNote: 'Dropped burning, added food plots',
  );
  expect(result.inPlace, isFalse);
  return (app, property, byName);
}

Finder retiredSection() => find.byKey(const ValueKey('retired-practices'));

Finder inFinder(Finder parent, Finder child) =>
    find.descendant(of: parent, matching: child);

void main() {
  group('Home (AC7)', () {
    testWidgets(
      'S02-16 AC7: Home for 2026 shows "Retired practices" after "Planned practices", with its text and a row for Prescribed burning',
      (tester) async {
        useTallScreen(tester);
        final (app, property, byName) = await appWithV2(
          v1Practices: [
            practiceFields(
              'Prescribed burning',
              Activity.habitatControl,
              target: 200,
            ),
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              target: 60,
            ),
          ],
          drop: {'Prescribed burning'},
          add: [
            practiceFields('Food plots', Activity.supplementalFood, target: 5),
          ],
          beforeV2: (app, property, byName) async {
            for (final (day, acres) in [(10, 25.0), (20, 15.0)]) {
              await app.logWork(
                propertyId: property.id,
                practice: byName['Prescribed burning'],
                date: DateTime.utc(2026, 3, day),
                amount: acres,
              );
            }
          },
        );
        await app.pump(tester);

        final section = retiredSection();
        expect(section, findsOneWidget);
        expect(
          inFinder(section, find.text('Retired practices')),
          findsOneWidget,
        );
        expect(inFinder(section, find.text(retiredText)), findsOneWidget);
        final burning = byName['Prescribed burning']!;
        final row = find.byKey(ValueKey('retired-${burning.practiceKey}'));
        expect(textsIn(tester, row), [
          'Prescribed burning',
          'Habitat control · Dropped Jul 1, 2026',
          '40 of 200 acres',
          'Retired',
        ]);

        // It follows "Planned practices", whose last group is food.
        final planned = find.text('Planned practices');
        final lastGroup = find.byKey(
          ValueKey('practices-${Activity.supplementalFood.name}'),
        );
        expect(lastGroup, findsOneWidget);
        expect(
          tester.getTopLeft(section).dy,
          greaterThan(tester.getTopLeft(planned).dy),
        );
        expect(
          tester.getTopLeft(section).dy,
          greaterThanOrEqualTo(tester.getBottomLeft(lastGroup).dy),
        );
        // Not listed as planned, nor outside the plan's years.
        expect(practiceRow(burning), findsNothing);
        expect(find.byKey(const ValueKey('outside-plan-years')), findsNothing);
      },
    );

    testWidgets(
      'S02-16 AC7: with no retired practices the section is absent, also in a year before the change',
      (tester) async {
        useTallScreen(tester);
        final (app, property, practices) = await appWithPlan([
          practiceFields('Brush management', Activity.habitatControl),
        ], startYear: 2025);
        await app.logWork(
          propertyId: property.id,
          practice: practices.single,
          date: DateTime.utc(2026, 3, 1),
          amount: 10,
        );
        await app.pump(tester);
        expect(threeOfSevenCard(), findsOneWidget);
        expect(retiredSection(), findsNothing);
        expect(find.text('Retired practices'), findsNothing);
        await chooseYear(tester, 2025);
        expect(retiredSection(), findsNothing);
      },
    );
  });

  group('Entries and what counts (AC8)', () {
    testWidgets(
      'S02-16 AC8: a K1 entry shows "Retired" in the Entries list, not "Unplanned"; "Unplanned work" and the 3-of-7 card don\'t change',
      (tester) async {
        useTallScreen(tester);
        final (app, property, byName) = await appWithV2(
          v1Practices: [
            // Habitat control's only practice: v2 has none.
            practiceFields(
              'Prescribed burning',
              Activity.habitatControl,
              target: 200,
            ),
            practiceFields(
              'Spotlight counts',
              Activity.census,
              unit: PracticeUnit.each,
            ),
          ],
          drop: {'Prescribed burning'},
          add: [
            practiceFields('Food plots', Activity.supplementalFood, target: 5),
          ],
          beforeV2: (app, property, byName) async {
            await app.logWork(
              propertyId: property.id,
              practice: byName['Prescribed burning'],
              date: DateTime.utc(2026, 3, 10),
              amount: 200,
            );
            await app.logWork(
              propertyId: property.id,
              activity: Activity.erosionControl,
              date: DateTime.utc(2026, 4, 1),
              description: 'Fixed a gully',
            );
          },
        );
        await app.pump(tester);

        // The 3-of-7 card: Habitat control is "Not in plan" for 2026,
        // though K1's 200 acres are logged.
        expect(
          textsIn(tester, activityRow(Activity.habitatControl)).last,
          'Not in plan',
        );
        expect(
          textsIn(tester, activityRow(Activity.census)).last,
          'Not started',
        );
        // "Unplanned work" holds only the unplanned entry.
        final unplanned = find.byKey(const ValueKey('unplanned-work'));
        expect(unplanned, findsOneWidget);
        expect(
          textsIn(
            tester,
            find.byKey(ValueKey('unplanned-${Activity.habitatControl.name}')),
          ),
          isEmpty,
        );
        expect(
          find.byKey(ValueKey('unplanned-${Activity.erosionControl.name}')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('outside-plan-years')), findsNothing);
        // Retired comes before "Unplanned work".
        expect(
          tester.getBottomLeft(retiredSection()).dy,
          lessThanOrEqualTo(tester.getTopLeft(unplanned).dy),
        );

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        final entries = await app.db.select(app.db.logEntries).get();
        final k1 = entries.singleWhere(
          (e) => e.practiceKey == byName['Prescribed burning']!.practiceKey,
        );
        final tile = find.byKey(ValueKey('entry-${k1.id}'));
        expect(inFinder(tile, find.text('Prescribed burning')), findsOneWidget);
        expect(inFinder(tile, find.text('Retired')), findsOneWidget);
        expect(inFinder(tile, find.text('Unplanned')), findsNothing);
        expect(inFinder(tile, find.text('Outside plan years')), findsNothing);
        final gully = entries.singleWhere((e) => e.practiceKey == null);
        final gullyTile = find.byKey(ValueKey('entry-${gully.id}'));
        expect(inFinder(gullyTile, find.text('Unplanned')), findsOneWidget);
        expect(inFinder(gullyTile, find.text('Retired')), findsNothing);
      },
    );

    testWidgets(
      'S02-16 AC8: the Entry screen of a K1 entry shows the chip "Retired", not "Unplanned" or "Outside plan years"; an unplanned entry\'s doesn\'t',
      (tester) async {
        useTallScreen(tester);
        final (app, _, byName) = await appWithV2(
          v1Practices: [
            practiceFields(
              'Prescribed burning',
              Activity.habitatControl,
              target: 200,
            ),
            practiceFields(
              'Brush management',
              Activity.habitatControl,
              target: 60,
            ),
          ],
          drop: {'Prescribed burning'},
          beforeV2: (app, property, byName) async {
            await app.logWork(
              propertyId: property.id,
              practice: byName['Prescribed burning'],
              date: DateTime.utc(2026, 3, 10),
              amount: 40,
            );
            await app.logWork(
              propertyId: property.id,
              activity: Activity.erosionControl,
              date: DateTime.utc(2026, 4, 1),
              description: 'Fixed a gully',
            );
          },
        );
        await app.pump(tester);
        final entries = await app.db.select(app.db.logEntries).get();
        final k1 = entries.singleWhere(
          (e) => e.practiceKey == byName['Prescribed burning']!.practiceKey,
        );
        final gully = entries.singleWhere((e) => e.practiceKey == null);
        final chips = find.byKey(const ValueKey('entry-chips'));

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(ValueKey('entry-${k1.id}')));
        expect(appBarText('Entry'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsOneWidget);
        expect(textsIn(tester, chips), ['Retired']);
        expect(find.text('Unplanned'), findsNothing);
        expect(find.text('Outside plan years'), findsNothing);
        // It stays on the version it was logged under.
        // S09-6 (2026-12-21; E4): in "Record details" at the foot.
        await tester.scrollUntilVisible(
          find.text('Version 1'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Version 1'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.byKey(ValueKey('entry-${gully.id}')));
        expect(appBarText('Entry'), findsOneWidget);
        expect(textsIn(tester, chips), ['Unplanned']);
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-16 AC7: Home\'s "Retired practices" meets the tap-target and contrast guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        useTallScreen(tester);
        final (app, _, _) = await appWithV2(
          v1Practices: [
            practiceFields(
              'Prescribed burning',
              Activity.habitatControl,
              target: 200,
            ),
            practiceFields('Brush management', Activity.habitatControl),
          ],
          drop: {'Prescribed burning'},
          beforeV2: (app, property, byName) => app.logWork(
            propertyId: property.id,
            practice: byName['Prescribed burning'],
            date: DateTime.utc(2026, 3, 10),
            amount: 40,
          ),
        );
        await app.pump(tester);
        expect(retiredSection(), findsOneWidget);
        for (final guideline in [
          androidTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final handle = tester.ensureSemantics();
          try {
            await expectLater(tester, meetsGuideline(guideline));
          } finally {
            handle.dispose();
          }
        }
      },
    );
  }
}
