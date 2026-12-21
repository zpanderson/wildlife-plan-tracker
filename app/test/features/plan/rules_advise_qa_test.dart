// QA round 6a for S02-19 batch 2 on the app's screens (AC10–AC12, AC17,
// AC19) and S02-17 AC1 on Home in the device's time zone.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
// S08-8 L6 (2026-12-21): plain words in the finders: "Work that isn't in the
// plan" was "Unplanned work".
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/entry_validation.dart';
import 'package:wildlife_plan_tracker/core/widgets/coverage_banner.dart';

import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

Finder _in(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

Finder _planYearAdvice() => find.byKey(const ValueKey('plan-year-advice'));

Finder _logWork() => find.widgetWithText(FloatingActionButton, 'Log work');

Finder _dialog(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

/// Opens the date picker of the field [label], moves [months] months
/// (negative is back), and picks [day].
Future<void> _pick(
  WidgetTester tester,
  String label,
  int day, {
  int months = 0,
}) async {
  await tapVisible(tester, find.byKey(ValueKey('date-$label')));
  for (var i = 0; i < months.abs(); i++) {
    await tester.tap(
      _dialog(find.byTooltip(months < 0 ? 'Previous month' : 'Next month')),
    );
    await tester.pumpAndSettle();
  }
  await tester.tap(_dialog(find.text('$day')));
  await tester.pumpAndSettle();
  await tester.tap(_dialog(find.text('OK')));
  await tester.pumpAndSettle();
}

String _adviceText(String description, int year) =>
    "$description isn't in your plan for $year, so this entry won't count "
    "toward $year's progress or 3-of-7. It's kept with the practice and "
    'marked "Outside plan years". If the work is part of your plan, update '
    'the plan.';

/// A 2025-onward plan with Brush management limited to [2026], with the
/// clock on Mar 14, 2026, and "Log work" open on Brush management. The
/// date picker starts on Jan 1, 2025 (S01-11 AC4), so 2025 is the year to
/// pick outside the practice's years.
Future<(TestApp, List<PlannedPractice>)> _brushForm(WidgetTester tester) async {
  useTallScreen(tester);
  final (app, _, practices) = await appWithPlan(
    [
      practiceFields(
        'Brush management',
        Activity.habitatControl,
        years: [2026],
      ),
    ],
    startYear: 2025,
    now: DateTime.utc(2026, 3, 14, 12),
  );
  await app.pump(tester);
  await tester.tap(_logWork());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Brush management'));
  await tester.pumpAndSettle();
  return (app, practices);
}

void main() {
  group('QA S02-19 AC10–AC12: a plan with no activities, start to end', () {
    testWidgets(
      'QA S02-19 AC10 AC11 AC12: with nothing ticked, Next on step 3 and step 4 goes on, step 4 shows no missing-practices advice, Review shows the error-level banner, and Save plan saves version 1 with Home\'s "No practices" line',
      (tester) async {
        useTallScreen(tester);
        final app = TestApp();
        final property = await app.addProperty('Home Ranch');
        await app.setLastProperty(property.id);
        final draft = await app.plans.getOrCreateDraft(property.id);
        await app.plans.updateDraft(
          draft.id,
          const PlanVersionsCompanion(
            startYear: Value(2026),
            importStep: Value(3),
          ),
        );
        await app.pump(tester);
        await tapVisible(tester, find.text('Continue'));
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);

        Future<void> next() =>
            tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        await next();
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        // Nothing ticked, so no activity is missing a practice.
        expect(find.byKey(const ValueKey('missing-practices')), findsNothing);
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
              .onPressed,
          isNotNull,
        );
        await next();
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(
          _in(find.byType(CoverageBanner), find.byIcon(Icons.error_outline)),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('missing-practices')), findsNothing);

        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final saved = (await app.plans.getVersions(property.id)).single;
        expect(saved.status.name, 'active');
        expect(saved.activities, isEmpty);
        expect(await app.plans.getDraft(property.id), isNull);
        expect(
          find.text('No practices in your plan for 2026.'),
          findsOneWidget,
        );
      },
    );
  });

  group('QA S02-19 AC17: the entry form', () {
    testWidgets(
      'QA S02-19 AC17: a practice limited to [2026] dated in 2025 shows the advice, a 2026 date clears it, a 2025 date brings it back, and Save keeps the practice and the version in effect (Q87)',
      (tester) async {
        final (app, practices) = await _brushForm(tester);
        expect(_planYearAdvice(), findsNothing);

        await _pick(tester, 'Date', 15, months: -3);
        expect(
          _in(
            _planYearAdvice(),
            find.text(_adviceText('Brush management', 2025)),
          ),
          findsOneWidget,
        );
        expect(
          _in(_planYearAdvice(), find.text('Recommendation')),
          findsOneWidget,
        );

        await _pick(tester, 'Date', 1, months: 3);
        expect(_planYearAdvice(), findsNothing);

        await _pick(tester, 'Date', 15, months: -3);
        expect(_planYearAdvice(), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();

        final entry = (await app.db.select(app.db.logEntries).get()).single;
        expect(entry.startDate, DateTime.utc(2025, 12, 15));
        expect(entry.practiceKey, practices.single.practiceKey);
        // The version in effect on Dec 15, 2025 (the plan runs from 2025).
        // An entry dated before any plan gets null (Q87), but the picker
        // can't offer such a date (it starts on Jan 1 of the oldest start
        // year), so that case is the repository tests'
        // (log_entry_repository_test.dart).
        expect(entry.planVersionId, practices.single.planVersionId);
        expect(find.text('Entry saved'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S02-19 AC17 AC19 AC20: with the advice showing, a range across Dec 31 is still refused with its message and nothing is saved, and the date picker ends today',
      (tester) async {
        final (app, _) = await _brushForm(tester);
        await tapVisible(
          tester,
          find.byKey(const ValueKey('date-range-toggle')),
        );
        await _pick(tester, 'Start date', 15, months: -3);
        expect(_planYearAdvice(), findsOneWidget);
        await _pick(tester, 'End date', 2, months: -2);

        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await tester.pumpAndSettle();
        expect(find.text(rangeAcrossYearsMessage), findsOneWidget);
        expect(await app.db.select(app.db.logEntries).get(), isEmpty);
        expect(appBarText('Log work'), findsOneWidget);

        await tapVisible(tester, find.byKey(const ValueKey('date-End date')));
        final picker = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        // Today is the clock's local date (Mar 14, 2026 in the Americas and
        // UTC; Mar 15 east of UTC+12).
        final now = DateTime.utc(2026, 3, 14, 12).toLocal();
        expect(picker.lastDate, DateTime(now.year, now.month, now.day));
        expect(picker.firstDate, DateTime(2025));
      },
    );

    testWidgets(
      'QA S02-19 AC17: unplanned work, in a year with no plan in effect and in a plan year, gets no plan-year advice',
      (tester) async {
        useTallScreen(tester);
        final (app, _, _) = await appWithPlan(
          [practiceFields('Brush management', Activity.habitatControl)],
          startYear: 2026,
          endYear: 2026,
          now: DateTime.utc(2027, 3, 14, 12),
        );
        await app.pump(tester);
        await tester.tap(_logWork());
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text("Work that isn't in the plan"));
        await tester.tap(find.text('Erosion control'));
        await tester.pumpAndSettle();
        // Mar 14, 2027 (no plan in effect), then Dec 15, 2026 (a plan year).
        expect(_planYearAdvice(), findsNothing);
        await _pick(tester, 'Date', 15, months: -3);
        expect(_planYearAdvice(), findsNothing);
        expect(find.textContaining("isn't in your plan"), findsNothing);
      },
    );
  });

  group('QA S02-17 AC1 on Home in the device\'s time zone', () {
    // The clock gives UTC; Home takes the local date (localToday). Just
    // after midnight UTC is the evening before in America/Chicago, so the
    // expected text follows toLocal(): run once with TZ=America/Chicago.
    for (final instant in [
      DateTime.utc(2026, 10, 1, 3),
      DateTime.utc(2026, 11, 1, 3),
      DateTime.utc(2026, 12, 1, 3),
      DateTime.utc(2027, 1, 1, 3),
    ]) {
      testWidgets(
        'QA S02-17 AC1: at ${instant.toIso8601String()} Home\'s on-track warning follows the local date',
        (tester) async {
          useTallScreen(tester);
          final (app, _, _) = await appWithPlan(fourPractices(), now: instant);
          await app.pump(tester);
          final local = instant.toLocal();
          final warning = find.textContaining('On track:');
          if (local.month < 10) {
            expect(warning, findsNothing, reason: '$local');
            return;
          }
          final left = 13 - local.month == 1
              ? '1 month'
              : '${13 - local.month} months';
          expect(
            find.text(
              'On track: 0 of 7 activities, with $left left in '
              '${local.year}. At least 3 are needed.',
            ),
            findsOneWidget,
            reason: '$local',
          );
        },
      );
    }
  });
}
