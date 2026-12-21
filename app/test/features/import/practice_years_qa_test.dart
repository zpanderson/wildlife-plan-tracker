// QA round 9, S02-15 (PLN-6): plan years that change after a practice was
// limited, a new plan version that carries the limit, a limit changed
// through a new version mid-year (S02-16 AC3 through the screens), and the
// editor and Review at 320 dp with text at 2x in light and dark.
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';

import '../../support/home_helpers.dart'
    show activityRow, navTab, practiceRow, textsIn;
import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

Finder everyYearSwitch() =>
    find.widgetWithText(SwitchListTile, 'Every plan year');

Finder chip(int year) => find.widgetWithText(FilterChip, '$year');

List<String?> chipYears(WidgetTester tester) => [
  for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip)))
    (chip.label as Text).data,
];

List<int> chipSelectedYears(WidgetTester tester) => [
  for (final chip in tester.widgetList<FilterChip>(find.byType(FilterChip)))
    if (chip.selected) int.parse((chip.label as Text).data!),
];

Future<void> saveEditor(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Future<void> back(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(TextButton, 'Back'));

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

/// "Brush management" under Habitat control, limited to [years].
PracticeFields limitedBrush(List<int> years, {String? description}) =>
    practiceFields(
      description ?? 'Brush management',
      Activity.habitatControl,
      target: 60,
      years: years,
    );

/// "Home Ranch" with an import draft for [startYear] to [endYear] at
/// [step], with Habitat control and Census ticked and [practices] added.
Future<(TestApp, Property, PlanVersion)> appWithDraft({
  int step = 4,
  int startYear = 2024,
  int? endYear = 2028,
  List<PracticeFields> practices = const [],
}) async {
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
    county: 'Llano',
    totalAcres: 1250,
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  final saved = await app.plans.updateDraft(
    draft.id,
    PlanVersionsCompanion(
      startYear: Value(startYear),
      endYear: Value(endYear),
      activities: const Value([Activity.habitatControl, Activity.census]),
      importStep: Value(step),
    ),
  );
  for (final practice in practices) {
    await app.plans.addPractice(draft.id, practice);
  }
  return (app, property, saved);
}

/// Opens the import wizard from Home's "Plan import in progress" card.
Future<void> openImport(TestApp app, WidgetTester tester) async {
  await pumpTall(app, tester);
  await tapVisible(tester, find.text('Continue'));
}

/// A [width] x 2400 dp screen.
void useScreen(WidgetTester tester, {required double width}) {
  tester.view.physicalSize = Size(width * 2, 4800);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

/// The texts on screen that S02-15 adds (the section, the switch, the
/// chips, the error, the advice and the "Only in" line) whose paragraph
/// was cut short. The editor's older texts are left out: with Roboto at 2x
/// on 320 dp, "Window starts", "Window ends" and the AppBar's "Edit
/// practice" are ellipsized (QA observation 28, NFR-10 is a Next item).
List<String> clippedTexts(WidgetTester tester) => [
  for (final element in find.byType(RichText).evaluate())
    if ((element.renderObject! as RenderParagraph).didExceedMaxLines)
      if ((element.widget as RichText).text.toPlainText() case final text
          when _s0215Text.hasMatch(text))
        text,
];

final _s0215Text = RegExp(
  r'^(Plan years|Every plan year|20\d\d|Choose at least one year|Only in .*|.*outside the plan years.*)$',
);

Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
    ('labeled tap target', labeledTapTargetGuideline),
    ('text contrast', textContrastGuideline),
  ]) {
    final handle = tester.ensureSemantics();
    try {
      await expectLater(
        tester,
        meetsGuideline(guideline),
        reason: '$screen: $name',
      );
    } finally {
      handle.dispose();
    }
  }
}

/// Roboto Regular and Medium from the SDK's material fonts (as in
/// `attach_bar_qa_test.dart`), so text has real widths at 2x rather than
/// the test font's 1 em squares; null when the SDK has none.
Directory? materialFonts() {
  var dir = File(Platform.resolvedExecutable).parent;
  while (dir.parent.path != dir.path) {
    final fonts = Directory('${dir.path}/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
    if (dir.path.endsWith('/artifacts')) break;
    dir = dir.parent;
  }
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
    if (File('${fonts.path}/Roboto-Regular.ttf').existsSync()) return fonts;
  }
  return null;
}

