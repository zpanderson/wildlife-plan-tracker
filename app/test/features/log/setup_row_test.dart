// S11-1: "About your …" on Log work and Edit entry (features/log/
// setup_row.dart; docs/design/log-details.md 6.7): where it shows, what it
// counts, and the item's editor opened over a half-filled form.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/item_editor_screen.dart';

import '../../support/census_form_helpers.dart' show liveEntries, tapSave;
import '../../support/discard_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/report_review_helpers.dart';

const _size = 'pwd888.food.food_plots.size';
const _fenced = 'pwd888.food.food_plots.fenced';

Finder get _row => find.byKey(const ValueKey('setup-row'));
Finder get _editor => find.byType(ReportItemEditorScreen);
Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

/// The row's words.
String _words(WidgetTester tester) => tester
    .widget<Text>(find.descendant(of: _row, matching: find.byType(Text)))
    .data!;

/// Chooses [day] of the month [monthsBack] months before the date's.
Future<void> _pickDate(
  WidgetTester tester, {
  required int monthsBack,
  required String day,
}) async {
  await _tap(tester, _field('Date'));
  for (var i = 0; i < monthsBack; i++) {
    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(day));
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

void main() {
  late ReviewWorld w;

  setUp(() => w = ReviewWorld());

  /// Home Ranch with a plan from 2025 of the catalog practice [catalogKey]
  /// alone, pumped at Home.
  Future<PlannedPractice> ranch(
    WidgetTester tester,
    String catalogKey,
    Activity activity,
  ) async {
    w.ranch = await w.app.addProperty('Home Ranch');
    await w.app.setLastProperty(w.ranch.id);
    final (_, added) = await w.app.addPlan(
      w.ranch.id,
      startYear: 2025,
      practices: [
        PracticeFields(
          activity: activity,
          description: 'The practice',
          unit: PracticeUnit.acres,
          catalogKey: catalogKey,
        ),
      ],
    );
    await w.pump(tester);
    return added.single;
  }

  Future<PlannedPractice> foodPlots(WidgetTester tester) =>
      ranch(tester, 'food_plots_warm_season', Activity.supplementalFood);

  Future<void> logWork(WidgetTester tester, PlannedPractice practice) =>
      w.push(tester, AppRoutes.logPractice(practice.practiceKey));

  group('S11-1 AC1: the row', () {
    testWidgets('S11-1 AC1: it is under Photos on the plain form, with how '
        'many of the lines are answered', (tester) async {
      final plots = await foodPlots(tester);
      await w.answer(2026, {_fenced: 'no'});
      await logWork(tester, plots);
      expect(_words(tester), 'About your food plots in 2026 · 1 of 3 answered');
      final photos = tester.getBottomLeft(find.text('Photos')).dy;
      expect(tester.getTopLeft(_row).dy, greaterThan(photos));
      expect(
        tester.getTopLeft(_row).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('more-details'))).dy,
        ),
      );
    });

    testWidgets('S11-1 AC1: what the log fills in counts as answered, as on '
        'the review', (tester) async {
      final plots = await foodPlots(tester);
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: plots,
        date: DateTime.utc(2026, 4, 12),
        amount: 2,
      );
      await logWork(tester, plots);
      expect(_words(tester), endsWith('1 of 3 answered'), reason: 'its size');
    });

    testWidgets("S11-1 AC1: the year is the entry's, and follows its date", (
      tester,
    ) async {
      final plots = await foodPlots(tester);
      await w.answer(2025, {_size: '2', _fenced: 'yes'});
      await logWork(tester, plots);
      expect(_words(tester), 'About your food plots in 2026 · 0 of 3 answered');
      await _pickDate(tester, monthsBack: 11, day: '9');
      expect(_words(tester), 'About your food plots in 2025 · 2 of 3 answered');
      await _tap(tester, _row);
      expect(tester.widget<ReportItemEditorScreen>(_editor).year, 2025);
    });

    testWidgets("S11-1 AC1: Edit entry has it, for that entry's year", (
      tester,
    ) async {
      final plots = await foodPlots(tester);
      final entry = await w.app.logWork(
        propertyId: w.ranch.id,
        practice: plots,
        date: DateTime.utc(2025, 4, 12),
      );
      await w.push(tester, AppRoutes.editEntry(entry.id));
      expect(_words(tester), 'About your food plots in 2025 · 0 of 3 answered');
    });

    testWidgets('S11-1 AC1: a practice with no such lines, and unplanned '
        'work, show no row', (tester) async {
      final brush = await ranch(
        tester,
        'brush_management',
        Activity.habitatControl,
      );
      for (final location in [
        AppRoutes.logPractice(brush.practiceKey),
        AppRoutes.logUnplannedWork(Activity.supplementalFood),
      ]) {
        await w.push(tester, location);
        expect(find.byType(EntryFormScreen), findsOneWidget);
        expect(_row, findsNothing);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });
  });

  group('S11-1 AC5: the practices asked nothing about a job', () {
    for (final (key, activity, words) in [
      ('feeders_and_minerals', Activity.supplementalFood, 'your feeders'),
      ('grazing_management', Activity.habitatControl, 'your grazing system'),
      ('nest_boxes', Activity.supplementalShelter, 'your nest boxes'),
      ('water_source_checks', Activity.supplementalWater, 'your waterers'),
      // A census practice: the census form.
      ('stand_counts', Activity.census, 'your count stands'),
    ]) {
      testWidgets('S11-1 AC5: $key has the row under Photos, and it opens the '
          'editor', (tester) async {
        final practice = await ranch(tester, key, activity);
        await logWork(tester, practice);
        expect(
          _words(tester),
          matches(RegExp('^About $words in 2026 · 0 of [1-5] answered\$')),
        );
        expect(
          tester.getTopLeft(_row).dy,
          greaterThan(tester.getBottomLeft(find.text('Photos')).dy),
        );
        await _tap(tester, _row);
        expect(_editor, findsOneWidget);
        expect(find.byKey(const ValueKey('item-all-lines')), findsOneWidget);
      });
    }
  });

  group('S11-1 AC3: the editor over the form', () {
    testWidgets('S11-1 AC3: its own Save writes the lines; the form under it '
        'keeps what was typed, unasked and unsaved, and the count is right '
        'on return', (tester) async {
      final plots = await foodPlots(tester);
      await logWork(tester, plots);
      await typeANumber(tester);
      await _type(tester, _field('Acres'), '2');
      await _type(tester, _field('Notes'), 'North plot');
      await _type(
        tester,
        find.descendant(
          of: find.byKey(const ValueKey('detail-food_plot.crops')),
          matching: find.byType(TextFormField),
        ),
        'Milo',
      );
      await _tap(tester, _row);
      expect(discardChangesDialog, findsNothing);
      await _tap(tester, find.byKey(const ValueKey('item-choice-$_fenced-no')));
      await _tap(tester, find.byKey(const ValueKey('item-editor-save')));
      expect(_editor, findsNothing);
      expect(await liveEntries(w.app), isEmpty, reason: 'the form not saved');
      expect(await w.storedAnswers(2026), {_fenced: ('no', null)});
      expect(_words(tester), endsWith('1 of 3 answered'));
      expect(find.text('North plot'), findsOneWidget);
      expect(find.text('Milo'), findsOneWidget);
      await tapSave(tester);
      final entry = (await liveEntries(w.app)).single;
      expect((entry.amount, entry.notes), (2, 'North plot'));
    });

    testWidgets('S11-1 AC3: leaving the changed editor asks about it alone, '
        'and the form still asks about its own', (tester) async {
      final plots = await foodPlots(tester);
      await logWork(tester, plots);
      await _type(tester, _field('Notes'), 'North plot');
      await _tap(tester, _row);
      await _tap(tester, find.byKey(const ValueKey('item-choice-$_fenced-no')));
      await pageBackDiscarding(tester);
      expect(_editor, findsNothing);
      expect(await w.storedAnswers(2026), isEmpty);
      expect(_words(tester), endsWith('0 of 3 answered'));
      expect(find.text('North plot'), findsOneWidget);
      await pageBackDiscarding(tester);
      expect(find.byType(EntryFormScreen), findsNothing);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('S11-1 (NFR-5): at 320 dp with 2.0x text, ${brightness.name}, '
        'the row and the editor it opens fit, and every target is 48 dp', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final boxes = await ranch(
        tester,
        'nest_boxes',
        Activity.supplementalShelter,
      );
      await w.answer(2025, {'pwd888.shelter.nest_boxes.cavity': 'yes'});
      await logWork(tester, boxes);
      await tester.ensureVisible(_row);
      await tester.pumpAndSettle();
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.descendant(of: _row, matching: find.byType(RichText)).first,
            )
            .didExceedMaxLines,
        isFalse,
      );
      await expectReviewGuidelines(tester, 'the row');
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await _tap(tester, _row);
      expect(find.text(useAnswersFromYearLabel(2025)), findsOneWidget);
      await expectReviewGuidelines(tester, 'the editor');
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.ensureVisible(find.byKey(const ValueKey('item-all-lines')));
      await tester.pumpAndSettle();
      await expectReviewGuidelines(tester, "TPWD's lines");
      expect(tester.takeException(), isNull);
    });
  }
}
