// Shared setup for widget tests of the Agenda and Home's schedule sections
// (S02-18): a plan with timing windows, an injected clock of 2026-12-10,
// and finders for agenda and overdue rows.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/core/widgets/status_pill.dart';

import 'test_app.dart';

/// 2026-12-10 at 15:00 UTC: Dec 10 in UTC and in Central time.
final dec10 = DateTime.utc(2026, 12, 10, 15);

/// [description] under [activity] with the window [start]–[end].
PracticeFields windowed(
  String description,
  Activity activity,
  int start,
  int end, {
  PracticeUnit unit = PracticeUnit.each,
  double? target,
  List<int> years = const [],
}) => PracticeFields(
  activity: activity,
  description: description,
  unit: unit,
  targetAmount: target,
  years: years,
  window: TimingWindow(start, end),
);

/// The schedule practices, in plan order:
/// 0. Prescribed burning (Habitat control, Dec–Mar, 200 acres)
/// 1. Brush management (Habitat control, Aug–Feb, 60 acres)
/// 2. Water source checks (Supplemental water, May–Sep): overdue in Dec
/// 3. Cool-season food plots (Supplemental food, Sep–Oct, 5 acres):
///    overdue in Dec
/// 4. Feeders and mineral supplements (Supplemental food, Jan–Dec)
/// 5. Harvest records (Census, Nov–Jan)
/// 6. Nest box setup (Supplemental shelter, Jan–Feb): overdue in Dec
List<PracticeFields> schedulePractices() => [
  windowed(
    'Prescribed burning',
    Activity.habitatControl,
    12,
    3,
    unit: PracticeUnit.acres,
    target: 200,
  ),
  windowed(
    'Brush management',
    Activity.habitatControl,
    8,
    2,
    unit: PracticeUnit.acres,
    target: 60,
  ),
  windowed('Water source checks', Activity.supplementalWater, 5, 9),
  windowed(
    'Cool-season food plots',
    Activity.supplementalFood,
    9,
    10,
    unit: PracticeUnit.acres,
    target: 5,
  ),
  windowed('Feeders and mineral supplements', Activity.supplementalFood, 1, 12),
  windowed('Harvest records', Activity.census, 11, 1),
  windowed('Nest box setup', Activity.supplementalShelter, 1, 2),
];

/// "Home Ranch", current, with a saved plan of [practices] (default
/// [schedulePractices]) from [startYear], and the clock at [now] (default
/// [dec10]).
Future<(TestApp, Property, List<PlannedPractice>)> scheduleApp({
  List<PracticeFields>? practices,
  int startYear = 2026,
  int? endYear,
  DateTime? now,
}) async {
  final app = TestApp(now: now ?? dec10);
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(
    property.id,
    startYear: startYear,
    endYear: endYear,
    practices: practices ?? schedulePractices(),
  );
  return (app, property, added);
}

/// The agenda row of [practice] in [month] of [year].
Finder agendaRow(PlannedPractice practice, int year, int month) =>
    find.byKey(ValueKey('agenda-$year-$month-${practice.practiceKey}'));

/// Home's "Scheduled in …" row of [practice].
Finder scheduledRow(PlannedPractice practice) =>
    find.byKey(ValueKey('scheduled-${practice.practiceKey}'));

/// The overdue row of [practice], on the Agenda or Home.
Finder overdueRow(PlannedPractice practice) =>
    find.byKey(ValueKey('overdue-${practice.practiceKey}'));

/// S08-10 (2026-12-21): [practice]'s row on Home's one practice list,
/// which replaced "Scheduled in …" and "Overdue practices".
Finder homeRow(PlannedPractice practice) =>
    find.byKey(ValueKey('practice-${practice.practiceKey}'));

/// The flag on [practice]'s Home row, "Overdue" or "Due now", or null.
String? homeFlag(WidgetTester tester, PlannedPractice practice) {
  final flag = find.byKey(ValueKey('practice-flag-${practice.practiceKey}'));
  if (flag.evaluate().isEmpty) return null;
  return tester.widget<StatusPill>(flag).label;
}

/// The router of the app on screen.
GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).first));

/// The location of the top screen, pushed or not.
String locationOf(WidgetTester tester) {
  final configuration = routerOf(tester).routerDelegate.currentConfiguration;
  if (configuration.isEmpty) return configuration.uri.toString();
  final last = configuration.last;
  return last is ImperativeRouteMatch
      ? last.matches.uri.toString()
      : configuration.uri.toString();
}

/// Opens [location] with `go`, as a notification would, and settles.
Future<void> goTo(WidgetTester tester, String location) async {
  routerOf(tester).go(location);
  await tester.pumpAndSettle();
}

/// Opens [location] with `push`, on top of the current screen, and
/// settles. The push's result (when the screen closes) isn't awaited.
Future<void> pushTo(WidgetTester tester, String location) async {
  unawaited(routerOf(tester).push<Object?>(location));
  await tester.pumpAndSettle();
}

/// The top of [finder] on screen.
double topOf(WidgetTester tester, Finder finder) =>
    tester.getTopLeft(finder).dy;
