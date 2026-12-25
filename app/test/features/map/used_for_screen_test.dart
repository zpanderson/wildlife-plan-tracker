// S15-5: "Used for" on the Map tab's form and on the place's sheet
// (docs/design/plan-places.md 2, 4.5; row P5).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart'
    show PracticeFields;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart'
    show FeatureSheet;
import 'package:wildlife_plan_tracker/features/map/used_for_screen.dart';

import '../../support/feature_helpers.dart';
import '../../support/used_for_helpers.dart';

const _warm = 'Warm-season food plots';
const _cool = 'Cool-season food plots';
const _grazing = 'Prescribed grazing';
const _oneThisYear = 'Harvest records';

PracticeFields _fields(
  String description,
  Activity activity, {
  String? catalogKey,
  PracticeUnit unit = PracticeUnit.acres,
}) => PracticeFields(
  activity: activity,
  description: description,
  unit: unit,
  catalogKey: catalogKey,
);

/// "Home Ranch" with two food plot practices, grazing, and records with no
/// place, and one food plot, "North plot".
Future<(FeatureTestApp, Property, Map<String, String>, StoredMapFeature)>
_ranch() async {
  final map = FeatureTestApp();
  final property = await map.property('Home Ranch');
  final (_, practices) = await map.app.addPlan(
    property.id,
    startYear: 2025,
    practices: [
      // Counted, so it picks no places: in acres its own words would.
      _fields(_grazing, Activity.habitatControl, unit: PracticeUnit.each),
      _fields(
        _warm,
        Activity.supplementalFood,
        catalogKey: 'food_plots_warm_season',
      ),
      _fields(
        _cool,
        Activity.supplementalFood,
        catalogKey: 'food_plots_cool_season',
      ),
      _fields(_oneThisYear, Activity.census, unit: PracticeUnit.each),
    ],
  );
  final plot = await map.add(
    property.id,
    'North plot',
    rectangle,
    type: MapFeatureType.foodPlot,
    activity: Activity.supplementalFood,
  );
  return (
    map,
    property,
    {for (final p in practices) p.description: p.practiceKey},
    plot,
  );
}

Future<void> _save(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, FeatureFormTexts.save));
  await tester.pumpAndSettle();
}

final _sheet = find.byType(FeatureSheet);

Finder appBarText(String text) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(text));

Future<void> openFeature(
  WidgetTester tester,
  FeatureTestApp map,
  String id,
) async {
  map.surface.tapFeature(id);
  await tester.pumpAndSettle();
}

