// Shared setup for widget tests of Home's dashboard (S01-10) and logging
// work (S01-11): a property with a saved plan, the year button and finders
// for dashboard rows.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import 'test_app.dart';

/// A 540 x 2400 screen, so the whole dashboard is built.
void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 4800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// "Home Ranch", current, with a saved plan holding [practices].
Future<(TestApp, Property, List<PlannedPractice>)> appWithPlan(
  List<PracticeFields> practices, {
  int startYear = 2026,
  int? endYear,
  DateTime? now,
}) async {
  final app = TestApp(now: now);
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(
    property.id,
    startYear: startYear,
    endYear: endYear,
    practices: practices,
  );
  return (app, property, added);
}

/// The four practices of S01-10 AC2: brush (60 acres), hogs (10 head),
/// water checks and spotlight counts (no targets).
List<PracticeFields> fourPractices() => [
  practiceFields('Brush management', Activity.habitatControl, target: 60),
  practiceFields(
    'Feral hog control',
    Activity.predatorControl,
    unit: PracticeUnit.head,
    target: 10,
  ),
  practiceFields(
    'Water source checks',
    Activity.supplementalWater,
    unit: PracticeUnit.each,
  ),
  practiceFields('Spotlight counts', Activity.census, unit: PracticeUnit.each),
];

/// AC2's data in [year]: brush and water Done, spotlight In progress, hogs
/// Not started.
Future<void> logAc2Data(
  TestApp app,
  Property property,
  List<PlannedPractice> practices,
  int year,
) async {
  final [brush, _, water, spotlight] = practices;
  await app.logWork(
    propertyId: property.id,
    practice: brush,
    date: DateTime.utc(year, 3, 1),
    amount: 60,
  );
  await app.completions.markDone(property.id, water.practiceKey, year);
  await app.logWork(
    propertyId: property.id,
    practice: spotlight,
    date: DateTime.utc(year, 8, 15),
  );
}

Finder yearButton() => find.byTooltip('Year');

Future<void> chooseYear(WidgetTester tester, int year) async {
  await tester.tap(yearButton());
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(PopupMenuItem<int>, '$year'));
  await tester.pumpAndSettle();
}

Finder threeOfSevenCard() => find.byKey(const ValueKey('three-of-seven'));

Finder activityRow(Activity activity) =>
    find.byKey(ValueKey('activity-state-${activity.name}'));

/// The texts of [finder]'s descendants, in tree order.
List<String?> textsIn(WidgetTester tester, Finder finder) => tester
    .widgetList<Text>(find.descendant(of: finder, matching: find.byType(Text)))
    .map((t) => t.data)
    .toList();

Finder practiceRow(PlannedPractice practice) =>
    find.byKey(ValueKey('practice-${practice.practiceKey}'));

Finder inRow(PlannedPractice practice, Finder finder) =>
    find.descendant(of: practiceRow(practice), matching: finder);

Finder navTab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
