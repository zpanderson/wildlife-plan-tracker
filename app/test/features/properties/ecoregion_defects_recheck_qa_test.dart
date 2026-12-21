// QA round 3 for S02-6: the re-check of D02-4 (the contrast of "The
// ecoregion list couldn't be loaded.") and D02-5 (a saved ecoregion key the
// data doesn't have). These tests leave out the county suggestions, whose
// criteria (AC6–AC8, AC12) are being rewritten and are re-checked later.
import 'dart:async';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

const _failed = "The ecoregion list couldn't be loaded.";

String _savedAs(String name) =>
    'Saved as "$name". Choose an ecoregion from the list.';

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

TestApp _failingData() => TestApp(
  ecoregionData: () =>
      Future<EcoregionData>.error(const FormatException('no ecoregions.json')),
);

Future<(TestApp, Property)> _editForm(
  WidgetTester tester,
  PropertyFields fields, {
  TestApp? app,
}) async {
  _tallScreen(tester);
  final testApp = app ?? TestApp();
  final property = await testApp.properties.create(fields);
  await testApp.setLastProperty(property.id);
  await testApp.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  expect(appBarText('Edit property'), findsOneWidget);
  return (testApp, property);
}

Future<(TestApp, Property)> _propertyStep(
  WidgetTester tester,
  PropertyFields fields, {
  TestApp? app,
}) async {
  _tallScreen(tester);
  final testApp = app ?? TestApp();
  final property = await testApp.properties.create(fields);
  await testApp.setLastProperty(property.id);
  final draft = await testApp.plans.getOrCreateDraft(property.id);
  await testApp.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(importStep: Value(2), startYear: Value(2026)),
  );
  await testApp.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  return (testApp, property);
}

Future<void> _guidelines(WidgetTester tester, String screen) async {
  for (final guideline in [androidTapTargetGuideline, textContrastGuideline]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(tester, meetsGuideline(guideline), reason: screen);
    } finally {
      handle.dispose();
    }
  }
}

