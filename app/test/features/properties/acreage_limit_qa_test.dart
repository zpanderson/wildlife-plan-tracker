// QA round 5, S02-8 AC2–AC4 as built: "Wildlife acres can't be more than
// total acres" and "Enter the total acres" are blocking errors (PLN-14, NFR-15
// as refined on 2026-11-30), checked as the user types, on the property form
// and the import wizard's property step. Fixture ecoregion data (TestApp's).
// Reads use plain queries.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';

import '../../support/source_links.dart';
import '../../support/test_app.dart';

const _cant = "Wildlife acres can't be more than total acres";
const _required = 'Enter the total acres';

void _screen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

String? _errorOf(WidgetTester tester, String label) => tester
    .widget<InputDecorator>(
      find.descendant(of: field(label), matching: find.byType(InputDecorator)),
    )
    .decoration
    .errorText;

({String? total, String? wildlife}) _errors(WidgetTester tester) => (
  total: _errorOf(tester, 'Total acres'),
  wildlife: _errorOf(tester, 'Wildlife acres'),
);

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pumpAndSettle();
  await tester.enterText(field(label), text);
  await tester.pumpAndSettle();
}

/// The error [text] under the field [label] is drawn in the theme's error
/// color, as an error and not advice: the field shows no "Recommendation"
/// label, no source link and no advice while it has the error. (The other
/// acreage field may show the minimum note meanwhile.)
void _expectBlockingError(WidgetTester tester, String label, String text) {
  final shown = find.descendant(of: field(label), matching: find.text(text));
  expect(shown, findsOneWidget, reason: '$label: $text');
  final color = tester.renderObject<RenderParagraph>(shown).text.style?.color;
  expect(color, Theme.of(tester.element(shown)).colorScheme.error);
  for (final type in [AdviceView, TextButton, Icon]) {
    expect(
      find.descendant(of: field(label), matching: find.byType(type)),
      findsNothing,
      reason: '$label: $type',
    );
  }
  expect(
    find.descendant(of: field(label), matching: find.text(recommendationLabel)),
    findsNothing,
  );
}

Future<void> _openEditForm(TestApp app, WidgetTester tester) async {
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  expect(appBarText('Edit property'), findsOneWidget);
}

Future<void> _openStep(
  TestApp app,
  WidgetTester tester,
  Property property,
) async {
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(importStep: Value(2), startYear: Value(2026)),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
}

