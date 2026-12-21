// QA round 4, S02-6 re-check (AC6–AC8 rewritten on 2026-11-29, D02-8 fixed)
// with the real ecoregions.json that S02-2 ships, on the property form and the
// wizard's property step. The file is read from disk and parsed as a fixture
// (it is small, and the provider's county-directory wait is replaced), so no
// asset goes through rootBundle in the fake-async zone. Reads use plain
// queries (test/support/test_app.dart).
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/fixture_ecoregions.dart';
import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

/// The ten names in ecoregions.json, in the file's order. Since the Q84
/// re-check (2026-11-30) they are TPWD's, so "Trans-Pecos" has its hyphen.
const _bundledNames = [
  'Blackland Prairie',
  'Cross Timbers and Prairies',
  'Edwards Plateau',
  'Gulf Prairies and Marshes',
  'High Plains',
  'Pineywoods',
  'Post Oak Savannah',
  'Rolling Plains',
  'South Texas Plains',
  'Trans-Pecos',
];

Map<String, Object?> _bundledJson() =>
    jsonDecode(File('assets/catalog/ecoregions.json').readAsStringSync())
        as Map<String, Object?>;

EcoregionData _parse(Map<String, Object?> json) => parseEcoregionData(
  jsonEncode(json),
  knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
);

/// The bundled file as the app reads it.
EcoregionData _bundled() => _parse(_bundledJson());

/// The bundled file plus a county list (the file has none, Q81): Llano in
/// Edwards Plateau, Travis in Edwards Plateau and Blackland Prairie, and
/// Loving in none. The app must not use it (AC7).
EcoregionData _bundledWithCounties() => _parse(
  _bundledJson()
    ..['counties'] = [
      {
        'fips': '48299',
        'ecoregions': ['edwards_plateau'],
      },
      {
        'fips': '48453',
        'ecoregions': ['edwards_plateau', 'blackland_prairies'],
      },
      {'fips': '48301', 'ecoregions': <String>[]},
    ],
);

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// The dropdown's entries as (label, key), "Not set" first.
List<(String, String?)> _entries(WidgetTester tester) => [
  for (final item
      in tester.widget<DropdownButton<String>>(ecoregionDropdown()).items!)
    ((item.child as Text).data!, item.value),
];

final _expectedEntries = [
  ('Not set', ''),
  for (final e in _bundled().ecoregions) (e.name, e.key),
];

/// Opens the dropdown and checks that its menu shows every entry, then
/// closes it without choosing.
Future<void> _expectOpenMenu(WidgetTester tester) async {
  await tester.ensureVisible(ecoregionDropdown());
  await tester.pumpAndSettle();
  await tester.tap(ecoregionDropdown());
  await tester.pumpAndSettle();
  for (final name in ['Not set', ..._bundledNames]) {
    expect(find.text(name), findsWidgets, reason: name);
  }
  await tester.tapAt(const Offset(4, 4));
  await tester.pumpAndSettle();
}

void _expectNoSuggestion() {
  expect(find.textContaining('Suggested for'), findsNothing);
  expect(find.textContaining('spans more than one ecoregion'), findsNothing);
  expect(find.textContaining('Not one of'), findsNothing);
  expect(find.textContaining('Saved as'), findsNothing);
  expect(find.byType(ActionChip), findsNothing);
  expect(find.byType(Chip), findsNothing);
}

Future<(TestApp, Property)> _editForm(
  WidgetTester tester,
  PropertyFields fields, {
  EcoregionData Function() data = _bundled,
}) async {
  _tallScreen(tester);
  final app = TestApp(ecoregionData: data);
  final property = await app.properties.create(fields);
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  expect(find.text('Edit property'), findsOneWidget);
  return (app, property);
}

Future<(TestApp, Property, PlanVersion)> _propertyStep(
  WidgetTester tester,
  PropertyFields fields, {
  EcoregionData Function() data = _bundled,
}) async {
  _tallScreen(tester);
  final app = TestApp(ecoregionData: data);
  final property = await app.properties.create(fields);
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(importStep: Value(2), startYear: Value(2026)),
  );
  await app.pump(tester);
  await tapVisible(tester, find.text('Continue'));
  expect(find.text('Step 2 of 5: Property'), findsOneWidget);
  return (app, property, draft);
}

