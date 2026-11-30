// QA round 4, S02-7 re-check of D02-6: on the property step, an empty end
// year the user hasn't reached stays quiet while the start year and "Ongoing
// plan" change, until Next; once reached it follows the start year (AC6).
// The sequences here are the ones the developer's D02-6 tests and QA's
// round 3 test don't run.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/test_app.dart';

const _mEnd = "Enter the plan's end year";
const _mEndBefore = "End year can't be before the start year";

void _screen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 3200);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

String? _error(WidgetTester tester, String label) => tester
    .widget<InputDecorator>(
      find.descendant(of: field(label), matching: find.byType(InputDecorator)),
    )
    .decoration
    .errorText;

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pumpAndSettle();
  await tester.enterText(field(label), text);
  await tester.pumpAndSettle();
}

Future<void> _toggleOngoing(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(SwitchListTile, 'Ongoing plan'));

Future<void> _next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Future<(TestApp, Property)> _step(
  WidgetTester tester, {
  int? startYear,
  int? endYear,
}) async {
  _screen(tester);
  final app = TestApp();
  final property = await app.properties.create(
    const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      importStep: const Value(2),
      startYear: Value(startYear),
      endYear: Value(endYear),
    ),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  return (app, property);
}

void main() {
  testWidgets(
    'QA S02-7 D02-6 re-check: "Ongoing plan" off, on and off again, the end year tapped but not typed, and the start year typed: the empty end year stays quiet until Next',
    (tester) async {
      final (app, property) = await _step(tester);
      await _toggleOngoing(tester);
      await _toggleOngoing(tester);
      expect(field('Plan end year'), findsNothing);
      await _toggleOngoing(tester);
      expect(_error(tester, 'Plan end year'), isNull);

      // Focused, then left, with nothing typed: still not reached.
      await tester.ensureVisible(field('Plan end year'));
      await tester.tap(field('Plan end year'));
      await tester.pumpAndSettle();
      for (final year in ['2', '20', '202', '2026', '2027']) {
        await _type(tester, 'Plan start year', year);
        expect(_error(tester, 'Plan end year'), isNull, reason: year);
      }
      await _toggleOngoing(tester);
      await _toggleOngoing(tester);
      expect(_error(tester, 'Plan end year'), isNull);

      await _next(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(_error(tester, 'Plan end year'), _mEnd);
      expect((await app.draftOf(property.id))!.importStep, 2);

      // With "Ongoing plan" on again, the hidden end year isn't checked, and
      // Next stores an ongoing plan.
      await _toggleOngoing(tester);
      await _next(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final draft = (await app.draftOf(property.id))!;
      expect(draft.startYear, 2027);
      expect(draft.endYear, isNull);
    },
  );

  testWidgets(
    'QA S02-7 AC6 (D02-6 re-check): a saved end year is reached already, so it follows the start year as the user types it, both ways',
    (tester) async {
      // Today is 2026-11-28 in TestApp, so start years run to 2027.
      final (app, property) = await _step(
        tester,
        startYear: 2025,
        endYear: 2026,
      );
      expect(_error(tester, 'Plan end year'), isNull);
      await _type(tester, 'Plan start year', '2027');
      expect(_error(tester, 'Plan end year'), _mEndBefore);
      await _type(tester, 'Plan start year', '2026');
      expect(_error(tester, 'Plan end year'), isNull);
      await _type(tester, 'Plan start year', '2027');
      expect(_error(tester, 'Plan end year'), _mEndBefore);
      // A cleared or invalid start year: nothing to compare with.
      await _type(tester, 'Plan start year', '');
      expect(_error(tester, 'Plan end year'), isNull);
      await _type(tester, 'Plan start year', '2028');
      expect(_error(tester, 'Plan end year'), isNull);
      await _type(tester, 'Plan start year', '2027');
      expect(_error(tester, 'Plan end year'), _mEndBefore);
      await _type(tester, 'Plan end year', '2027');
      expect(_error(tester, 'Plan end year'), isNull);
      await _next(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final draft = (await app.draftOf(property.id))!;
      expect((draft.startYear, draft.endYear), (2027, 2027));
    },
  );
}
