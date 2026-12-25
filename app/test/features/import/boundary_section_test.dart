// S15-3: the boundary in the wizard's Property step
// (features/import/boundary_section.dart; docs/design/plan-places.md 2, 4.2,
// F6).
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/map/boundary.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geo_point.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geojson.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';
import 'package:wildlife_plan_tracker/features/import/boundary_section.dart';
import 'package:wildlife_plan_tracker/features/import/property_step.dart';
import 'package:wildlife_plan_tracker/features/map/boundary_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/draw_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart' show rectangle;
import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

/// [rectangle]'s acres, as shown and as offered.
const _acres = '264.3';

Finder get _section => find.byKey(const ValueKey('boundary-section'));
Finder get _difference => find.byKey(const ValueKey('boundary-difference'));
Finder _button(String text) => find.widgetWithText(OutlinedButton, text);
final _draw = _button(BoundarySectionTexts.draw);
final _mark = _button(BoundarySectionTexts.mark);
final _use = _button('Use $_acres');
Finder _field(String label) => find.widgetWithText(TextFormField, label);
String _text(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(_field(label)).controller!.text;

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(_field(label));
  await tester.enterText(_field(label), text);
  await tester.pumpAndSettle();
}

/// A property and the wizard over it, with the map's fakes.
class _Wizard {
  _Wizard(this.app, this.property);

  /// An import left at step 2.
  static Future<_Wizard> importing({
    double? totalAcres,
    double? wildlifeAcres,
    AreaGeometry? boundary,
  }) async {
    final app = TestApp();
    final property = await app.seedProperty(
      PropertyFields(
        name: 'Hilltop Ranch',
        totalAcres: totalAcres,
        wildlifeAcres: wildlifeAcres,
      ),
    );
    await app.setLastProperty(property.id);
    if (boundary != null) {
      await app.properties.setBoundary(property.id, boundary);
    }
    final draft = await app.plans.getOrCreateDraft(property.id);
    await app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(importStep: Value(2), startYear: Value(2026)),
    );
    return _Wizard(app, property);
  }

  final TestApp app;
  final Property property;
  final surface = FakeMapSurface();

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        // A new app each time, as after Android closed the last.
        key: UniqueKey(),
        overrides: [
          ...app.overrides,
          ...mapOverrides(
            tiles: FakeTileSource(),
            surface: surface,
            location: FakeLocationService(),
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester) async {
    useTallScreen(tester);
    await pump(tester);
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  }

  /// "Draw boundary", its four corners, "Finish" and "Save".
  Future<void> draw(WidgetTester tester) async {
    await tapVisible(tester, _draw);
    expect(find.byType(DrawScreen), findsOneWidget);
    for (final corner in rectangle.parts.single.outer) {
      surface.tap(corner);
      await tester.pump();
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Finish'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BoundaryFinishSheet),
        matching: find.text('Save'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DrawScreen), findsNothing);
  }

  Future<Property> stored() async =>
      (await app.properties.getById(property.id))!;
}