Future<void> loadRoboto(Directory fonts) async {
  final loader = FontLoader('Roboto');
  for (final name in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf']) {
    final bytes = File('${fonts.path}/$name').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  group('Plan years changed after a practice was limited (AC2, AC7)', () {
    testWidgets(
      'QA S02-15 AC7: a practice limited to [2024, 2030]: moving the plan from 2024–2030 to 2026–2030 keeps 2030 (no advice; the editor offers 2024 too, both still chosen); moving it to 2026–2028 gives the advice naming both years, and Save plan still saves',
      (tester) async {
        final (app, property, _) = await appWithDraft(
          step: 2,
          endYear: 2030,
          practices: [
            limitedBrush(const [2024, 2030]),
            practiceFields(
              'Spotlight counts',
              Activity.census,
              unit: PracticeUnit.each,
            ),
          ],
        );
        await openImport(app, tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tester.enterText(field('Plan start year'), '2026');
        await tester.pumpAndSettle();
        await next(tester);
        await next(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(find.textContaining('Only in 2024 and 2030'), findsOneWidget);

        await tapVisible(tester, find.text('Brush management'));
        expect(tester.widget<SwitchListTile>(everyYearSwitch()).value, isFalse);
        expect(chipYears(tester), [
          '2024',
          '2026',
          '2027',
          '2028',
          '2029',
          '2030',
        ]);
        expect(chipSelectedYears(tester), [2024, 2030]);
        expect(
          find.byKey(const ValueKey('practice-years-advice')),
          findsNothing,
        );
        await tester.pageBack();
        await tester.pumpAndSettle();
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        expect(find.textContaining('outside the plan years'), findsNothing);

        // Back to step 2: 2026–2028 leaves both years outside.
        await back(tester);
        await back(tester);
        await back(tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tester.enterText(field('Plan end year'), '2028');
        await tester.pumpAndSettle();
        await next(tester);
        await next(tester);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        const advice =
            'Brush management is limited to 2024 and 2030, outside the plan '
            "years, so it won't apply in any year. Edit the practice or "
            'change the plan years.';
        expect(find.text(advice), findsOneWidget);
        await tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Save plan'),
        );
        expect(find.text('Plan saved as version 1'), findsOneWidget);
        final [version] = await app.plans.getVersions(property.id);
        expect((version.startYear, version.endYear), (2026, 2028));
        final brush = (await app.plans.getPractices(version.id))
            .singleWhere((p) => p.description == 'Brush management');
        expect(brush.years, [2024, 2030]);
      },
    );
  });

  group('New plan versions (S02-12, S02-13)', () {
    testWidgets(
      'QA S02-15: a new version saved for another change carries the practice\'s years, under the same key; the Plan screen and Home read them from v2',
      (tester) async {
        final plan = await appWithSavedPlan(
          startYear: 2024,
          endYear: 2028,
          practices: [
            burning(),
            limitedBrush(const [2025, 2027]),
            spotlightCounts(),
          ],
        );
        // Work under v1, so the edit is saved as version 2.
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: plan.practices.first,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Plan end year'), '2029');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);
        expect(find.text('Save as version 2'), findsOneWidget);
        await tester.enterText(field('What changed'), 'One more year');
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();

        expect(find.text('Version 2'), findsOneWidget);
        expect(
          find.descendant(
            of: planActivity(Activity.habitatControl),
            matching: find.text('Only in 2025 and 2027'),
          ),
          findsOneWidget,
        );
        final [v1, v2] = await savedVersions(plan.app, plan.property.id);
        final oldBrush = (await plan.app.plans.getPractices(v1.id))
            .singleWhere((p) => p.description == 'Brush management');
        final newBrush = (await plan.app.plans.getPractices(v2.id))
            .singleWhere((p) => p.description == 'Brush management');
        expect(newBrush.years, [2025, 2027]);
        expect(newBrush.practiceKey, oldBrush.practiceKey);
        expect(newBrush.id, isNot(oldBrush.id));

        // Home for 2026: brush applied under neither version, so it is
        // neither planned nor retired.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(practiceRow(newBrush), findsNothing);
        expect(find.byKey(const ValueKey('retired-practices')), findsNothing);
        expect(find.text('Brush management'), findsNothing);
      },
    );

    testWidgets(
      'QA S02-15 AC4, S02-16 AC3: limiting a practice to 2027 through a new version from Nov 28, 2026 retires it in 2026 on Home, the 3-of-7 card and the Entries list',
      (tester) async {
        final plan = await appWithSavedPlan(
          startYear: 2026,
          practices: [burning(), spotlightCounts()],
        );
        final burn = plan.practices.first;
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: burn,
          date: DateTime.utc(2026, 3, 10),
          amount: 40,
        );
        await pumpTall(plan.app, tester);
        expect(practiceRow(burn), findsOneWidget);

        await openEditWizard(tester);
        for (var i = 1; i < 4; i++) {
          await nextStep(tester);
        }
        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(tester, everyYearSwitch());
        await tapVisible(tester, chip(2027));
        await saveEditor(tester);
        expect(find.textContaining('Only in 2027'), findsOneWidget);
        await nextStep(tester);
        expect(find.text('Only in 2027'), findsOneWidget);
        await saveChanges(tester);
        // Today, Nov 28, 2026, is the default date.
        expect(fieldText(tester, 'Takes effect'), 'Nov 28, 2026');
        await tester.enterText(field('What changed'), 'Burning in 2027 only');
        await tester.pumpAndSettle();
        await tester.tap(dialogButton('Save version'));
        await tester.pumpAndSettle();
        expect(find.text('Version 2'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(practiceRow(burn), findsNothing);
        final row = find.byKey(ValueKey('retired-${burn.practiceKey}'));
        expect(textsIn(tester, row), [
          'Prescribed burning',
          'Habitat control · Dropped Nov 28, 2026',
          '40 of 200 acres',
          'Retired',
        ]);
        expect(
          textsIn(tester, activityRow(Activity.habitatControl)).last,
          'Not in plan',
        );

        await tester.tap(navTab('Entries'));
        await tester.pumpAndSettle();
        final [entry] = await plan.app.db.select(plan.app.db.logEntries).get();
        final tile = find.byKey(ValueKey('entry-${entry.id}'));
        expect(
          find.descendant(of: tile, matching: find.text('Retired')),
          findsOneWidget,
        );
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-15 AC1 AC3 AC7: at 320 dp with Roboto and text at 2x (${brightness.name}), the editor\'s switch, six chips, the error and the advice, and Review\'s advice and "Only in" line, fit with nothing cut off and meet the guidelines',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final fonts = materialFonts();
        if (fonts == null) {
          fail('No material_fonts/Roboto-Regular.ttf in this Flutter SDK');
        }
        await tester.runAsync(() => loadRoboto(fonts));
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final longName = 'Brush management on the north pasture ' * 3;
        final (app, _, _) = await appWithDraft(
          practices: [
            limitedBrush(const [2030], description: longName.trim()),
          ],
        );
        await app.pump(tester);
        useScreen(tester, width: 320);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text('Continue'));
        await tapVisible(tester, find.textContaining('Brush management on'));
        expect(tester.takeException(), isNull);

        // The error with no year chosen, and the advice before it.
        await tapVisible(tester, chip(2030));
        expect(find.text('Choose at least one year'), findsOneWidget);
        await tapVisible(tester, chip(2030));
        expect(
          find.byKey(const ValueKey('practice-years-advice')),
          findsOneWidget,
        );
        await tapVisible(tester, chip(2030));
        await tapVisible(tester, chip(2025));
        await tapVisible(tester, chip(2025));
        expect(find.text('Choose at least one year'), findsOneWidget);
        await tester.ensureVisible(everyYearSwitch());
        await tester.pumpAndSettle();
        expect(tester.getRect(everyYearSwitch()).right, lessThanOrEqualTo(320));
        expect(chipYears(tester), hasLength(6));
        for (final year in [2024, 2025, 2026, 2027, 2028, 2030]) {
          await tester.ensureVisible(chip(year));
          await tester.pumpAndSettle();
          final rect = tester.getRect(chip(year));
          expect(rect.left, greaterThanOrEqualTo(0), reason: '$year');
          expect(rect.right, lessThanOrEqualTo(320), reason: '$year');
          expect(rect.height, greaterThanOrEqualTo(48), reason: '$year');
        }
        expect(tester.takeException(), isNull);
        expect(clippedTexts(tester), isEmpty);
        await expectGuidelines(tester, 'Practice editor');

        await tapVisible(tester, chip(2030));
        await saveEditor(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(find.textContaining('Only in 2030'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await next(tester);
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        final advice = find.textContaining('outside the plan years');
        await tester.ensureVisible(advice);
        await tester.pumpAndSettle();
        expect(tester.getRect(advice).right, lessThanOrEqualTo(320));
        final only = find.text('Only in 2030');
        await tester.ensureVisible(only);
        await tester.pumpAndSettle();
        expect(tester.getRect(only).right, lessThanOrEqualTo(320));
        expect(tester.takeException(), isNull);
        expect(clippedTexts(tester), isEmpty);
        await expectGuidelines(tester, 'Review');
      },
    );
  }
}
