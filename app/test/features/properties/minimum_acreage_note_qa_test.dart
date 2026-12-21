// QA round 4, S02-8 AC6–AC8 (the minimum acreage note under Wildlife acres)
// with the real ecoregions.json from S02-2, read from disk and parsed as a
// fixture. AC1–AC4 (the total-acres rules) are being reworked under NFR-15
// and are not checked here. Reads use plain queries.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/catalog/ecoregion_data.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';

import '../../support/fixture_ecoregions.dart';
import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

const _explanation =
    "Under the Texas Comptroller's guidelines (96-354), a minimum applies only "
    'to a tract that is smaller than it was on Jan 1 last year. Tracts in a '
    'wildlife management property association, or managed for an endangered '
    'or threatened species or species of concern, have a lower minimum that '
    'applies every year. Other tracts have no minimum acreage.';
const _setEnding = 'Set the ecoregion to see its range.';

const _blackland =
    'Appraisal districts in the Blackland Prairie set a minimum between 12.5 '
    'and 16.7 acres';
// TPWD's "Trans-Pecos" since the Q84 re-check (2026-11-30).
const _transPecos =
    'Appraisal districts in the Trans-Pecos set a minimum between 33.3 and '
    '100 acres';
const _edwards =
    'The Comptroller splits the Edwards Plateau in two: appraisal districts '
    'in the eastern part set a minimum between 14.3 and 20 acres, and in the '
    'western part between 25 and 50 acres';
const _gulf =
    'The Comptroller splits the Gulf Prairies and Marshes in two: appraisal '
    'districts on the upper coast set a minimum between 12.5 and 16.7 acres, '
    'and on the lower coast between 25 and 50 acres';

String _note(String sentence) => '$sentence; check yours. $_explanation';

EcoregionData _bundled() => parseEcoregionData(
  File('assets/catalog/ecoregions.json').readAsStringSync(),
  knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
);

/// The bundled file plus a county list, which the note must ignore.
EcoregionData _bundledWithCounties() {
  final json = jsonDecode(
    File('assets/catalog/ecoregions.json').readAsStringSync(),
  ) as Map<String, Object?>;
  json['counties'] = [
    {
      'fips': '48299',
      'ecoregions': ['edwards_plateau'],
    },
    {
      'fips': '48453',
      'ecoregions': ['edwards_plateau', 'blackland_prairies'],
    },
  ];
  return parseEcoregionData(
    jsonEncode(json),
    knownFips: [for (final c in diskCountyDirectory().counties) c.fips],
  );
}

