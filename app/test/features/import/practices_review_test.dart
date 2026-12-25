// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/mappers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/frequency.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';

import '../../support/source_links.dart';
import '../../support/test_app.dart';

/// A 540 x 1200 screen, so dropdown menus and the catalog list are built
/// in full.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// "Home Ranch" with a draft saved at [step], with [activities] ticked.
Future<(TestApp, Property, PlanVersion)> appWithDraft({
  int step = 4,
  List<Activity> activities = const [Activity.habitatControl, Activity.census],
  PlanVersionsCompanion changes = const PlanVersionsCompanion(),
}) async {
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  final saved = await app.plans.updateDraft(
    draft.id,
    changes.copyWith(
      startYear: changes.startYear.present
          ? changes.startYear
          : const Value(2026),
      activities: Value(activities),
      importStep: Value(step),
    ),
  );
  return (app, property, saved);
}

PracticeFields burn({String? location, double? target = 200}) => PracticeFields(
  activity: Activity.habitatControl,
  description: 'Prescribed burning',
  unit: PracticeUnit.acres,
  targetAmount: target,
  location: location,
  catalogKey: 'prescribed_burning',
  window: TimingWindow(12, 3),
);

PracticeFields spotlight() => PracticeFields(
  activity: Activity.census,
  description: 'Spotlight counts',
  unit: PracticeUnit.each,
  catalogKey: 'spotlight_counts',
  window: TimingWindow(8, 10),
  frequency: Frequency.times(3),
);

Future<void> openWizard(TestApp app, WidgetTester tester) async {
  useTallScreen(tester);
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
}

Finder section(Activity activity) =>
    find.byKey(ValueKey('practices-${activity.name}'));

Finder inSection(Activity activity, Finder finder) =>
    find.descendant(of: section(activity), matching: finder);

Finder dropdown<T>(String label) =>
    find.widgetWithText(DropdownButtonFormField<T>, label);

T? dropdownValue<T>(WidgetTester tester, String label) =>
    tester.state<FormFieldState<T>>(dropdown<T>(label)).value;

