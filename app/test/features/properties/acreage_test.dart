// S02-8 AC2–AC4 and AC6–AC8: wildlife acres limited to total acres, and the
// ecoregion's minimum acreage note, on the property form and the wizard's
// property step, with fixture ecoregion data (not the real values).
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/property_input.dart';

import '../../support/location_helpers.dart';
import '../../support/test_app.dart';
import '../../support/source_links.dart';

const cantExceed = "Wildlife acres can't be more than total acres";
const blacklandNote =
    'Appraisal districts in the Blackland Prairies set a minimum between 12.5 '
    'and 16.7 acres; check yours.';
const blacklandHelper =
    'Appraisal districts in the Blackland Prairies set a minimum between 12.5 '
    'and 16.7 acres.';
const edwardsNote =
    'The Comptroller splits the Edwards Plateau in two: appraisal districts in '
    'the eastern part set a minimum between 14.3 and 20 acres, and in the '
    'western part between 25 and 50 acres; check yours.';

void useScreen(
  WidgetTester tester, {
  double width = 540,
  double height = 1300,
}) {
  tester.view.physicalSize = Size(width * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

String? errorOf(WidgetTester tester, String label) => tester
    .widget<InputDecorator>(
      find.descendant(of: field(label), matching: find.byType(InputDecorator)),
    )
    .decoration
    .errorText;

Future<void> typeInto(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pumpAndSettle();
  await tester.enterText(field(label), text);
  await tester.pumpAndSettle();
}

Finder notice() => find.byKey(const ValueKey('acreage-notice'));
String? noticeText(WidgetTester tester) =>
    notice().evaluate().isEmpty ? null : tester.widget<Text>(notice()).data;

/// The "Edit property" form for [fields].
Future<(TestApp, Property)> openEditForm(
  WidgetTester tester,
  PropertyFields fields,
) async {
  final app = TestApp();
  // S03-21 AC4: stored below the repository's checks, as a property saved
  // before a rule existed may be.
  final property = await app.seedProperty(fields);
  await app.setLastProperty(property.id);
  await app.pump(tester);
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Edit property'));
  await tester.pumpAndSettle();
  return (app, property);
}

/// The wizard's property step for [fields].
Future<(TestApp, Property)> openStep(
  WidgetTester tester,
  PropertyFields fields,
) async {
  final app = TestApp();
  // S03-21 AC4: stored below the repository's checks, as a property saved
  // before a rule existed may be.
  final property = await app.seedProperty(fields);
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
    'S02-8 AC2: on the form, the limit shows as the user types, and an empty total is required',
    (tester) async {
      useScreen(tester);
      await openEditForm(
        tester,
        const PropertyFields(name: 'Home Ranch', totalAcres: 800),
      );
      await typeInto(tester, 'Wildlife acres', '900');
      expect(errorOf(tester, 'Wildlife acres'), cantExceed);
      await typeInto(tester, 'Total acres', '1,000');
      expect(errorOf(tester, 'Wildlife acres'), isNull);
      await typeInto(tester, 'Total acres', '');
      expect(errorOf(tester, 'Total acres'), 'Enter the total acres');
    },
  );

  testWidgets(
    'S02-8 AC3: on the property step, the same, and Next doesn\'t advance while an error shows',
    (tester) async {
      useScreen(tester);
      final (app, property) = await openStep(
        tester,
        const PropertyFields(name: 'Home Ranch', totalAcres: 800),
      );
      await typeInto(tester, 'Wildlife acres', '900');
      expect(errorOf(tester, 'Wildlife acres'), cantExceed);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);

      await typeInto(tester, 'Total acres', '1,000');
      expect(errorOf(tester, 'Wildlife acres'), isNull);
      await typeInto(tester, 'Total acres', '');
      expect(errorOf(tester, 'Total acres'), 'Enter the total acres');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.totalAcres, 800);

      await typeInto(tester, 'Total acres', '1,000');
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
      expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
      expect((await app.properties.getById(property.id))!.wildlifeAcres, 900);
    },
  );

  testWidgets(
    'S02-8 AC4: a Sprint 1 property with wildlife acres and no total shows no error until Save, which then saves nothing',
    (tester) async {
      useScreen(tester);
      final (app, property) = await openEditForm(
        tester,
        const PropertyFields(name: 'Home Ranch', wildlifeAcres: 50),
      );
      expect(errorOf(tester, 'Total acres'), isNull);
      expect(errorOf(tester, 'Wildlife acres'), isNull);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
      expect(errorOf(tester, 'Total acres'), 'Enter the total acres');
      expect(appBarText('Edit property'), findsOneWidget);
      final stored = (await app.properties.getById(property.id))!;
      expect(stored.updatedAt, property.updatedAt);
    },
  );

  testWidgets(
    'S02-8 AC4: changing wildlife acres shows "Enter the total acres" at once',
    (tester) async {
      useScreen(tester);
      await openEditForm(
        tester,
        const PropertyFields(name: 'Home Ranch', wildlifeAcres: 50),
      );
      await typeInto(tester, 'Wildlife acres', '60');
      expect(errorOf(tester, 'Total acres'), 'Enter the total acres');
    },
  );

  for (final screen in ['form', 'step']) {
    testWidgets(
      'S02-8 AC6: on the $screen with Blackland Prairies, "10" shows the note in the helper style and "20" the helper; 10 is stored',
      (tester) async {
        useScreen(tester);
        const fields = PropertyFields(
          name: 'Home Ranch',
          totalAcres: 1250,
          ecoregion: 'Blackland Prairies',
          ecoregionKey: 'blackland_prairies',
        );
        final (app, property) = screen == 'form'
            ? await openEditForm(tester, fields)
            : await openStep(tester, fields);

        await typeInto(tester, 'Wildlife acres', '10');
        expect(noticeText(tester), '$blacklandNote $minimumAcreageExplanation');
        final field = find.ancestor(
          of: notice(),
          matching: find.byType(TextFormField),
        );
        expect(
          find.descendant(of: field, matching: find.byIcon(Icons.info_outline)),
          findsOneWidget,
        );
        expect(find.byIcon(Icons.info), findsNothing);
        final style = tester.widget<Text>(notice()).style!;
        final scheme = Theme.of(tester.element(notice())).colorScheme;
        expect(style.color, scheme.onSurfaceVariant);
        expect(style.color, isNot(scheme.error));
        expect(errorOf(tester, 'Wildlife acres'), isNull);
        // Nothing to answer: no checkbox, switch or icon button in the
        // note. Its only button is the source link S02-19 AC8 adds, which
        // opens 96-354 and asks nothing.
        for (final type in [Checkbox, Switch, IconButton]) {
          expect(
            find.descendant(of: field, matching: find.byType(type)),
            findsNothing,
          );
        }
        final buttons = find.descendant(
          of: field,
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        );
        expect(buttons, findsOneWidget);
        expect(
          find.descendant(
            of: buttons,
            matching: sourceLinkContaining(
              'Source: Guidelines for Qualification',
            ),
          ),
          findsOneWidget,
        );

        await typeInto(tester, 'Wildlife acres', '20');
        expect(noticeText(tester), blacklandHelper);
        expect(
          find.descendant(of: field, matching: find.byIcon(Icons.info_outline)),
          findsNothing,
        );

        await typeInto(tester, 'Wildlife acres', '10');
        if (screen == 'form') {
          await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
        } else {
          await tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));
          expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        }
        expect((await app.properties.getById(property.id))!.wildlifeAcres, 10);
      },
    );
  }

  testWidgets(
    'S02-8 AC7: the note is worked out again when the ecoregion changes, and the county changes nothing',
    (tester) async {
      useScreen(tester);
      await openEditForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 1250,
          ecoregion: 'Blackland Prairies',
          ecoregionKey: 'blackland_prairies',
        ),
      );
      await typeInto(tester, 'Wildlife acres', '18');
      expect(noticeText(tester), blacklandHelper);

      await chooseEcoregion(tester, 'Edwards Plateau');
      expect(noticeText(tester), '$edwardsNote $minimumAcreageExplanation');

      await chooseEcoregion(tester, 'Not set');
      expect(
        noticeText(tester),
        '$minimumAcreageExplanation Set the ecoregion to see its range.',
      );

      await chooseEcoregion(tester, 'Edwards Plateau');
      final before = noticeText(tester);
      await pickCounty(tester, 'llano', 'Llano County');
      expect(noticeText(tester), before);
      await pickCounty(tester, 'travis', 'Travis County');
      expect(noticeText(tester), before);
      await tapVisible(tester, find.byTooltip('Clear county'));
      expect(noticeText(tester), before);
    },
  );

  for (final brightness in Brightness.values) {
    testWidgets(
      'S02-8 AC8: the Edwards Plateau note passes the contrast guideline (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        useScreen(tester);
        await openEditForm(
          tester,
          const PropertyFields(
            name: 'Home Ranch',
            totalAcres: 1250,
            ecoregion: 'Edwards Plateau',
            ecoregionKey: 'edwards_plateau',
          ),
        );
        await typeInto(tester, 'Wildlife acres', '10');
        expect(noticeText(tester), startsWith(edwardsNote));
        final handle = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          handle.dispose();
        }
      },
    );
  }

  testWidgets(
    'S02-8 AC8: on a 360 × 640 screen the whole note shows, wrapped, with no ellipsis',
    (tester) async {
      useScreen(tester, width: 360, height: 640);
      await openEditForm(
        tester,
        const PropertyFields(
          name: 'Home Ranch',
          totalAcres: 1250,
          ecoregion: 'Edwards Plateau',
          ecoregionKey: 'edwards_plateau',
        ),
      );
      await typeInto(tester, 'Wildlife acres', '10');
      final text = tester.widget<Text>(notice());
      expect(text.maxLines, isNull);
      expect(text.overflow, isNot(TextOverflow.ellipsis));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: notice(), matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(paragraph.size.height, greaterThan(100));
      expect(tester.takeException(), isNull);
    },
  );
}
