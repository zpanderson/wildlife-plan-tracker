// QA's tests of the item editor (features/reports/item_editor_screen.dart;
// S06-9; reports design 6.1; D41, D42, NFR-14, NFR-15), filed by unit
// (T1); helpers only from `test/support/` (T2).
//
// QA Sprint 6 round 4 (2026-12-10): a field the user doesn't touch, whose
// app value is longer than its blank takes (Part I's owners joined, a
// practice's dates of work), must not stop Save of the fields the user
// changed: Save writes only those (S06-4 AC3), and the app's value isn't
// an answer the user typed.
//
// QA Sprint 6 round 5 (2026-12-10): D06-2's retest (the accounts joined
// past 200, Back with no change, a long app value typed into) and the
// counter "12/2,000" (S06-9 AC1 as updated): emoji count one each, the
// limit exactly, its colors and what a screen reader hears.
//
// QA Sprint 6 round 7 (2026-12-11): observation 18's test is no longer
// "(as built)": the analyst closed it "No change" (T3).
//
// QA Sprint 11 round 1 (2026-12-23), S11-1 AC4: "Use 2025's answers" and
// what the report then says: unchanged when left without Save, and the
// log's own acres again after Save and "Use the app's value".
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/report_providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/report/form_values.dart';
import 'package:wildlife_plan_tracker/core/domain/report/report_review.dart';
import 'package:wildlife_plan_tracker/features/reports/item_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/reports/report_screen.dart';

import '../../support/discard_helpers.dart' show pageBackDiscarding;
import '../../support/food_plot_year.dart'
    show foodPlotField, foodPlotPractices;
import '../../support/report_review_helpers.dart';

/// Three owners whose names (each within the owner's 100 characters) join
/// to more than the 200 characters Part I's line takes.
const _owners = [
  'The Margaret Anne and Robert James Fitzgerald Family Revocable Trust',
  'Fitzgerald-Montgomery Hill Country Land and Cattle Company, LLC',
  'The Eleanor Whitfield Montgomery Irrevocable Grandchildren Trust',
];

/// Eleven burns of five days each in 2026, each a range in one month.
final _burns = [
  for (final (month, day) in [
    (1, 5),
    (1, 19),
    (2, 2),
    (2, 16),
    (3, 2),
    (3, 16),
    (9, 14),
    (10, 5),
    (10, 19),
    (11, 2),
    (11, 16),
  ])
    (DateTime.utc(2026, month, day), DateTime.utc(2026, month, day + 4)),
];