Future<void> choose<T>(WidgetTester tester, String label, String item) async {
  await tapVisible(tester, dropdown<T>(label));
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

Future<void> saveEditor(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Future<List<PlannedPractice>> practicesOf(TestApp app, String draftId) =>
    app.plans.getPractices(draftId);

void main() {
  group('Step 4: Practices', () {
    testWidgets(
      'S01-9 AC1: one section per ticked activity, in enum order, with both buttons',
      (tester) async {
        final (app, _, _) = await appWithDraft(
          activities: [Activity.census, Activity.habitatControl],
        );
        await openWizard(app, tester);

        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(section(Activity.habitatControl), findsOneWidget);
        expect(section(Activity.census), findsOneWidget);
        expect(section(Activity.erosionControl), findsNothing);
        final habitatTop = tester.getTopLeft(section(Activity.habitatControl));
        final censusTop = tester.getTopLeft(section(Activity.census));
        expect(habitatTop.dy, lessThan(censusTop.dy));
        for (final activity in [Activity.habitatControl, Activity.census]) {
          expect(
            inSection(activity, find.text(activity.label)),
            findsOneWidget,
          );
          expect(
            inSection(activity, find.text('Add from catalog')),
            findsOneWidget,
          );
          expect(
            inSection(activity, find.text('Add custom practice')),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets(
      'S01-9 AC2: Add from catalog lists only that activity, in catalog order, with subtitles',
      (tester) async {
        final (app, _, _) = await appWithDraft();
        await openWizard(app, tester);

        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );

        final expected = diskCatalog().forActivity(Activity.habitatControl);
        // S06-16: version 5 adds fence modification (10).
        expect(expected, hasLength(10));
        final titles = tester
            .widgetList<ListTile>(find.byType(ListTile))
            .map((tile) => (tile.title! as Text).data)
            .toList();
        expect(titles, [for (final entry in expected) entry.name]);
        expect(find.text('acres · Dec–Mar · Once'), findsOneWidget);
        expect(find.text('acres · Aug–Feb · Once'), findsOneWidget);
        expect(find.text('Spotlight counts'), findsNothing);
      },
    );

    testWidgets(
      'S01-9 AC3: a catalog pick opens the editor with its defaults',
      (tester) async {
        final (app, _, _) = await appWithDraft();
        await openWizard(app, tester);
        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );
        await tapVisible(tester, find.text('Prescribed burning'));

        expect(appBarText('Add practice'), findsOneWidget);
        expect(fieldText(tester, 'Description'), 'Prescribed burning');
        expect(dropdownValue<PracticeUnit>(tester, 'Unit'), PracticeUnit.acres);
        expect(dropdownValue<int>(tester, 'Window starts'), 12);
        expect(dropdownValue<int>(tester, 'Window ends'), 3);
        expect(
          find.descendant(
            of: dropdown<int>('Window starts'),
            matching: find.text('Dec'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dropdown<int>('Window ends'),
            matching: find.text('Mar'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dropdown<FrequencyKind>('Frequency'),
            matching: find.text('Once'),
          ),
          findsOneWidget,
        );
        expect(fieldText(tester, 'Target amount'), '');
        expect(fieldText(tester, "In the plan's words"), '');
      },
    );

    testWidgets(
      'S01-9 AC4: a custom practice starts blank and saves with no catalog key',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openWizard(app, tester);
        await tapVisible(
          tester,
          inSection(Activity.census, find.text('Add custom practice')),
        );

        expect(fieldText(tester, 'Description'), '');
        expect(dropdownValue<PracticeUnit>(tester, 'Unit'), isNull);
        expect(dropdownValue<int>(tester, 'Window starts'), 1);
        expect(dropdownValue<int>(tester, 'Window ends'), 12);
        expect(
          dropdownValue<FrequencyKind>(tester, 'Frequency'),
          FrequencyKind.once,
        );

        await tester.enterText(field('Description'), 'Owl call counts');
        await choose<PracticeUnit>(tester, 'Unit', 'each');
        await saveEditor(tester);

        final saved = (await practicesOf(app, draft.id)).single;
        expect(saved.activity, Activity.census);
        expect(saved.catalogKey, isNull);
        expect(saved.description, 'Owl call counts');
        expect(saved.unit, PracticeUnit.each);
        expect(saved.window, TimingWindow.yearRound);
        expect(saved.frequency, Frequency.once);
        expect(saved.targetAmount, isNull);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(
          inSection(Activity.census, find.text('Owl call counts')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S01-9 AC5: the editor has every field; Times a year only for a set number',
      (tester) async {
        final (app, _, _) = await appWithDraft();
        await openWizard(app, tester);
        await tapVisible(
          tester,
          inSection(Activity.census, find.text('Add custom practice')),
        );

        for (final label in [
          'Description',
          'Target amount',
          "In the plan's words",
        ]) {
          expect(field(label), findsOneWidget, reason: label);
        }
        expect(dropdown<PracticeUnit>('Unit'), findsOneWidget);
        expect(dropdown<int>('Window starts'), findsOneWidget);
        expect(dropdown<int>('Window ends'), findsOneWidget);
        expect(find.byKey(const ValueKey('window-preview')), findsOneWidget);
        expect(dropdown<FrequencyKind>('Frequency'), findsOneWidget);
        expect(field('Times a year'), findsNothing);

        await tapVisible(tester, dropdown<PracticeUnit>('Unit'));
        for (final unit in PracticeUnit.values) {
          expect(find.text(unit.label).hitTestable(), findsWidgets);
        }
        await tester.tap(find.text('gallons').last);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: field('Target amount'),
            matching: find.text('gallons'),
          ),
          findsOneWidget,
        );

        await tapVisible(tester, dropdown<FrequencyKind>('Frequency'));
        for (final label in [
          'Once',
          'Set number of times',
          'Weekly',
          'Monthly',
          'Ongoing',
        ]) {
          expect(find.text(label).hitTestable(), findsWidgets, reason: label);
        }
        await tester.tap(find.text('Set number of times').last);
        await tester.pumpAndSettle();
        expect(field('Times a year'), findsOneWidget);
        await choose<FrequencyKind>(tester, 'Frequency', 'Weekly');
        expect(field('Times a year'), findsNothing);
      },
    );

    testWidgets('S01-9 AC6: invalid editor values show their errors', (
      tester,
    ) async {
      final (app, _, draft) = await appWithDraft();
      await openWizard(app, tester);
      await tapVisible(
        tester,
        inSection(Activity.census, find.text('Add custom practice')),
      );

      Future<void> expectError(String message) async {
        await saveEditor(tester);
        expect(find.text(message), findsOneWidget, reason: message);
        expect(appBarText('Add practice'), findsOneWidget);
        expect(await practicesOf(app, draft.id), isEmpty);
      }

      await expectError('Enter a description');
      await expectError('Choose a unit');
      await tester.enterText(field('Description'), 'a' * 201);
      await expectError('Use 200 characters or fewer');
      await tester.enterText(field('Description'), 'Owl call counts');
      await choose<PracticeUnit>(tester, 'Unit', 'each');
      for (final amount in ['0', '-3', 'abc']) {
        await tester.enterText(field('Target amount'), amount);
        await expectError('Enter an amount greater than 0');
      }
      await tester.enterText(field('Target amount'), '');
      await choose<FrequencyKind>(tester, 'Frequency', 'Set number of times');
      for (final times in ['1', '100', '']) {
        await tester.enterText(field('Times a year'), times);
        await expectError('Enter a number from 2 to 99');
      }

      // An empty target amount is valid.
      await tester.enterText(field('Times a year'), '4');
      await saveEditor(tester);
      final saved = (await practicesOf(app, draft.id)).single;
      expect(saved.targetAmount, isNull);
      expect(saved.frequency, Frequency.times(4));
    });

    testWidgets('S01-9 AC7: the window preview follows the chosen months', (
      tester,
    ) async {
      final (app, _, _) = await appWithDraft();
      await openWizard(app, tester);
      await tapVisible(
        tester,
        inSection(Activity.census, find.text('Add custom practice')),
      );
      String preview() => tester
          .widget<Text>(find.byKey(const ValueKey('window-preview')))
          .data!;

      expect(preview(), 'Year-round');
      await choose<int>(tester, 'Window starts', 'Dec');
      await choose<int>(tester, 'Window ends', 'Feb');
      expect(preview(), 'Dec–Feb (crosses the year end)');
      await choose<int>(tester, 'Window starts', 'Mar');
      await choose<int>(tester, 'Window ends', 'May');
      expect(preview(), 'Mar–May');
      await choose<int>(tester, 'Window starts', 'Jan');
      await choose<int>(tester, 'Window ends', 'Dec');
      expect(preview(), 'Year-round');
    });

    testWidgets(
      'S01-9 AC8: a saved practice gets a practiceKey and is listed with its subtitle and location',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await openWizard(app, tester);
        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );
        await tapVisible(tester, find.text('Prescribed burning'));
        await tester.enterText(field('Target amount'), '200');
        await tester.enterText(field("In the plan's words"), 'North pasture');
        await saveEditor(tester);

        final saved = (await practicesOf(app, draft.id)).single;
        expect(saved.practiceKey, matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(saved.practiceKey, isNot(saved.id));
        expect(saved.catalogKey, 'prescribed_burning');
        expect(saved.targetAmount, 200);
        expect(saved.location, 'North pasture');
        expect(saved.years, isEmpty);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final row = inSection(
          Activity.habitatControl,
          find.widgetWithText(ListTile, 'Prescribed burning'),
        );
        expect(row, findsOneWidget);
        expect(
          find.descendant(
            of: row,
            // S08-8 P1 (2026-12-21): "a year", no "Once".
            matching: find.text('200 acres a year · Dec–Mar\nNorth pasture'),
          ),
          findsOneWidget,
        );

        // With no target and no location.
        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );
        await tapVisible(tester, find.text('Prescribed burning'));
        await saveEditor(tester);
        expect(
          inSection(
            Activity.habitatControl,
            find.text('No target amount · Dec–Mar'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S01-9 AC9: a listed practice reopens with its values, keeps its key, and can be deleted',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        final added = await app.plans.addPractice(
          draft.id,
          burn(location: 'North pasture'),
        );
        await openWizard(app, tester);

        await tapVisible(tester, find.text('Prescribed burning'));
        expect(appBarText('Edit practice'), findsOneWidget);
        expect(fieldText(tester, 'Description'), 'Prescribed burning');
        expect(fieldText(tester, 'Target amount'), '200');
        expect(fieldText(tester, "In the plan's words"), 'North pasture');
        expect(dropdownValue<int>(tester, 'Window starts'), 12);

        await tester.enterText(field('Target amount'), '150');
        await saveEditor(tester);
        final updated = (await practicesOf(app, draft.id)).single;
        expect(updated.practiceKey, added.practiceKey);
        expect(updated.id, added.id);
        expect(updated.targetAmount, 150);
        expect(find.textContaining('150 acres'), findsOneWidget);

        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(tester, find.text('Delete practice'));
        expect(find.text('Delete this practice?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(appBarText('Edit practice'), findsOneWidget);
        expect(await practicesOf(app, draft.id), hasLength(1));

        await tapVisible(tester, find.text('Delete practice'));
        await tester.tap(find.widgetWithText(TextButton, 'Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsNothing);
        expect(await practicesOf(app, draft.id), isEmpty);
      },
    );

    testWidgets(
      'S01-9 AC10: a catalog practice already in the plan shows Added and can be added again',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.plans.addPractice(
          draft.id,
          PracticeFields(
            activity: Activity.habitatControl,
            description: 'Brush management',
            unit: PracticeUnit.acres,
            catalogKey: 'brush_management',
            window: TimingWindow(8, 2),
          ),
        );
        await openWizard(app, tester);
        await tapVisible(
          tester,
          inSection(Activity.habitatControl, find.text('Add from catalog')),
        );

        final brush = find.widgetWithText(ListTile, 'Brush management');
        expect(
          find.descendant(of: brush, matching: find.text('Added')),
          findsOneWidget,
        );
        expect(find.text('Added'), findsOneWidget);

        await tapVisible(tester, brush);
        await tester.enterText(field("In the plan's words"), 'South pasture');
        await saveEditor(tester);
        final practices = await practicesOf(app, draft.id);
        expect(practices.map((p) => p.catalogKey), [
          'brush_management',
          'brush_management',
        ]);
        expect(
          practices.last.sortOrder,
          greaterThan(practices.first.sortOrder),
        );
      },
    );

    // S02-19 AC11 replaces S01-9 AC11's refusal with advice (NFR-15).
    testWidgets(
      'S02-19 AC11: ticked activities with no practice get a caution Recommendation above the sections and on Review, "Based on" the 3-of-7 rule, and Next works',
      (tester) async {
        final (app, _, draft) = await appWithDraft(
          activities: [
            Activity.habitatControl,
            Activity.supplementalWater,
            Activity.census,
          ],
        );
        await app.plans.addPractice(draft.id, burn());
        await openWizard(app, tester);

        const two =
            'Supplemental water and Census counts have no practices yet, so '
            "they can't count toward 3-of-7. Add practices, or go back and "
            'untick them.';
        final advice = find.byKey(const ValueKey('missing-practices'));
        expect(
          find.descendant(of: advice, matching: find.text(two)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: advice, matching: find.text('Recommendation')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: advice, matching: find.byIcon(Icons.info)),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: advice,
            matching: sourceLinkContaining('Based on: Tax Code §23.51(7)'),
          ),
          findsOneWidget,
        );
        expect(
          tester.getBottomLeft(advice).dy,
          lessThanOrEqualTo(
            tester.getTopLeft(section(Activity.habitatControl)).dy,
          ),
        );

        await app.plans.addPractice(draft.id, spotlight());
        await tester.pumpAndSettle();
        const one =
            "Supplemental water has no practice yet, so it can't count toward "
            '3-of-7. Add one, or go back and untick it.';
        expect(find.text(one), findsOneWidget);

        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.text(one), findsOneWidget);
        expect((await app.draftOf(draft.propertyId))!.importStep, 5);
      },
    );

    testWidgets(
      'S01-9 AC12: unticking an activity with practices asks first; Remove deletes them',
      (tester) async {
        final (app, _, draft) = await appWithDraft();
        await app.plans.addPractice(draft.id, burn());
        await app.plans.addPractice(draft.id, burn(location: 'South'));
        final census = await app.plans.addPractice(draft.id, spotlight());
        await openWizard(app, tester);
        await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);

        final habitat = find.widgetWithText(
          CheckboxListTile,
          'Habitat control',
        );
        await tapVisible(tester, habitat);
        expect(
          find.text('Remove 2 practices under Habitat control?'),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(habitat).value, isTrue);
        expect(await practicesOf(app, draft.id), hasLength(3));

        await tapVisible(tester, habitat);
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();
        expect(tester.widget<CheckboxListTile>(habitat).value, isFalse);
        final left = await practicesOf(app, draft.id);
        expect(left.map((p) => p.id), [census.id]);
        expect((await app.draftOf(draft.propertyId))!.activities, [
          Activity.census,
        ]);

        // With one practice the question is singular.
        await tapVisible(
          tester,
          find.widgetWithText(CheckboxListTile, 'Census counts'),
        );
        expect(
          find.text('Remove 1 practice under Census counts?'),
          findsOneWidget,
        );
      },
    );
  });

  testWidgets(
    'D01-4: after the last ticked activity is removed, Continue resumes at '
    'step 3',
    (tester) async {
      final (app, property, draft) = await appWithDraft(
        step: 5,
        activities: [Activity.habitatControl],
      );
      await app.plans.addPractice(draft.id, burn());
      await openWizard(app, tester);
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
      await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);

      await tapVisible(
        tester,
        find.widgetWithText(CheckboxListTile, 'Habitat control'),
      );
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      final saved = (await app.draftOf(property.id))!;
      expect(saved.activities, isEmpty);
      expect(saved.importStep, 3);

      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Plan import in progress'), findsOneWidget);
      expect(find.text('Step 3 of 5'), findsOneWidget);

      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'Habitat control'),
            )
            .value,
        isFalse,
      );
    },
  );

  group('Step 5: Review and save', () {
    Future<(TestApp, Property, PlanVersion)> appAtReview({
      PlanVersionsCompanion changes = const PlanVersionsCompanion(),
      List<Activity> activities = const [
        Activity.habitatControl,
        Activity.census,
      ],
    }) async {
      final (app, property, draft) = await appWithDraft(
        step: 5,
        activities: activities,
        changes: changes,
      );
      if (activities.contains(Activity.habitatControl)) {
        await app.plans.addPractice(draft.id, burn(location: 'North pasture'));
      }
      if (activities.contains(Activity.census)) {
        await app.plans.addPractice(draft.id, spotlight());
      }
      for (final activity in activities) {
        if (activity != Activity.habitatControl &&
            activity != Activity.census) {
          await app.plans.addPractice(
            draft.id,
            PracticeFields(
              activity: activity,
              description: activity.label,
              unit: PracticeUnit.each,
            ),
          );
        }
      }
      return (app, property, draft);
    }

    Finder review(String key) => find.byKey(ValueKey('review-$key'));

    testWidgets(
      'S01-9 AC13: the review shows the property, plan fields, activities and practices',
      (tester) async {
        final (app, _, _) = await appAtReview(
          changes: const PlanVersionsCompanion(
            targetSpecies: Value(['White-tailed deer', 'Bobwhite quail']),
          ),
        );
        await openWizard(app, tester);

        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        final property = review('property');
        for (final text in [
          'Home Ranch',
          'Llano',
          '1,250 acres',
          '2026 onward',
          'White-tailed deer, Bobwhite quail',
          'No document attached',
        ]) {
          expect(
            find.descendant(of: property, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        // Wildlife acres, ecoregion and preparer are empty.
        expect(
          find.descendant(of: property, matching: find.text('Not set')),
          findsNWidgets(3),
        );
        final activities = review('activities');
        expect(
          find.descendant(
            of: activities,
            matching: find.text('Habitat control'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: activities, matching: find.text('Census counts')),
          findsOneWidget,
        );
        final practices = review('practices');
        // S08-8 P1 (2026-12-21): "200 acres a year", and no "Once".
        expect(
          find.descendant(of: practices, matching: find.text('Once')),
          findsNothing,
        );
        for (final text in [
          'Habitat control',
          'Prescribed burning',
          '200 acres a year',
          'Dec–Mar',
          'North pasture',
          'Census counts',
          'Spotlight counts',
          'No target amount',
          'Aug–Oct',
          '3 times a year',
        ]) {
          expect(
            find.descendant(of: practices, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
      },
    );

    testWidgets(
      'S01-9 AC13: a fixed plan with a document and every field set shows no Not set',
      (tester) async {
        final (app, property, draft) = await appAtReview(
          changes: const PlanVersionsCompanion(
            startYear: Value(2024),
            endYear: Value(2028),
            preparer: Value('TPWD biologist'),
          ),
        );
        await app.properties.update(property.id, fullProperty);
        await app.importService.attachDocument(
          draft.id,
          pickedFile('Plan 2024.PDF'),
        );
        await openWizard(app, tester);

        final section = review('property');
        for (final text in [
          '2024–2028',
          'TPWD biologist',
          'Plan 2024.PDF',
          '800 acres',
          'Edwards Plateau',
        ]) {
          expect(
            find.descendant(of: section, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        // Only target species is empty.
        expect(
          find.descendant(of: section, matching: find.text('Not set')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'S01-9 AC14: a plan with fewer than 4 activities shows the banner and can still be saved',
      (tester) async {
        final (app, _, _) = await appAtReview();
        await openWizard(app, tester);

        expect(
          find.text(
            "This plan covers 2 of the 7 activities. It doesn't meet the "
            'minimum of 3.',
          ),
          findsOneWidget,
        );
        final save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(save.onPressed, isNotNull);
      },
    );

    testWidgets('S01-9 AC14: a plan with 4 activities shows no banner', (
      tester,
    ) async {
      final (app, _, _) = await appAtReview(
        activities: [
          Activity.habitatControl,
          Activity.predatorControl,
          Activity.supplementalWater,
          Activity.census,
        ],
      );
      await openWizard(app, tester);
      expect(find.textContaining('This plan covers'), findsNothing);
    });

    testWidgets(
      'S01-9 AC15: Edit opens each step and Next leads back to Review',
      (tester) async {
        final (app, _, _) = await appAtReview();
        await openWizard(app, tester);

        Future<void> edit(String key, String step) async {
          await tapVisible(
            tester,
            find.descendant(of: review(key), matching: find.text('Edit')),
          );
          expect(find.text(step), findsOneWidget);
        }

        await edit('property', 'Step 2 of 5: Property');
        await tester.enterText(field('Prepared by'), 'Pat Smith');
        await next(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        await next(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(
          find.descendant(
            of: review('property'),
            matching: find.text('Pat Smith'),
          ),
          findsOneWidget,
        );

        await edit('activities', 'Step 3 of 5: Activities');
        await next(tester);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);

        await edit('practices', 'Step 4 of 5: Practices');
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      },
    );

    testWidgets(
      'S01-9 AC16: Save plan activates version 1 and Home shows the snackbar',
      (tester) async {
        final (app, property, draft) = await appAtReview();
        final keys = {
          for (final p in await practicesOf(app, draft.id)) p.practiceKey,
        };
        await openWizard(app, tester);

        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );

        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final versions = await app.plans.getVersions(property.id);
        final saved = versions.single;
        expect(saved.id, draft.id);
        expect(saved.status, PlanVersionStatus.active);
        expect(saved.versionNumber, 1);
        expect(saved.effectiveFrom, DateTime.utc(2026));
        expect(saved.effectiveTo, isNull);
        expect(saved.importStep, isNull);
        expect(saved.toInfo().appliesInYear(2026), isTrue);
        expect({
          for (final p in await practicesOf(app, draft.id)) p.practiceKey,
        }, keys);
      },
    );

    testWidgets(
      'S01-9 AC17: after saving, Home offers no import and the import route goes Home',
      (tester) async {
        final (app, property, _) = await appAtReview();
        await openWizard(app, tester);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );

        expect(find.text('Import your plan'), findsNothing);
        expect(find.text('Continue'), findsNothing);
        expect(find.text('No plan yet'), findsNothing);
        expect(find.text('Plan import in progress'), findsNothing);

        GoRouter.of(tester.element(find.byType(NavigationBar)))
            .go('/properties/${property.id}/import');
        await tester.pumpAndSettle();

        expect(appBarText('Import plan'), findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(await app.draftOf(property.id), isNull);
        expect(await app.plans.getVersions(property.id), hasLength(1));
      },
    );

    testWidgets(
      'S01-9 AC17: without the router guard the wizard still makes no draft for a saved plan',
      (tester) async {
        final (app, property, draft) = await appAtReview();
        await app.importService.savePlan(draft.id);
        final router = buildRouter(
          initialLocation: AppRoutes.importPlan(property.id),
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          ProviderScope(
            overrides: app.overrides,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(appBarText('Import plan'), findsOneWidget);
        expect(
          find.text(
            'There is no plan to import for this property. It may already '
            'have a saved plan.',
          ),
          findsOneWidget,
        );
        expect(await app.draftOf(property.id), isNull);
        await tester.tap(find.text('Go to Home'));
        await tester.pumpAndSettle();
        expect(appBarText('Home Ranch'), findsOneWidget);
      },
    );

    // D01-5: "Plan saved as version 1" goes through Home's own messenger,
    // as "Entry saved" does, so it lifts "Log work" instead of covering it.
    Finder logWork() => find.widgetWithText(FloatingActionButton, 'Log work');

    Finder planSaved() =>
        find.widgetWithText(SnackBar, 'Plan saved as version 1');

    /// The snackbar shows once, in the Scaffold that holds "Log work", and
    /// the button sits above it.
    void expectPlanSavedAboveLogWork(WidgetTester tester) {
      expect(find.text('Plan saved as version 1'), findsOneWidget);
      final homeScaffold = find
          .ancestor(of: logWork(), matching: find.byType(Scaffold))
          .first;
      expect(
        find.descendant(of: homeScaffold, matching: planSaved()),
        findsOneWidget,
      );
      expect(
        tester.getRect(logWork()).bottom,
        lessThanOrEqualTo(tester.getRect(planSaved()).top),
      );
    }

    testWidgets(
      'D01-5: after Save plan, "Plan saved as version 1" shows in Home\'s Scaffold, above which Log work can be tapped at once',
      (tester) async {
        final (app, _, _) = await appAtReview();
        await openWizard(app, tester);

        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );

        expect(appBarText('Home Ranch'), findsOneWidget);
        expectPlanSavedAboveLogWork(tester);
        await tester.tap(logWork());
        await tester.pumpAndSettle();
        expect(appBarText('Pick a practice'), findsOneWidget);
      },
    );

    testWidgets(
      'D01-5: with the wizard opened by a link and Home not built, Save plan still shows the snackbar in Home\'s Scaffold, and only once',
      (tester) async {
        final (app, property, _) = await appAtReview();
        useTallScreen(tester);
        await app.pump(tester);
        GoRouter.of(tester.element(find.byType(NavigationBar)))
            .go(AppRoutes.importPlan(property.id));
        await tester.pumpAndSettle();
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );

        expect(appBarText('Home Ranch'), findsOneWidget);
        expectPlanSavedAboveLogWork(tester);

        // After its 4 seconds it is gone, and Home built again later does
        // not show it a second time.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(find.text('Plan saved as version 1'), findsNothing);
        final router = GoRouter.of(tester.element(find.byType(NavigationBar)));
        router.go(AppRoutes.newProperty);
        await tester.pumpAndSettle();
        expect(find.byType(NavigationBar), findsNothing);
        router.go(AppRoutes.home);
        await tester.pumpAndSettle();
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Plan saved as version 1'), findsNothing);
      },
    );
  });
}

/// Every editable property field set, for the review test.
const fullProperty = PropertyFields(
  name: 'Home Ranch',
  county: 'Llano',
  appraisalDistrict: 'Llano CAD',
  totalAcres: 1250,
  wildlifeAcres: 800,
  ecoregion: 'Edwards Plateau',
);
