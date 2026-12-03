// QA for S04-8 AC4: the 10 point types on small phones, where the open
// Type menu scrolls, and the two types end to end on the map with the
// filter.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/activity_colors.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_symbol.dart';

import 'add_point_test.dart'
    show
        PointTestApp,
        activityField,
        nameField,
        openMap,
        p,
        selectedText,
        typeField;

/// Opens the Type menu, scrolls it to [label] and chooses it.
Future<void> _scrollAndChoose(WidgetTester tester, String label) async {
  await tester.ensureVisible(typeField);
  await tester.pumpAndSettle();
  await tester.tap(typeField);
  await tester.pumpAndSettle();
  // The menu's items far from the chosen one aren't built until scrolled
  // to; the label is in the menu only (the field shows another type).
  await tester.scrollUntilVisible(
    find.text(label).hitTestable(),
    40,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).hitTestable().last);
  await tester.pumpAndSettle();
}

void main() {
  for (final (width, height, scale) in [
    (360.0, 640.0, 1.0),
    (320.0, 568.0, 2.0),
  ]) {
    testWidgets('QA S04-8 AC4: on a ${width.toInt()} x ${height.toInt()} dp '
        'phone at ${scale}x text, the open Type menu scrolls to "Other '
        'point", "Erosion structure" and "Trap", and each can be chosen', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width * 3, height * 3);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final map = PointTestApp();
      await map.property('Rocking R');
      await map.pump(tester);
      await openMap(tester);
      map.surface.longPress(p(30.76, -98.69));
      await tester.pumpAndSettle();

      await _scrollAndChoose(tester, 'Other point');
      expect(selectedText(tester, typeField), 'Other point');

      await _scrollAndChoose(tester, 'Erosion structure');
      expect(selectedText(tester, typeField), 'Erosion structure');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Erosion structure 1',
      );
      expect(selectedText(tester, activityField()), 'Erosion control');

      await _scrollAndChoose(tester, 'Trap');
      expect(selectedText(tester, typeField), 'Trap');
      expect(
        tester.widget<TextFormField>(nameField).controller!.text,
        'Trap 1',
      );
      expect(selectedText(tester, activityField()), 'Predator control');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('QA S04-8 AC3, AC4: stored traps and erosion structures reach '
      'the map with their symbols, pictures and colors, and hiding "Trap" '
      'hides only the traps', (tester) async {
    final map = PointTestApp();
    final property = await map.property('Rocking R');
    await map.addPoint(
      property.id,
      'Trap 1',
      p(30.75, -98.68),
      type: MapFeatureType.trap,
      activity: Activity.predatorControl,
    );
    await map.addPoint(
      property.id,
      'Erosion structure 1',
      p(30.76, -98.69),
      type: MapFeatureType.erosionStructure,
      activity: Activity.erosionControl,
    );
    // A trap with no activity keeps its own picture on the gray disc.
    await map.addPoint(
      property.id,
      'Trap 2',
      p(30.77, -98.70),
      type: MapFeatureType.trap,
      activity: null,
    );
    await map.pump(tester);
    await openMap(tester);

    final points = {
      for (final point in map.surface.scene.points)
        point.featureId: (point.symbol, point.picture.id, point.color),
    };
    expect(points.values.toSet(), {
      (
        MapSymbol.trap,
        'game-icons:box-trap',
        activityColor(Activity.predatorControl),
      ),
      (
        MapSymbol.erosionStructure,
        'game-icons:dam',
        activityColor(Activity.erosionControl),
      ),
      (MapSymbol.trap, 'game-icons:box-trap', noActivityColor),
    });

    await MapFilterStore(map.app.settings)
        .save(property.id, MapFilter(hiddenTypes: [MapFeatureType.trap]));
    await tester.pumpAndSettle();
    expect(
      [for (final point in map.surface.scene.points) point.type],
      [MapFeatureType.erosionStructure],
    );
  });
}