void main() {
  late ReviewWorld w;

  setUp(() => w = ReviewWorld());

  Finder text(String key) => find.byKey(ValueKey('item-text-$key'));

  String typed(WidgetTester tester, String key) => tester
      .widget<TextField>(
        find.descendant(of: text(key), matching: find.byType(TextField)),
      )
      .controller!
      .text;

  Future<void> enter(WidgetTester tester, String key, String value) async {
    await tester.ensureVisible(text(key));
    await tester.pumpAndSettle();
    await tester.enterText(text(key), value);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('item-editor-save')));
    await tester.pumpAndSettle();
  }

  Future<void> openEditor(WidgetTester tester, String item) async {
    await w.pump(tester);
    await w.push(tester, AppRoutes.annualReport(w.ranch.id, 2026));
    await w.push(tester, AppRoutes.reportItem(w.ranch.id, 2026, item));
    expect(find.byType(ReportItemEditorScreen), findsOneWidget);
  }

  group('QA S06-9 AC1, AC2 (round 4): an app value longer than its blank', () {
    testWidgets("QA S06-9 AC2 (round 4, D06-2): Part I's owners joined run "
        'past the line\'s 200 characters; with only the phone typed, Save '
        "writes the phone alone and closes (the owners' line, untouched, "
        "is the app's value, not an answer)", (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Fitzgerald Ranch', county: 'Llano'),
        owners: _owners,
        accountNumbers: ['R-0001'],
      );
      await w.app.setLastProperty(w.ranch.id);
      await openEditor(tester, 'part1');
      const owners = 'pwd888.part1.owner_name';
      const phone = 'pwd888.part1.phone';
      expect(typed(tester, owners).length, greaterThan(200));
      await enter(tester, phone, '512-555-0100');
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(find.byType(ReportScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), {phone: ('512-555-0100', null)});
    });

    testWidgets('QA S06-9 AC2 (round 4, D06-2): a practice burned eleven '
        'times in five-day ranges, whose dates of work run past the line\'s '
        '200 characters; with only the acres typed, Save writes the acres '
        'alone and closes', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Burn Ranch', county: 'Llano'),
      );
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: [
          PracticeFields(
            activity: Activity.habitatControl,
            description: 'Prescribed burning',
            unit: PracticeUnit.acres,
            catalogKey: 'prescribed_burning',
          ),
        ],
      );
      for (final (start, end) in _burns) {
        await w.app.entries.add(
          EntryFields(
            propertyId: w.ranch.id,
            practiceKey: practices.single.practiceKey,
            activity: Activity.habitatControl,
            startDate: start,
            endDate: end,
            amount: 40,
            unit: PracticeUnit.acres,
          ),
        );
      }
      await openEditor(tester, 'habitat.prescribed_burning');
      const dates = 'pwd888.habitat.prescribed_burning.burn_date';
      const acres = 'pwd888.habitat.prescribed_burning.acres';
      expect(typed(tester, dates), endsWith('; and 1 more'));
      expect(typed(tester, dates).length, greaterThan(200));
      await enter(tester, acres, '400');
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {acres: ('400', null)});
    });
  });

  group('QA S06-9 (round 5): D06-2 retested, and the counter', () {
    const phone = 'pwd888.part1.phone';
    const accounts = 'pwd888.part1.account_number';
    const owners = 'pwd888.part1.owner_name';
    const additional = 'pwd888.habitat.brush_management.additional';
    const family = '\u{1F468}‍\u{1F469}‍\u{1F467}';
    const flag = '\u{1F1FA}\u{1F1F8}';
    const thumb = '\u{1F44D}\u{1F3FD}';

    Finder errorUnder(String key, String message) =>
        find.descendant(of: text(key), matching: find.text(message));

    Text counter(WidgetTester tester, String shown) => tester.widget<Text>(
      find.descendant(of: text(additional), matching: find.text(shown)),
    );

    testWidgets('QA S06-9 AC2 (round 5, D06-2): twelve accounts joined past '
        "Part I's 200 characters, untouched: Back with no change asks "
        'nothing, and Save with only the phone typed writes the phone alone '
        'and closes', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Account Ranch', county: 'Llano'),
        owners: ['Pat Smith'],
        accountNumbers: [
          for (var i = 1; i <= 12; i++)
            'R-${i.toString().padLeft(2, '0')}-0000-0000-0000',
        ],
      );
      await w.app.setLastProperty(w.ranch.id);
      await openEditor(tester, 'part1');
      expect(typed(tester, accounts).length, greaterThan(200));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(find.byType(ReportScreen), findsOneWidget);
      await w.push(tester, AppRoutes.reportItem(w.ranch.id, 2026, 'part1'));
      await enter(tester, phone, '512-555-0100');
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {phone: ('512-555-0100', null)});
    });

    testWidgets('QA S06-9 AC1, AC2 (round 5, D06-2): a long app value the '
        'user types into is an answer, checked as typed: past 200 it shows '
        'its error and Save writes nothing and stays; typed short again, '
        'Save writes it', (tester) async {
      w.ranch = await w.app.seedProperty(
        const PropertyFields(name: 'Fitzgerald Ranch', county: 'Llano'),
        owners: _owners,
      );
      await w.app.setLastProperty(w.ranch.id);
      await openEditor(tester, 'part1');
      final appValue = typed(tester, owners);
      expect(appValue.length, greaterThan(200));
      expect(errorUnder(owners, 'Use 200 characters or fewer'), findsNothing);
      // One letter added to the app's value makes it the user's answer.
      await enter(tester, owners, '${appValue}s');
      expect(errorUnder(owners, 'Use 200 characters or fewer'), findsOne);
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsOneWidget);
      expect(await w.storedAnswers(2026), isEmpty);
      await enter(tester, owners, 'The Fitzgerald family');
      expect(errorUnder(owners, 'Use 200 characters or fewer'), findsNothing);
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {
        owners: ('The Fitzgerald family', null),
      });
    });

    testWidgets('QA S06-9 AC1 (round 5): the counter counts an emoji family, '
        'a flag and a thumb with its skin tone as one character each, as the '
        'length check does; at 2,000 exactly it is gray with no error, past '
        "it the error's color with the error; a screen reader hears how "
        'many are left', (tester) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      final colors = Theme.of(tester.element(text(additional))).colorScheme;
      final localizations = MaterialLocalizations.of(
        tester.element(text(additional)),
      );

      await enter(tester, additional, '');
      expect(counter(tester, '0/2,000').style?.color, colors.onSurfaceVariant);

      await enter(tester, additional, '$family$flag${thumb}ab');
      expect(counter(tester, '5/2,000').style?.color, colors.onSurfaceVariant);
      expect(
        counter(tester, '5/2,000').semanticsLabel,
        localizations.remainingTextFieldCharacterCount(1995),
      );

      await enter(tester, additional, '${'x' * 1997}$family$flag$thumb');
      expect(
        counter(tester, '2,000/2,000').style?.color,
        colors.onSurfaceVariant,
      );
      expect(
        errorUnder(additional, 'Use 2,000 characters or fewer'),
        findsNothing,
      );
      expect(
        counter(tester, '2,000/2,000').semanticsLabel,
        localizations.remainingTextFieldCharacterCount(0),
      );

      await enter(tester, additional, '${'x' * 1998}$family$flag$thumb');
      expect(counter(tester, '2,001/2,000').style?.color, colors.error);
      expect(
        errorUnder(additional, 'Use 2,000 characters or fewer'),
        findsOneWidget,
      );
      expect(
        counter(tester, '2,001/2,000').semanticsLabel,
        localizations.remainingTextFieldCharacterCount(0),
      );
    });

    // Observation 18 was closed "No change" on 2026-12-11, so this test
    // lost "(as built)" in QA round 7 (T3).
    testWidgets('QA S06-9 AC1 (round 5, observation 18): 2,000 '
        'characters and a space read "2,001/2,000" in the error\'s color, '
        'but no error shows and Save writes the 2,000 characters: the '
        'counter counts the space typed, the check the trimmed text', (
      tester,
    ) async {
      await w.seedRanch();
      await openEditor(tester, 'habitat.brush_management');
      final colors = Theme.of(tester.element(text(additional))).colorScheme;
      await enter(tester, additional, '${'x' * 2000} ');
      expect(counter(tester, '2,001/2,000').style?.color, colors.error);
      expect(
        errorUnder(additional, 'Use 2,000 characters or fewer'),
        findsNothing,
      );
      await save(tester);
      expect(find.byType(ReportItemEditorScreen), findsNothing);
      expect(await w.storedAnswers(2026), {additional: ('x' * 2000, null)});
    });
  });

  group("QA S11-1 AC4 (round 1): \"Use 2025's answers\" and the report", () {
    final size = foodPlotField('size');
    final fenced = foodPlotField('fenced');
    final useEarlier = find.byKey(const ValueKey('item-use-earlier'));

    /// What the 2026 report says on every line of the item.
    Map<String, String> lines(WidgetTester tester) {
      final report = w
          .container(tester)
          .read(yearReportProvider((propertyId: w.ranch.id, year: 2026)))
          .requireValue!;
      return {
        for (final key in [
          size,
          fenced,
          foodPlotField('checked'),
          foodPlotField('irrigated'),
          foodPlotField('additional'),
        ])
          key: report.filledForm[key]!.value,
      };
    }

    // S13-2 (2026-12-23): the copy put last year's 7 over the acres logged,
    // and "Use the app's value" brought them back; it now leaves them.
    testWidgets('QA S11-1 AC4 (round 1), S13-2: left without Save, no line '
        'changes; Save writes the lines copied, and the acres logged were '
        "never last year's", (tester) async {
      w.ranch = await w.app.addProperty('Home Ranch');
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: foodPlotPractices,
      );
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: practices.first,
        date: DateTime.utc(2026, 1, 1),
        amount: 2,
      );
      await w.answer(2025, {size: '7', fenced: 'no'});
      await openEditor(tester, 'food.food_plots');
      final before = lines(tester);
      expect(before[size], '2');
      expect(typed(tester, size), '2');

      await tester.tap(useEarlier);
      await tester.pumpAndSettle();
      expect(typed(tester, size), '2');
      expect(find.text(copiedFromText(2025)), findsOneWidget);
      await pageBackDiscarding(tester);
      expect(lines(tester), before);
      expect(await w.storedAnswers(2026), isEmpty);

      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'food.food_plots'),
      );
      expect(typed(tester, size), '2');
      await tester.tap(useEarlier);
      await tester.pumpAndSettle();
      await save(tester);
      expect(lines(tester), {...before, fenced: 'no'});
      expect(await w.storedAnswers(2026), {fenced: ('no', 2025)});
    });

    testWidgets("D13-1: last year's acres copied by an earlier version give "
        "way to this year's, and a number typed over them stays", (
      tester,
    ) async {
      w.ranch = await w.app.addProperty('Home Ranch');
      await w.app.setLastProperty(w.ranch.id);
      final (_, practices) = await w.app.addPlan(
        w.ranch.id,
        startYear: 2025,
        practices: foodPlotPractices,
      );
      await w.app.logWork(
        propertyId: w.ranch.id,
        practice: practices.first,
        date: DateTime.utc(2026, 1, 1),
        amount: 2,
      );
      await w.answer(2025, {size: '7', fenced: 'no'});
      // As the copy was: no line was left to the app.
      await w.service.startFromYear(
        w.form,
        w.ranch.id,
        2026,
        appFilled: (_) => const {},
      );
      await openEditor(tester, 'food.food_plots');
      expect(lines(tester), containsPair(size, '2'));
      expect(typed(tester, size), '2');
      expect(find.byKey(ValueKey('item-copied-$size')), findsNothing);
      expect(find.byKey(ValueKey('item-use-app-$size')), findsNothing);
      // Saved untouched, the copy is still there, and still gives way.
      await save(tester);
      expect(await w.storedAnswers(2026), {
        size: ('7', 2025),
        fenced: ('no', 2025),
      });
      await w.push(
        tester,
        AppRoutes.reportItem(w.ranch.id, 2026, 'food.food_plots'),
      );
      await enter(tester, size, '3');
      await save(tester);
      expect(lines(tester), containsPair(size, '3'));
    });
  });
}