/// The Ecoregion field's decorator.
InputDecorator _ecoregionDecorator(WidgetTester tester) =>
    tester.widget<InputDecorator>(
      find
          .ancestor(
            of: find.text('Ecoregion'),
            matching: find.byType(InputDecorator),
          )
          .first,
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  group('QA S02-6 D02-4 re-check', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S02-6 D02-4: on the form and the property step the message is in onSurfaceVariant, not the disabled color, and passes both guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          for (final (screen, open) in [
            ('Edit property', _editForm),
            ('property step', _propertyStep),
          ]) {
            await open(
              tester,
              const PropertyFields(
                name: 'Home Ranch',
                ecoregion: 'Edwards Plateau',
              ),
              app: _failingData(),
            );
            final message = find.text(_failed);
            expect(message, findsOneWidget, reason: screen);
            final decorator = _ecoregionDecorator(tester);
            expect(decorator.decoration.enabled, isTrue, reason: screen);
            final scheme = Theme.of(tester.element(message)).colorScheme;
            final shown = tester.renderObject<RenderParagraph>(message);
            expect(
              shown.text.style?.color,
              scheme.onSurfaceVariant,
              reason: '$screen: the helper color',
            );
            // The saved text still shows, in the normal text color.
            final saved = find.descendant(
              of: find.byWidget(decorator),
              matching: find.text('Edwards Plateau'),
            );
            expect(saved, findsOneWidget, reason: screen);
            await _guidelines(tester, '$screen, list failed ($brightness)');

            // Nothing in it can be tapped: no menu, no error.
            await tester.tap(find.text('Edwards Plateau'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.byType(DropdownButton<String>), findsNothing);
            await tester.pumpWidget(const SizedBox());
          }
        },
      );
    }

    testWidgets(
      'QA S02-6 D02-4: while the list is loading, "Loading…" shows with no message and nothing to tap, then the dropdown',
      (tester) async {
        final data = Completer<EcoregionData>();
        final (_, _) = await _editForm(
          tester,
          const PropertyFields(name: 'Home Ranch'),
          app: TestApp(ecoregionData: () => data.future),
        );
        expect(find.text('Loading…'), findsOneWidget);
        expect(find.text(_failed), findsNothing);
        expect(find.byType(DropdownButton<String>), findsNothing);
        await _guidelines(tester, 'Edit property, list loading');
        data.completeError(const FormatException('late failure'));
        await tester.pumpAndSettle();
        expect(find.text(_failed), findsOneWidget);
        expect(find.text('Not set'), findsOneWidget);
      },
    );
  });

  group('QA S02-6 D02-5 re-check', () {
    testWidgets(
      'QA S02-6 D02-5: on the property step, an unknown saved key shows "Not set" with "Saved as", and Next keeps the saved name and key',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Llano Uplift',
            ecoregionKey: 'llano_uplift',
          ),
        );
        expect(tester.takeException(), isNull);
        expect(ecoregionValue(tester), '');
        expect(find.text(_savedAs('Llano Uplift')), findsOneWidget);
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Llano Uplift');
        expect(saved.ecoregionKey, 'llano_uplift');
      },
    );

    testWidgets(
      'QA S02-6 D02-5: from an unknown key, choosing an ecoregion stores its name and key, and "Not set" then clears both',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: 'Llano Uplift',
            ecoregionKey: 'llano_uplift',
          ),
        );
        await chooseEcoregion(tester, 'Blackland Prairies');
        expect(ecoregionValue(tester), 'blackland_prairies');
        expect(find.text(_savedAs('Llano Uplift')), findsNothing);
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
        var saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Blackland Prairies');
        expect(saved.ecoregionKey, 'blackland_prairies');

        // Back to the unknown key, then "Not set".
        await app.properties.update(
          property.id,
          PropertyFields.of(
            saved,
          ).copyWith(ecoregion: 'Llano Uplift', ecoregionKey: 'llano_uplift'),
        );
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit property'));
        await tester.pumpAndSettle();
        expect(find.text(_savedAs('Llano Uplift')), findsOneWidget);
        await chooseEcoregion(tester, 'Not set');
        expect(find.text(_savedAs('Llano Uplift')), findsNothing);
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
        saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, isNull);
        expect(saved.ecoregionKey, isNull);
      },
    );

    testWidgets(
      'QA S02-6 D02-5: a renamed key whose name matches in another case and with spaces is selected on the property step, and Next stores the new key and the list\'s name',
      (tester) async {
        final (app, property) = await _propertyStep(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            ecoregion: '  EDWARDS plateau ',
            ecoregionKey: 'old_edwards_key',
          ),
        );
        expect(ecoregionValue(tester), 'edwards_plateau');
        expect(find.textContaining('Saved as'), findsNothing);
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, 'Edwards Plateau');
        expect(saved.ecoregionKey, 'edwards_plateau');
      },
    );

    testWidgets(
      'QA S02-6 D02-5: an unknown key with no saved name shows "Not set" without an error box, and Save keeps the row as it was',
      (tester) async {
        final (app, property) = await _editForm(
          tester,
          const PropertyFields(name: 'Home Ranch', ecoregionKey: 'gone_key'),
        );
        expect(tester.takeException(), isNull);
        expect(ecoregionValue(tester), '');
        await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, isNull);
        expect(saved.ecoregionKey, 'gone_key');
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S02-6 D02-5: the form with an unknown key and its "Saved as" helper passes both guidelines (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          await _editForm(
            tester,
            PropertyFields(
              name: 'Home Ranch',
              ecoregion: 'Llano Uplift ${'and more ' * 12}'.trim(),
              ecoregionKey: 'llano_uplift',
            ),
          );
          expect(find.textContaining('Saved as "Llano Uplift'), findsOneWidget);
          await _guidelines(tester, 'unknown key ($brightness)');
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