void main() {
  testWidgets('S15-7 (D103): "Discard import" says the boundary stays, and a '
      'boundary drawn in the import does', (tester) async {
    final wizard = await _Wizard.importing();
    await wizard.open(tester);
    await wizard.draw(tester);
    await tester.tap(find.byTooltip('Show menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard import'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Places you drew and the boundary stay on the map.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 5: Property'), findsNothing);
    expect(await wizard.app.plans.getDraft(wizard.property.id), isNull);
    expect((await wizard.stored()).boundary, toGeoJson(rectangle));
  });

  group('S15-3 in the import', () {
    testWidgets('S15-3: not drawn, it is optional; it is drawn from there, '
        'and "Use" fills the field that Next saves', (tester) async {
      final wizard = await _Wizard.importing(totalAcres: 300);
      await wizard.open(tester);
      expect(find.text(BoundarySectionTexts.optional), findsOneWidget);
      expect(find.text(BoundarySectionTexts.notDrawn), findsOneWidget);
      expect(_difference, findsNothing);
      await _type(tester, 'Total acres', '310');
      await _type(tester, 'Target species', 'Quail');
      await wizard.draw(tester);

      // What was typed is still there, and the boundary is saved.
      expect(_text(tester, 'Total acres'), '310');
      expect(_text(tester, 'Target species'), 'Quail');
      expect(find.text(BoundarySectionTexts.optional), findsNothing);
      expect(
        find.text('Drawn · $_acres acres. Change it on the Map tab.'),
        findsOneWidget,
      );
      expect(
        find.text('Total acres says 310. The boundary measures $_acres.'),
        findsOneWidget,
      );
      expect(_draw, findsNothing);
      expect(_mark, findsNothing);
      expect(readBoundary((await wizard.stored()).boundary).area, rectangle);
      expect((await wizard.stored()).totalAcres, 300);

      await tapVisible(tester, _use);
      expect(_text(tester, 'Total acres'), _acres);
      expect(_difference, findsNothing);
      expect((await wizard.stored()).totalAcres, 300, reason: 'Next saves it');
      await tapVisible(tester, find.text('Next'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final saved = await wizard.stored();
      expect(saved.totalAcres, 264.3);
      expect(readBoundary(saved.boundary).area, rectangle);
    });

    testWidgets('S15-3: without "Use", Next saves the number typed', (
      tester,
    ) async {
      final wizard = await _Wizard.importing(
        totalAcres: 300,
        boundary: rectangle,
      );
      await wizard.open(tester);
      expect(_use, findsOneWidget);
      await tapVisible(tester, find.text('Next'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await wizard.stored()).totalAcres, 300);
    });

    testWidgets('S15-3: Next with no boundary goes on, and writes none', (
      tester,
    ) async {
      final wizard = await _Wizard.importing(totalAcres: 300);
      await wizard.open(tester);
      await tapVisible(tester, find.text('Next'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await wizard.stored()).boundary, isNull);
    });

    testWidgets('S15-3: a drawing left changes nothing', (tester) async {
      final wizard = await _Wizard.importing();
      await wizard.open(tester);
      await tapVisible(tester, _draw);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(BoundarySectionTexts.notDrawn), findsOneWidget);
      expect((await wizard.stored()).boundary, isNull);
    });

    testWidgets('S15-3: "Mark where it is" saves the point, and the section '
        'says so', (tester) async {
      final wizard = await _Wizard.importing();
      await wizard.open(tester);
      await tapVisible(tester, _mark);
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      wizard.surface.surface.controller.move(
        CenterOn(GeoPoint(30.5, -98.5), pointZoom),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.byType(PropertyStep), findsOneWidget);
      expect((await wizard.stored()).mapPoint, isNotNull);
      expect(find.text(BoundarySectionTexts.marked), findsOneWidget);
      expect(_draw, findsOneWidget);
    });

    testWidgets('S15-3: after Android closes the app the boundary is there, '
        'and a number that wasn\'t saved is offered again', (tester) async {
      final wizard = await _Wizard.importing(totalAcres: 300);
      await wizard.open(tester);
      await wizard.draw(tester);
      await tapVisible(tester, _use);
      expect(_difference, findsNothing);
      await wizard.open(tester);
      expect(_text(tester, 'Total acres'), '300');
      expect(find.textContaining('Drawn · $_acres acres'), findsOneWidget);
      expect(_use, findsOneWidget);
    });
  });

  group('S15-3 compares', () {
    testWidgets('S15-3: the line follows the typing: empty, the same, not a '
        'number, and wildlife acres over the boundary', (tester) async {
      final wizard = await _Wizard.importing(boundary: rectangle);
      await wizard.open(tester);
      expect(
        find.text('Total acres is empty. The boundary measures $_acres.'),
        findsOneWidget,
      );
      await _type(tester, 'Total acres', '264.3');
      expect(_difference, findsNothing);
      await _type(tester, 'Total acres', 'about 300');
      expect(find.text('The boundary measures $_acres.'), findsOneWidget);
      await _type(tester, 'Total acres', '1,300');
      await _type(tester, 'Wildlife acres', '280');
      expect(
        find.text(
          'Total acres says 1,300. The boundary measures $_acres. Wildlife '
          'acres (280) is more than that.',
        ),
        findsOneWidget,
      );
      expect(_use, findsNothing, reason: 'it would leave an error');
      await _type(tester, 'Wildlife acres', '200');
      expect(_use, findsOneWidget);
    });

    testWidgets('S15-3: a boundary this version can\'t read is drawn, with '
        'nothing to compare', (tester) async {
      final wizard = await _Wizard.importing(totalAcres: 300);
      await wizard.app.db.customStatement(
        'UPDATE properties SET boundary = ? WHERE id = ?',
        ['{"type":"GeometryCollection","geometries":[]}', wizard.property.id],
      );
      await wizard.open(tester);
      expect(
        find.text("Drawn · Can't be measured. Change it on the Map tab."),
        findsOneWidget,
      );
      expect(_draw, findsNothing);
      expect(_difference, findsNothing);
      await tapVisible(tester, find.text('Next'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
    });

    testWidgets('S15-3: a step opened with an older copy of the property, as '
        'after "Use these", shows the boundary there is', (tester) async {
      final wizard = await _Wizard.importing(totalAcres: 300);
      final before = wizard.property;
      await wizard.app.properties.setBoundary(before.id, rectangle);
      final draft = await wizard.app.plans.getOrCreateDraft(before.id);
      useTallScreen(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: wizard.app.overrides,
          child: MaterialApp(
            home: Scaffold(
              body: PropertyStep(
                draft: draft,
                property: before,
                onBack: () {},
                onNext: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Drawn · $_acres acres'), findsOneWidget);
    });
  });

  testWidgets('S15-3: in Edit plan it is drawn and used the same way, and '
      'the boundary stays when the edit is discarded', (tester) async {
    final plan = await appWithSavedPlan();
    final wizard = _Wizard(plan.app, plan.property);
    useTallScreen(tester);
    await wizard.pump(tester);
    await openEditWizard(tester);
    await nextStep(tester);
    expect(find.text('Step 2 of 5: Property'), findsOneWidget);
    await _type(tester, 'Wildlife acres', '200');
    await wizard.draw(tester);
    expect(
      find.text('Total acres says 1,250. The boundary measures $_acres.'),
      findsOneWidget,
    );
    await tapVisible(tester, _use);
    await tapVisible(tester, find.text('Next'));
    expect((await wizard.stored()).totalAcres, 264.3);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    final after = await wizard.stored();
    expect(readBoundary(after.boundary).area, rectangle);
    expect(after.totalAcres, 264.3);
  });

  for (final drawn in [false, true]) {
    testWidgets('S15-3 (NFR-5): at 320 by 568 dp and 2.0x text the section '
        'fits, with 48 dp buttons one under the other '
        '(${drawn ? 'drawn' : 'not drawn'})', (tester) async {
      final wizard = await _Wizard.importing(
        totalAcres: 300,
        boundary: drawn ? rectangle : null,
      );
      await wizard.open(tester);
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final buttons = drawn ? [_use] : [_draw, _mark];
      for (final button in buttons) {
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        expect(tester.getRect(button).right, lessThanOrEqualTo(320));
      }
      if (!drawn) {
        expect(
          tester.getTopLeft(_mark).dy,
          greaterThan(tester.getBottomLeft(_draw).dy),
        );
      }
      expect(tester.getRect(_section).width, lessThanOrEqualTo(320 - 32));
    });
  }
}
