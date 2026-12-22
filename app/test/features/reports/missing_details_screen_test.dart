// S10-6: what the review shows of the details logged work is missing
// (features/reports/; log details design 6.8; D88): the marks in "The
// form", the advice with "Add details", and the page it opens
// (missing_details_screen.dart).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/item_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/missing_details_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/food_plot_year.dart';
import '../../support/report_review_helpers.dart';
import '../../support/test_dates.dart';

const _advice = 'Work you logged is missing details on 4 lines of the form.';

void main() {
  late ReviewWorld w;
  late LogEntry warm;
  late LogEntry cool;

  setUp(() async {
    w = ReviewWorld(now: localMoment(2026, 12, 22, 9));
    final year = await seedFoodPlots(w.app);
    w.ranch = year.ranch;
    (warm, cool) = (year.warm, year.cool);
  });

  Future<void> openReport(WidgetTester tester) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
  }

  Finder missing(String field) =>
      find.byKey(ValueKey('report-missing-${foodPlotField(field)}'));
  Finder entryRow(LogEntry entry) =>
      find.byKey(ValueKey('missing-entry-${entry.id}'));
  final foodPlots = find.byKey(const ValueKey('missing-item-food.food_plots'));
  final addDetails = find.text(addDetailsLabel);

  Future<void> back(WidgetTester tester) async {
    w.container(tester).read(routerProvider).pop();
    await tester.pumpAndSettle();
  }

  testWidgets('S10-6: the review marks both crop lines, "Fenced" and '
      '"Irrigated"; an answer takes its mark away, and "Build PDF" is on '
      'throughout', (tester) async {
    await openReport(tester);
    await showInReview(tester, missing('fenced'));
    for (final field in [
      'fenced',
      'irrigated',
      'cool_season.crops',
      'warm_season.crops',
    ]) {
      expect(missing(field), findsOneWidget, reason: field);
      expect(
        textsIn(tester, reviewField(foodPlotField(field))),
        contains(missingLabel),
        reason: field,
      );
    }
    // "Size" has the plots' acres; lines not asked for stay hidden.
    expect(reviewField(foodPlotField('size')), findsOneWidget);
    expect(missing('size'), findsNothing);
    expect(reviewField(foodPlotField('annual_native')), findsNothing);
    final build = find.byKey(const ValueKey('build-pdf'));
    expect(tester.widget<ButtonStyleButton>(build).enabled, isTrue);

    await answerJob(w.app, warm.id, 'Milo, cowpeas');
    await w.answer(2026, {foodPlotField('fenced'): 'no'});
    await tester.pumpAndSettle();
    expect(missing('warm_season.crops'), findsNothing);
    expect(missing('fenced'), findsNothing);
    expect(
      tester
          .widget<Text>(
            find.byKey(
              ValueKey('report-value-${foodPlotField('warm_season.crops')}'),
            ),
          )
          .data,
      'Milo, cowpeas (2 acres, Apr 12)',
    );
    expect(missing('irrigated'), findsOneWidget);
    expect(missing('cool_season.crops'), findsOneWidget);
  });

  testWidgets('S10-6: several boxes left blank are one line, "Missing" once', (
    tester,
  ) async {
    // The review's ranch: 12.5 acres of brush cleared, by no method said.
    w = ReviewWorld();
    await w.seedRanch();
    await openReport(tester);
    const mechanical = 'pwd888.habitat.brush_management.mechanical';
    final line = find.byKey(const ValueKey('report-missing-line-$mechanical'));
    await showInReview(tester, line);
    expect(textsIn(tester, line), [
      'Check method of brush management:',
      missingLabel,
    ]);
    expect(reviewField(mechanical), findsNothing);
  });

  testWidgets('S10-6: "Add details" opens the entries to finish and the '
      'setup to fill in; each row opens its form, and leaves once it is '
      'answered; at the end nothing is missing and the advice is gone', (
    tester,
  ) async {
    await openReport(tester);
    expect(find.text(_advice), findsOneWidget);
    await tapInReview(tester, addDetails);
    expect(find.byType(MissingDetailsScreen), findsOneWidget);
    expect(textsIn(tester, entryRow(warm)), [
      'Apr 12 · Warm-season food plots · 2 acres',
      'What did you plant?',
    ]);
    expect(textsIn(tester, entryRow(cool)), [
      'Oct 3 · Cool-season food plots · 2 acres',
      'What did you plant?',
    ]);
    expect(textsIn(tester, foodPlots), ['Food plots', 'Fenced · Irrigated']);

    // Each entry opens Edit entry. The answers are saved as it saves them
    // (its questions are S10-4's).
    for (final (entry, crops) in [
      (warm, 'Milo, cowpeas'),
      (cool, 'Wheat, oats, clover'),
    ]) {
      await tester.tap(entryRow(entry));
      await tester.pumpAndSettle();
      expect(find.byType(EditEntryScreen), findsOneWidget);
      await answerJob(w.app, entry.id, crops);
      await back(tester);
      expect(find.byType(MissingDetailsScreen), findsOneWidget);
      expect(entryRow(entry), findsNothing);
    }
    expect(find.text(entriesToFinishTitle), findsNothing);

    // The setup, in the item's editor.
    await tester.tap(foodPlots);
    await tester.pumpAndSettle();
    expect(find.byType(ReportItemEditorScreen), findsOneWidget);
    for (final choice in ['fenced-no', 'irrigated-yes']) {
      final chip = find.byKey(ValueKey('item-choice-${foodPlotField(choice)}'));
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('item-editor-save')));
    await tester.pumpAndSettle();
    expect(find.text(nothingMissingText), findsOneWidget);

    await back(tester);
    expect(find.byType(ReportScreen), findsOneWidget);
    expect(addDetails, findsNothing);
    expect(find.textContaining('missing details'), findsNothing);
  });

  testWidgets('S10-6: of two warm-season plantings with one answered, no '
      'line is missing, but a note with "Add details" still leads to the '
      'other; its answer takes the note away', (tester) async {
    final practices = await w.app.plans.getPractices(
      (await w.app.plans.getVersions(w.ranch.id)).single.id,
    );
    final second = await w.app.logWork(
      propertyId: w.ranch.id,
      practice: practices.first,
      date: DateTime.utc(2026, 5, 20),
      amount: 2,
    );
    await answerJob(w.app, warm.id, 'Milo, cowpeas');
    await answerJob(w.app, cool.id, 'Wheat, oats, clover');
    await w.answer(2026, {
      foodPlotField('fenced'): 'no',
      foodPlotField('irrigated'): 'yes',
    });
    await openReport(tester);
    const note = '1 entry could say more about the work.';
    expect(find.text(note), findsOneWidget);
    expect(find.textContaining('missing details'), findsNothing);
    await showInReview(tester, reviewField(foodPlotField('warm_season.crops')));
    expect(missing('warm_season.crops'), findsNothing);

    final scrollable = find.byType(Scrollable).first;
    tester.state<ScrollableState>(scrollable).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tapInReview(tester, addDetails);
    expect(entryRow(second), findsOneWidget);
    expect(entryRow(warm), findsNothing);
    expect(entryRow(cool), findsNothing);
    expect(foodPlots, findsNothing);
    await answerJob(w.app, second.id, 'Sunflowers');
    await tester.pumpAndSettle();
    expect(find.text(nothingMissingText), findsOneWidget);
    await back(tester);
    expect(find.text(note), findsNothing);
    expect(addDetails, findsNothing);
  });

  testWidgets('S10-6: with no year, the page is not found', (tester) async {
    await w.pump(tester);
    await w.push(
      tester,
      '/properties/${w.ranch.id}/annual-report/missing-details',
    );
    expect(find.byType(MissingDetailsScreen), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S10-6: at 320 dp and 200% text, ${brightness.name}: nothing '
        'overflows, every target is at least 48 dp and the text stands '
        'out', (tester) async {
      tester.view.physicalSize = const Size(640, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      Future<void> check(String where) async {
        expect(tester.takeException(), isNull, reason: where);
        await expectReviewGuidelines(tester, where);
        final handle = tester.ensureSemantics();
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      }

      await openReport(tester);
      await showInReview(tester, missing('irrigated'));
      await check('the marks');
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        addDetails,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await check('the advice');
      await tester.tap(addDetails);
      await tester.pumpAndSettle();
      await check('the page');
      await tester.scrollUntilVisible(
        foodPlots,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await check('the end of the page');
    });
  }
}