Future<void> _save(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> _next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

void main() {
  testWidgets(
    'QA S02-8 AC2: on "Add property", 900 over 800 shows the error in the error color as the user types; the total moving above and below it clears and brings it back; an empty total is required; Save stores nothing until both are right',
    (tester) async {
      _screen(tester);
      final app = TestApp();
      await app.pump(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Add property'));
      await tester.pumpAndSettle();
      expect(appBarText('Add property'), findsOneWidget);

      await _type(tester, 'Name', 'Ranch');
      await _type(tester, 'Total acres', '800');
      expect(_errors(tester), (total: null, wildlife: null));
      await _type(tester, 'Wildlife acres', '900');
      expect(_errors(tester), (total: null, wildlife: _cant));
      _expectBlockingError(tester, 'Wildlife acres', _cant);

      await _type(tester, 'Total acres', '1,000');
      expect(_errors(tester), (total: null, wildlife: null));
      await _type(tester, 'Total acres', '899.99');
      expect(_errors(tester), (total: null, wildlife: _cant));
      await _type(tester, 'Total acres', '900');
      expect(_errors(tester), (total: null, wildlife: null));
      await _type(tester, 'Total acres', '');
      expect(_errors(tester), (total: _required, wildlife: null));
      _expectBlockingError(tester, 'Total acres', _required);

      await _save(tester);
      expect(appBarText('Add property'), findsOneWidget);
      expect(_errors(tester), (total: _required, wildlife: null));
      expect(await app.properties.getAll(), isEmpty);

      await _type(tester, 'Total acres', '800');
      await _save(tester);
      expect(appBarText('Add property'), findsOneWidget);
      expect(_errors(tester), (total: null, wildlife: _cant));
      expect(await app.properties.getAll(), isEmpty);

      await _type(tester, 'Wildlife acres', '800');
      expect(_errors(tester), (total: null, wildlife: null));
      await _save(tester);
      expect(appBarText('Add property'), findsNothing);
      final saved = (await app.properties.getAll()).single;
      expect((saved.totalAcres, saved.wildlifeAcres), (800, 800));
    },
  );

  testWidgets(
    'QA S02-8 AC2: typing wildlife acres before the total shows "Enter the total acres" at once; clearing wildlife acres clears it',
    (tester) async {
      _screen(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      await _openEditForm(app, tester);

      await _type(tester, 'Wildlife acres', '50');
      expect(_errors(tester), (total: _required, wildlife: null));
      _expectBlockingError(tester, 'Total acres', _required);
      await _type(tester, 'Wildlife acres', '');
      expect(_errors(tester), (total: null, wildlife: null));
      await _save(tester);
      expect(appBarText('Edit property'), findsNothing);
      final stored = (await app.properties.getById(property.id))!;
      expect((stored.totalAcres, stored.wildlifeAcres), (null, null));
    },
  );

  testWidgets(
    'QA S02-8 AC2 (S02-19 AC8): with the minimum note showing, the limit\'s error replaces it while it shows, and the note and its source link come back once the total is raised',
    (tester) async {
      _screen(tester);
      final app = TestApp();
      final property = await app.properties.create(
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 10,
          ecoregion: 'Blackland Prairies',
          ecoregionKey: 'blackland_prairies',
        ),
      );
      await app.setLastProperty(property.id);
      await _openEditForm(app, tester);

      await _type(tester, 'Wildlife acres', '12');
      expect(_errors(tester), (total: null, wildlife: _cant));
      _expectBlockingError(tester, 'Wildlife acres', _cant);
      await _save(tester);
      expect(appBarText('Edit property'), findsOneWidget);
      expect(
        (await app.properties.getById(property.id))!.wildlifeAcres,
        isNull,
      );

      await _type(tester, 'Total acres', '20');
      expect(_errors(tester), (total: null, wildlife: null));
      expect(
        find.descendant(
          of: field('Wildlife acres'),
          matching: find.byKey(const ValueKey('acreage-notice')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: field('Wildlife acres'),
          matching: sourceLinkContaining(
            'Source: Guidelines for Qualification',
          ),
        ),
        findsOneWidget,
      );
      await _save(tester);
      final stored = (await app.properties.getById(property.id))!;
      expect((stored.totalAcres, stored.wildlifeAcres), (20, 12));
    },
  );

  testWidgets(
    'QA S02-8 AC3: on the property step, both errors show as the user types, Next stays on the step and stores nothing while either shows, and equal acres advance',
    (tester) async {
      _screen(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch');
      await app.setLastProperty(property.id);
      await _openStep(app, tester, property);
      final before = (await app.properties.getById(property.id))!;

      await _type(tester, 'Wildlife acres', '50');
      expect(_errors(tester), (total: _required, wildlife: null));
      _expectBlockingError(tester, 'Total acres', _required);
      await _next(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);

      await _type(tester, 'Total acres', '40');
      expect(_errors(tester), (total: null, wildlife: _cant));
      _expectBlockingError(tester, 'Wildlife acres', _cant);
      await _next(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);

      await _type(tester, 'Total acres', '1,250');
      await _type(tester, 'Wildlife acres', '1,250.01');
      expect(_errors(tester), (total: null, wildlife: _cant));
      await _next(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      final unchanged = (await app.properties.getById(property.id))!;
      expect(
        (unchanged.totalAcres, unchanged.wildlifeAcres, unchanged.updatedAt),
        (null, null, before.updatedAt),
      );

      await _type(tester, 'Wildlife acres', '1,250');
      expect(_errors(tester), (total: null, wildlife: null));
      await _next(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final stored = (await app.properties.getById(property.id))!;
      expect((stored.totalAcres, stored.wildlifeAcres), (1250, 1250));
    },
  );

  testWidgets(
    'QA S02-8 AC4: a Sprint 1 property with 50 wildlife acres and no total: focusing the fields shows nothing; changing the total checks both at once; Save then stores the fixed values',
    (tester) async {
      _screen(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch', wildlifeAcres: 50);
      await app.setLastProperty(property.id);
      await _openEditForm(app, tester);
      expect(_errors(tester), (total: null, wildlife: null));

      // Moving through the fields without typing changes nothing.
      for (final label in ['Total acres', 'Wildlife acres', 'Name']) {
        await tester.ensureVisible(field(label));
        await tester.pumpAndSettle();
        await tester.tap(field(label));
        await tester.pumpAndSettle();
      }
      expect(_errors(tester), (total: null, wildlife: null));

      await _type(tester, 'Total acres', '40');
      expect(_errors(tester), (total: null, wildlife: _cant));
      await _type(tester, 'Total acres', '');
      expect(_errors(tester), (total: _required, wildlife: null));
      await _save(tester);
      expect(appBarText('Edit property'), findsOneWidget);
      expect(
        (await app.properties.getById(property.id))!.updatedAt,
        property.updatedAt,
      );

      await _type(tester, 'Total acres', '50');
      expect(_errors(tester), (total: null, wildlife: null));
      await _save(tester);
      expect(appBarText('Edit property'), findsNothing);
      final stored = (await app.properties.getById(property.id))!;
      expect((stored.totalAcres, stored.wildlifeAcres), (50, 50));
    },
  );

  testWidgets(
    'QA S02-8 AC3 AC4: on the property step, the same Sprint 1 property opens with no error; Next shows "Enter the total acres" and stays',
    (tester) async {
      _screen(tester);
      final app = TestApp();
      final property = await app.addProperty('Home Ranch', wildlifeAcres: 50);
      await app.setLastProperty(property.id);
      await _openStep(app, tester, property);
      expect(_errors(tester), (total: null, wildlife: null));

      await _next(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(_errors(tester), (total: _required, wildlife: null));
      _expectBlockingError(tester, 'Total acres', _required);
      expect(
        (await app.properties.getById(property.id))!.updatedAt,
        property.updatedAt,
      );

      // A Sprint 1 property with wildlife acres over its total.
      await _type(tester, 'Total acres', '40');
      expect(_errors(tester), (total: null, wildlife: _cant));
      await _next(tester);
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
    },
  );
}