Future<void> tapSheetButton(WidgetTester tester, String label) async {
  final button = find.descendant(of: _sheet, matching: find.text(label));
  await tester.scrollUntilVisible(
    button,
    100,
    scrollable: find
        .descendant(of: _sheet, matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> scrollSheetToTop(WidgetTester tester) async {
  tester
      .state<ScrollableState>(
        find.descendant(of: _sheet, matching: find.byType(Scrollable)).first,
      )
      .position
      .jumpTo(0);
  await tester.pumpAndSettle();
}

final _line = find.byKey(const ValueKey('feature-sheet-practice'));

void main() {
  testWidgets('S15-5: several practices, across activities, are ticked and '
      'saved, and the sheet names them on one line', (tester) async {
    final (map, property, keys, plot) = await _ranch();
    await map.pump(tester);
    await openMapTab(tester);
    await openFeature(tester, map, plot.id);
    expect(_line, findsNothing);

    await tapSheetButton(tester, 'Edit');
    expect(usedForText(tester), UsedForTexts.none);
    await tapUsedFor(tester, [_cool, _grazing, _warm]);
    expect(usedForText(tester), '$_grazing, $_warm, $_cool');
    // Nothing is written before Save.
    expect(await map.usedFor(property.id, plot.id), isEmpty);
    await _save(tester);

    expect(await map.usedFor(property.id, plot.id), {
      keys[_warm],
      keys[_cool],
      keys[_grazing],
    });
    expect((await map.row(plot.id)).activity, Activity.supplementalFood);
    await scrollSheetToTop(tester);
    expect(
      find.descendant(
        of: _line,
        matching: find.text('Used for $_grazing, $_warm, $_cool'),
      ),
      findsOneWidget,
    );
  });

  testWidgets("S15-5: the list has the type's practices first, then \"Other "
      'practices", each with its activity; the back arrow keeps the choice as '
      'it was', (tester) async {
    final (map, property, keys, plot) = await _ranch();
    await map.uses.setPractices(property.id, plot.id, {keys[_warm]!});
    await map.pump(tester);
    await openMapTab(tester);
    await openFeature(tester, map, plot.id);
    await tapSheetButton(tester, 'Edit');
    await openUsedFor(tester);

    double top(Finder finder) => tester.getTopLeft(finder).dy;
    final order = [
      top(usedForTile(_warm)),
      top(usedForTile(_cool)),
      top(find.text(UsedForTexts.otherPractices)),
      top(usedForTile(_grazing)),
      top(usedForTile(_oneThisYear)),
    ];
    expect(order, [...order]..sort());
    expect(find.text(UsedForTexts.notInPlan), findsNothing);
    bool ticked(String name) =>
        tester.widget<CheckboxListTile>(usedForTile(name)).value!;
    expect([ticked(_warm), ticked(_cool)], [true, false]);
    expect(
      find.descendant(
        of: usedForTile(_grazing),
        matching: find.text(Activity.habitatControl.label),
      ),
      findsOneWidget,
    );

    await tester.tap(usedForTile(_cool));
    await tester.pumpAndSettle();
    expect(ticked(_cool), isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(usedForText(tester), _warm);
  });

  testWidgets('S15-5: with another type its own practices come first, and a '
      'change of activity or type keeps the choice', (tester) async {
    final (map, property, keys, plot) = await _ranch();
    await map.uses.setPractices(property.id, plot.id, {keys[_warm]!});
    await map.pump(tester);
    await openMapTab(tester);
    await openFeature(tester, map, plot.id);
    await tapSheetButton(tester, 'Edit');
    final type = find.byKey(const ValueKey('feature-type'));
    await tester.ensureVisible(type);
    await tester.tap(type);
    await tester.pumpAndSettle();
    await tester.tap(find.text(MapFeatureType.brushTreatment.label).last);
    await tester.pumpAndSettle();
    expect(usedForText(tester), _warm);
    await openUsedFor(tester);
    // No practice of the plan picks the type: one list, no heading.
    expect(find.text(UsedForTexts.otherPractices), findsNothing);
    expect(usedForTile(_warm), findsOneWidget);
  });

  testWidgets('S15-5: a practice the plan dropped is listed by itself and '
      'can be unticked; without a plan the list says so', (tester) async {
    final map = FeatureTestApp();
    final property = await map.property('Home Ranch');
    final (_, practices) = await map.app.addPlan(
      property.id,
      startYear: 2020,
      endYear: 2024,
      practices: [_fields(_warm, Activity.supplementalFood)],
    );
    final plot = await map.add(
      property.id,
      'North plot',
      rectangle,
      type: MapFeatureType.foodPlot,
      practiceKey: practices.single.practiceKey,
    );
    await map.pump(tester);
    await openMapTab(tester);
    await openFeature(tester, map, plot.id);
    await tapSheetButton(tester, 'Edit');
    expect(usedForText(tester), "$_warm (not in this year's plan)");
    await openUsedFor(tester);
    expect(find.text(UsedForTexts.noPlan), findsOneWidget);
    expect(find.text(UsedForTexts.notInPlan), findsOneWidget);
    await tester.tap(usedForTile(_warm));
    await tester.pumpAndSettle();
    expect(usedForTile(_warm), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('used-for-done')));
    await tester.pumpAndSettle();
    await _save(tester);
    expect(await map.usedFor(property.id, plot.id), isEmpty);
  });

  testWidgets('S15-5: a new place is saved with what it is used for', (
    tester,
  ) async {
    final (map, property, keys, _) = await _ranch();
    await map.pump(tester);
    await openMapTab(tester);
    await pushTo(
      tester,
      AppRoutes.newMapFeature(
        property.id,
        geometry: toGeoJson(PointGeometry(gp(30.75, -98.67))),
      ),
    );
    await tester.pumpAndSettle();
    final type = find.byKey(const ValueKey('feature-type'));
    await tester.tap(type);
    await tester.pumpAndSettle();
    await tester.tap(find.text(MapFeatureType.nestBox.label).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Box 1');
    await tapUsedFor(tester, [_grazing, _oneThisYear]);
    await _save(tester);
    final box = (await map.db.select(map.db.mapFeatures).get()).singleWhere(
      (row) => row.name == 'Box 1',
    );
    expect(await map.usedFor(property.id, box.id), {
      keys[_grazing],
      keys[_oneThisYear],
    });
  });

  group('S15-5: "Log work here"', () {
    for (final (name, used, form) in [
      ('one practice opens its form', [_warm], true),
      ('several open "Pick a practice"', [_warm, _cool], false),
      ('none opens "Pick a practice"', <String>[], false),
    ]) {
      testWidgets('S15-5: $name', (tester) async {
        final (map, property, keys, plot) = await _ranch();
        await map.uses.setPractices(property.id, plot.id, {
          for (final practice in used) keys[practice]!,
        });
        await map.pump(tester);
        await openMapTab(tester);
        await openFeature(tester, map, plot.id);
        await tapSheetButton(tester, 'Log work here');
        expect(appBarText('Log work'), form ? findsOneWidget : findsNothing);
        expect(
          appBarText('Pick a practice'),
          form ? findsNothing : findsOneWidget,
        );
      });
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('S15-5: at 320 dp and 2.0x text the field and the list fit, '
        'with 48 dp targets (${brightness.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final (map, property, keys, plot) = await _ranch();
      await map.uses.setPractices(property.id, plot.id, {
        for (final name in [_warm, _cool, _grazing]) keys[name]!,
      });
      await map.pump(tester);
      await openMapTab(tester);
      await pushTo(tester, AppRoutes.editMapFeature(plot.id));
      await tester.pumpAndSettle();
      await tester.ensureVisible(usedForField);
      await tester.pumpAndSettle();
      expect(tester.getSize(usedForField).height, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await openUsedFor(tester);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
