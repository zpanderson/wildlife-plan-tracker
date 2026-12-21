// S02-23 AC9 (observations 6a-5 and 91): an overdue practice that a
// mid-year version added after its window ended says so, on Home and on
// the Agenda.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';

import '../../support/home_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import '../../support/test_dates.dart';
import '../log/log_work_test.dart' show dateText;

const _addedLabel = 'Window ended May 31, before it was added to your plan';

/// v1 from 2026-01-01 with "Old food plots" (Apr–May) and year-round
/// "Brush management"; v2 from 2026-07-01 adds "Warm-season food plots"
/// (Apr–May). Neither food plot has work. Today is 2026-07-02.
Future<(TestApp, Property, PlannedPractice, PlannedPractice)>
_midYearAddition() async {
  final (app, property, [oldPlots, brush]) = await scheduleApp(
    // QA S08 round 2 (2026-12-21): a local clock, so Jul 2 is today in
    // every zone (test_dates.dart); in UTC it is the same moment.
    now: localMoment(2026, 7, 2),
    practices: [
      windowed('Old food plots', Activity.supplementalFood, 4, 5),
      windowed('Brush management', Activity.habitatControl, 1, 12),
    ],
  );
  // Work under v1, so the edit is saved as a new version.
  await app.logWork(
    propertyId: property.id,
    practice: brush,
    date: DateTime.utc(2026, 3, 10),
  );
  final draft = await app.plans.startEdit(property.id);
  final added = await app.plans.addPractice(
    draft.id,
    windowed('Warm-season food plots', Activity.supplementalFood, 4, 5),
  );
  final saved = await app.plans.saveEdit(
    draft.id,
    effectiveFrom: DateTime.utc(2026, 7, 1),
    changeNote: 'Added warm-season food plots',
  );
  expect(saved.inPlace, isFalse);
  return (app, property, oldPlots, added);
}

void main() {
  testWidgets(
    'S02-23 AC9: Home\'s "Overdue practices" lists a practice v2 added after its Apr–May window with "Window ended May 31, before it was added to your plan" and "Overdue"; v1\'s Apr–May practice reads "Window ended May 31"; tapping opens the log form with today',
    (tester) async {
      useTallScreen(tester);
      final (app, _, oldPlots, added) = await _midYearAddition();
      await app.pump(tester);

      // S08-10 (2026-12-21): Home's one list flags the rows; "Overdue
      // practices" is gone.
      expect(homeFlag(tester, added), 'Overdue');
      expect(
        find.descendant(of: homeRow(added), matching: find.text(_addedLabel)),
        findsOneWidget,
      );
      expect(homeFlag(tester, oldPlots), 'Overdue');
      expect(
        find.descendant(
          of: homeRow(oldPlots),
          matching: find.text('Window ended May 31'),
        ),
        findsOneWidget,
      );

      await tapVisible(tester, homeRow(added));
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Warm-season food plots'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Jul 2, 2026');
    },
  );

  testWidgets(
    'S02-23 AC9: the Agenda\'s "Overdue" shows the same labels, and tapping opens the log form with today',
    (tester) async {
      useTallScreen(tester);
      final (app, property, oldPlots, added) = await _midYearAddition();
      await app.pump(tester);
      await goTo(tester, AppRoutes.agenda(property.id, (year: 2026, month: 7)));

      final section = find.byKey(const ValueKey('agenda-overdue'));
      expect(section, findsOneWidget);
      expect(
        find.descendant(of: section, matching: overdueRow(added)),
        findsOneWidget,
      );
      expect(textsIn(tester, overdueRow(added)), [
        'Warm-season food plots',
        _addedLabel,
        'Overdue',
      ]);
      expect(textsIn(tester, overdueRow(oldPlots)), [
        'Old food plots',
        'Window ended May 31',
        'Overdue',
      ]);

      await tapVisible(tester, overdueRow(added));
      expect(appBarText('Log work'), findsOneWidget);
      expect(find.text('Warm-season food plots'), findsOneWidget);
      expect(dateText(tester, 'Date'), 'Jul 2, 2026');
    },
  );
}