void _screen(WidgetTester tester, {double width = 540, double height = 1300}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Finder _notice() => find.byKey(const ValueKey('acreage-notice'));

String? _noticeText(WidgetTester tester) =>
    _notice().evaluate().isEmpty ? null : tester.widget<Text>(_notice()).data;

Finder _wildlife() => field('Wildlife acres');

bool _hasInfoIcon() => find
    .descendant(of: _wildlife(), matching: find.byIcon(Icons.info_outline))
    .evaluate()
    .isNotEmpty;

Future<(TestApp, Property)> _editForm(
  WidgetTester tester,
  PropertyFields fields, {
  EcoregionData Function() data = _bundled,
}) async {
  final app = TestApp(ecoregionData: data);
  final property = await app.properties.create(fields);
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  return (app, property);
}

Future<(TestApp, Property)> _propertyStep(
  WidgetTester tester,
  PropertyFields fields, {
  EcoregionData Function() data = _bundled,
}) async {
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
  return (app, property);
}

void main() {
  testWidgets(
    'QA S02-8 AC6: on the property step, with the bundled data and Blackland Prairie chosen, the note follows each keystroke without leaving the field; Next stores 10',
    (tester) async {
      _screen(tester);
      final (app, property) = await _propertyStep(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 1250,
          ecoregion: 'Blackland Prairie',
          ecoregionKey: 'blackland_prairies',
        ),
      );
      await tester.ensureVisible(_wildlife());
      await tester.pumpAndSettle();
      await tester.tap(_wildlife());
      await tester.pump();
      expect(_noticeText(tester), isNull);

      // Typed one character at a time, with the field focused throughout.
      final steps = <(String, String?, bool)>[
        ('1', _note(_blackland), true),
        ('16', _note(_blackland), true),
        ('16.', _note(_blackland), true),
        ('16.6', _note(_blackland), true),
        ('16.69', _note(_blackland), true),
        ('16.7', '$_blackland.', false),
        ('16.71', '$_blackland.', false),
        ('16.7', '$_blackland.', false),
        ('16.', _note(_blackland), true),
        ('1', _note(_blackland), true),
        ('', null, false),
        ('2', _note(_blackland), true),
        ('20', '$_blackland.', false),
        ('2', _note(_blackland), true),
        ('1', _note(_blackland), true),
        ('10', _note(_blackland), true),
      ];
      for (final (text, expected, icon) in steps) {
        await tester.enterText(_wildlife(), text);
        await tester.pump();
        expect(_noticeText(tester), expected, reason: '"$text"');
        expect(_hasInfoIcon(), icon, reason: '"$text"');
        expect(
          find.descendant(of: _wildlife(), matching: find.byIcon(Icons.info)),
          findsNothing,
        );
        final focused = tester.widget<EditableText>(
          find.descendant(of: _wildlife(), matching: find.byType(EditableText)),
        );
        expect(focused.focusNode.hasFocus, isTrue, reason: '"$text"');
      }
      await tester.pumpAndSettle();
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.wildlifeAcres, 10);
    },
  );

  testWidgets(
    'QA S02-8 AC7: on the property step, changing the ecoregion reworks the note without retyping, "Not set" gives the explanation alone, and the county (even with a county list in the data) changes nothing',
    (tester) async {
      _screen(tester);
      await _propertyStep(
        tester,
        const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
        data: _bundledWithCounties,
      );
      await tester.ensureVisible(_wildlife());
      await tester.enterText(_wildlife(), '30');
      await tester.pumpAndSettle();
      expect(_noticeText(tester), '$_explanation $_setEnding');

      for (final (name, expected) in [
        ('Blackland Prairie', '$_blackland.'),
        ('Edwards Plateau', _note(_edwards)),
        ('Trans-Pecos', _note(_transPecos)),
        ('Gulf Prairies and Marshes', _note(_gulf)),
        ('Not set', '$_explanation $_setEnding'),
        ('Edwards Plateau', _note(_edwards)),
      ]) {
        await chooseEcoregion(tester, name);
        expect(_noticeText(tester), expected, reason: name);
        expect(
          tester
              .widget<EditableText>(
                find.descendant(
                  of: _wildlife(),
                  matching: find.byType(EditableText),
                ),
              )
              .controller
              .text,
          '30',
        );
      }

      final before = _noticeText(tester);
      for (final (search, county) in [
        ('llano', 'Llano County'),
        ('travis', 'Travis County'),
        ('loving', 'Loving County'),
      ]) {
        await pickCounty(tester, search, county);
        expect(_noticeText(tester), before, reason: county);
        expect(ecoregionValue(tester), 'edwards_plateau');
      }
      await tapVisible(tester, find.byTooltip('Clear county'));
      expect(_noticeText(tester), before);

      // Over the highest max (100) with no ecoregion: nothing.
      await chooseEcoregion(tester, 'Not set');
      await tester.ensureVisible(_wildlife());
      await tester.enterText(_wildlife(), '150');
      await tester.pumpAndSettle();
      expect(_noticeText(tester), isNull);
      await chooseEcoregion(tester, 'Trans-Pecos');
      expect(_noticeText(tester), '$_transPecos.');
    },
  );

  testWidgets(
    'QA S02-8 AC7: unmatched Sprint 1 text and a key the data doesn\'t have count as no ecoregion; choosing one from the list then gives its range',
    (tester) async {
      _screen(tester);
      final (app, property) = await _editForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 1250,
          wildlifeAcres: 15,
          ecoregion: 'Hill Country',
        ),
      );
      expect(_noticeText(tester), '$_explanation $_setEnding');
      await chooseEcoregion(tester, 'Pineywoods');
      expect(
        _noticeText(tester),
        _note(
          'Appraisal districts in the Pineywoods set a minimum between 12.5 '
          'and 16.7 acres',
        ),
      );

      await app.properties.update(
        property.id,
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 1250,
          wildlifeAcres: 15,
          ecoregion: 'Llano Uplift',
          ecoregionKey: 'llano_uplift',
        ),
      );
      await tester.pumpWidget(const SizedBox());
      await app.pump(tester);
      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit property'));
      await tester.pumpAndSettle();
      expect(ecoregionValue(tester), '');
      expect(_noticeText(tester), '$_explanation $_setEnding');
    },
  );

  for (final brightness in Brightness.values) {
    for (final width in [360.0, 320.0]) {
      testWidgets(
        'QA S02-8 AC8: the longest real note (Gulf Prairies and Marshes) on a ${width.toInt()} × 640 screen shows in full, wrapped, with no ellipsis or overflow, and passes the contrast guideline (${brightness.name})',
        (tester) async {
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          _screen(tester, width: width, height: 640);
          await _editForm(
            tester,
            const PropertyFields(
              name: 'Home Ranch',
              totalAcres: 1250,
              ecoregion: 'Gulf Prairies and Marshes',
              ecoregionKey: 'gulf_prairies_and_marshes',
            ),
          );
          await tester.ensureVisible(_wildlife());
          await tester.enterText(_wildlife(), '10');
          await tester.pumpAndSettle();
          expect(_noticeText(tester), _note(_gulf));
          // The longest of the ten, as the bundled data stands.
          expect(_note(_gulf).length, greaterThan(_note(_edwards).length));

          await tester.ensureVisible(_notice());
          await tester.pumpAndSettle();
          final text = tester.widget<Text>(_notice());
          expect(text.maxLines, isNull);
          expect(text.overflow, isNot(TextOverflow.ellipsis));
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: _notice(), matching: find.byType(RichText)),
          );
          expect(paragraph.didExceedMaxLines, isFalse);
          // Inside the screen's width.
          final rect = tester.getRect(_notice());
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(width));
          expect(tester.takeException(), isNull);

          final scheme = Theme.of(tester.element(_notice())).colorScheme;
          expect(text.style!.color, scheme.onSurfaceVariant);
          final handle = tester.ensureSemantics();
          try {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          } finally {
            handle.dispose();
          }
        },
      );
    }
  }
}