Future<void> _save(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> _next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

void main() {
  test('QA S02-6: the bundled file has the ten names the tests expect', () {
    expect(_bundled().ecoregions.map((e) => e.name), _bundledNames);
  });

  testWidgets(
    'QA S02-6 AC6: on the form, with the bundled ecoregions.json, Ecoregion lists "Not set" then the 10 names in file order, recheck names included; choosing one stores its name and key',
    (tester) async {
      final (app, property) = await _editForm(
        tester,
        const PropertyFields(name: 'Home Ranch'),
      );
      expect(find.text("The ecoregion list couldn't be loaded."), findsNothing);
      expect(ecoregionValue(tester), '');
      expect(_entries(tester), _expectedEntries);
      await _expectOpenMenu(tester);

      await chooseEcoregion(tester, 'Trans-Pecos');
      expect(ecoregionValue(tester), 'trans_pecos');
      _expectNoSuggestion();
      await _save(tester);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Trans-Pecos');
      expect(saved.ecoregionKey, 'trans_pecos');
    },
  );

  testWidgets(
    'QA S02-6 AC6: on the property step, the same 11 entries; "Gulf Prairies and Marshes" is stored by Next, and "Not set" clears it again',
    (tester) async {
      final (app, property, _) = await _propertyStep(
        tester,
        const PropertyFields(name: 'Home Ranch'),
      );
      expect(_entries(tester), _expectedEntries);
      await _expectOpenMenu(tester);
      await chooseEcoregion(tester, 'Gulf Prairies and Marshes');
      await _next(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      var saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Gulf Prairies and Marshes');
      expect(saved.ecoregionKey, 'gulf_prairies_and_marshes');

      await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect(ecoregionValue(tester), 'gulf_prairies_and_marshes');
      await chooseEcoregion(tester, 'Not set');
      await _next(tester);
      saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, isNull);
      expect(saved.ecoregionKey, isNull);
    },
  );

  for (final screen in ['form', 'property step']) {
    testWidgets(
      'QA S02-6 AC6 AC7 AC8: on the $screen, with a county list added to the bundled data, picking Llano, then Travis, then Loving, then clearing the county keeps the list, the chosen ecoregion, and shows no suggestion, chip or comparison',
      (tester) async {
        const fields = PropertyFields(name: 'Home Ranch');
        final (app, property) = screen == 'form'
            ? await _editForm(tester, fields, data: _bundledWithCounties)
            : await (() async {
                final (a, p, _) = await _propertyStep(
                  tester,
                  fields,
                  data: _bundledWithCounties,
                );
                return (a, p);
              })();

        // Nothing chosen: Llano's single ecoregion is not suggested.
        await pickCounty(tester, 'llano', 'Llano County');
        expect(ecoregionValue(tester), '');
        _expectNoSuggestion();
        expect(_entries(tester), _expectedEntries);

        // An ecoregion that isn't any of these counties' in the list.
        await chooseEcoregion(tester, 'Trans-Pecos');
        for (final (search, county) in [
          ('travis', 'Travis County'),
          ('loving', 'Loving County'),
          ('llano', 'Llano County'),
        ]) {
          await pickCounty(tester, search, county);
          expect(countyFieldText(tester), county);
          expect(ecoregionValue(tester), 'trans_pecos', reason: county);
          _expectNoSuggestion();
          expect(_entries(tester), _expectedEntries, reason: county);
        }
        await tapVisible(tester, find.byTooltip('Clear county'));
        expect(countyFieldText(tester), 'Choose county');
        expect(ecoregionValue(tester), 'trans_pecos');
        _expectNoSuggestion();

        // One of Travis's two: still no chips or note.
        await pickCounty(tester, 'travis', 'Travis County');
        await chooseEcoregion(tester, 'Blackland Prairie');
        _expectNoSuggestion();
        await pickCounty(tester, 'llano', 'Llano County');
        expect(ecoregionValue(tester), 'blackland_prairies');
        _expectNoSuggestion();

        if (screen == 'form') {
          await _save(tester);
        } else {
          await _next(tester);
          expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        }
        final saved = (await app.properties.getById(property.id))!;
        expect(saved.county, 'Llano County');
        expect(saved.countyFips, '48299');
        expect(saved.ecoregion, 'Blackland Prairie');
        expect(saved.ecoregionKey, 'blackland_prairies');
      },
    );
  }

  testWidgets(
    'QA S02-6 D02-8: with the bundled file, a saved key whose name was 96-354\'s spelling (the file\'s before the Q84 re-check) shows and saves the file\'s name; a key with no name gets it too',
    (tester) async {
      final (app, property) = await _editForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          ecoregion: 'Trans Pecos',
          ecoregionKey: 'trans_pecos',
        ),
      );
      expect(ecoregionValue(tester), 'trans_pecos');
      _expectNoSuggestion();
      await _save(tester);
      var saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Trans-Pecos');
      expect(saved.ecoregionKey, 'trans_pecos');

      // A key with no saved name (not possible from the UI, but data can
      // arrive that way) gets the file's name.
      await app.properties.update(
        property.id,
        const PropertyFields(name: 'Home Ranch', ecoregionKey: 'pineywoods'),
      );
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit property'));
      await tester.pumpAndSettle();
      expect(ecoregionValue(tester), 'pineywoods');
      await _save(tester);
      saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Pineywoods');
      expect(saved.ecoregionKey, 'pineywoods');
    },
  );

  testWidgets(
    'QA S02-6 D02-8: once the names are re-checked (a file that renames trans_pecos "Trans-Pecos"), the step shows and Next saves the new name, and Review shows it',
    (tester) async {
      EcoregionData renamed() => _parse(
        _bundledJson()
          ..['ecoregions'] = [
            for (final e
                in (_bundledJson()['ecoregions']! as List<Object?>)
                    .cast<Map<String, Object?>>())
              if (e['key'] == 'trans_pecos')
                {...e, 'name': 'Trans-Pecos'}
              else
                e,
          ],
      );
      final (app, property, draft) = await _propertyStep(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          ecoregion: 'Trans Pecos',
          ecoregionKey: 'trans_pecos',
        ),
        data: renamed,
      );
      expect(ecoregionValue(tester), 'trans_pecos');
      _expectNoSuggestion();
      await _next(tester);
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      final saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Trans-Pecos');
      expect(saved.ecoregionKey, 'trans_pecos');

      await app.plans.updateDraft(
        draft.id,
        const PlanVersionsCompanion(importStep: Value(5)),
      );
      await tester.pumpWidget(const SizedBox());
      await app.pump(tester);
      await tapVisible(tester, find.text('Continue'));
      expect(find.text('Step 5 of 5: Review'), findsOneWidget);
      expect(find.text('Trans-Pecos'), findsOneWidget);
      expect(find.text('Trans Pecos'), findsNothing);
    },
  );

  testWidgets(
    'QA S02-6 AC9: with the bundled file, Sprint 1 text "  BLACKLAND PRAIRIE " is selected; other wordings ("Trans Pecos", "Blackland Prairies") show "Saved as" and Save keeps them',
    (tester) async {
      final (app, property) = await _editForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          ecoregion: '  BLACKLAND PRAIRIE ',
        ),
      );
      expect(ecoregionValue(tester), 'blackland_prairies');
      expect(find.textContaining('Saved as'), findsNothing);
      await _save(tester);
      var saved = (await app.properties.getById(property.id))!;
      expect(saved.ecoregion, 'Blackland Prairie');
      expect(saved.ecoregionKey, 'blackland_prairies');

      // Since the Q84 re-check the file has "Trans-Pecos", so 96-354's
      // "Trans Pecos" is the other wording.
      for (final text in ['Trans Pecos', 'Blackland Prairies']) {
        await app.properties.update(
          property.id,
          PropertyFields(name: 'Home Ranch', ecoregion: text),
        );
        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit property'));
        await tester.pumpAndSettle();
        expect(ecoregionValue(tester), '', reason: text);
        expect(
          find.text('Saved as "$text". Choose an ecoregion from the list.'),
          findsOneWidget,
          reason: text,
        );
        await _save(tester);
        saved = (await app.properties.getById(property.id))!;
        expect(saved.ecoregion, text);
        expect(saved.ecoregionKey, isNull);
      }
    },
  );
}
