// S15-8 (docs/design/plan-places.md 2; D105): under the practice editor's
// target, the map's offer and its difference. Neither blocks, and no number
// changes without a tap.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/feature_helpers.dart';

final _offer = find.byKey(const ValueKey('target-use-map'));
final _advice = find.byKey(const ValueKey('target-map-advice'));
final _target = find.widgetWithText(TextFormField, 'Target amount');

String _targetText(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(of: _target, matching: find.byType(TextField)),
    )
    .controller!
    .text;

/// "Home Ranch"'s import draft with food plots of [target] acres, and
/// "North plot" (264.3 acres) chosen for them; the editor open.
Future<(FeatureTestApp, PlannedPractice)> _editor(
  WidgetTester tester, {
  double? target,
  bool chosen = true,
}) async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  final plot = await map.add(
    property.id,
    'North plot',
    rectangle,
    type: MapFeatureType.foodPlot,
  );
  final draft = await map.app.plans.getOrCreateDraft(property.id);
  await map.app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(
      startYear: Value(2026),
      activities: Value([Activity.supplementalFood]),
      importStep: Value(4),
    ),
  );
  final practice = await map.app.plans.addPractice(
    draft.id,
    PracticeFields(
      activity: Activity.supplementalFood,
      description: 'Warm-season food plots',
      unit: PracticeUnit.acres,
      targetAmount: target,
      catalogKey: 'food_plots_warm_season',
    ),
    placeIds: [if (chosen) plot.id],
  );
  await map.pump(tester);
  await pushTo(tester, AppRoutes.editPractice(property.id, practice.id));
  await tester.ensureVisible(_target);
  await tester.pumpAndSettle();
  return (map, practice);
}

Future<double?> _savedTarget(FeatureTestApp map, String id) async =>
    (await (map.db.select(
      map.db.plannedPractices,
    )..where((p) => p.id.equals(id))).getSingle()).targetAmount;

void main() {
  final acres = (areaAcres(rectangle)! * 100).round() / 100;

  testWidgets('S15-8: with no target the map offers its measure; a tap fills '
      'it in, and only Save writes it', (tester) async {
    final (map, practice) = await _editor(tester);
    expect(
      find.descendant(
        of: _offer,
        matching: find.text('Use the map: $acres acres'),
      ),
      findsOneWidget,
    );
    expect(_targetText(tester), isEmpty);
    expect(tester.getSize(_offer).height, greaterThanOrEqualTo(48));

    await tester.tap(_offer);
    await tester.pumpAndSettle();
    expect(_targetText(tester), '$acres');
    expect(_offer, findsNothing);
    expect(_advice, findsNothing);
    expect(await _savedTarget(map, practice.id), isNull);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(await _savedTarget(map, practice.id), acres);
  });

  testWidgets('S15-8: another target shows the difference as advice, which '
      'follows the typing, changes no number and never blocks Save', (
    tester,
  ) async {
    final (map, practice) = await _editor(tester, target: 8);
    expect(_offer, findsNothing);
    expect(
      find.descendant(
        of: _advice,
        matching: find.text(
          'Your plan says 8 acres. The places you chose measure $acres '
          'acres.',
        ),
      ),
      findsOneWidget,
    );
    expect(_targetText(tester), '8');

    await tester.enterText(_target, '$acres');
    await tester.pumpAndSettle();
    expect(_advice, findsNothing);
    // What can't be read as a number is the field's own error.
    await tester.enterText(_target, 'x');
    await tester.pumpAndSettle();
    expect(_advice, findsNothing);
    expect(_offer, findsNothing);
    await tester.enterText(_target, '9');
    await tester.pumpAndSettle();
    expect(_advice, findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Edit practice'), findsNothing);
    expect(await _savedTarget(map, practice.id), 9);
  });

  testWidgets('S15-8: with no place chosen the '
      'map says nothing', (tester) async {
    await _editor(tester, chosen: false);
    expect(_offer, findsNothing);
    expect(_advice, findsNothing);
  });

  testWidgets('S15-8: the offer goes when the unit is no longer the '
      "measure's", (tester) async {
    await _editor(tester);
    expect(_offer, findsOneWidget);
    final unit = find.byType(DropdownButtonFormField<PracticeUnit>);
    await tester.ensureVisible(unit);
    await tester.tap(unit);
    await tester.pumpAndSettle();
    await tester.tap(find.text(PracticeUnit.hours.label).last);
    await tester.pumpAndSettle();
    expect(_offer, findsNothing);
    expect(_advice, findsNothing);
  });

  testWidgets('S15-8: at 320 dp and 2.0x text both fit', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _editor(tester);
    await tester.ensureVisible(_offer);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await tester.tap(_offer);
    await tester.pumpAndSettle();
    await tester.enterText(_target, '8');
    await tester.pumpAndSettle();
    expect(_advice, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
