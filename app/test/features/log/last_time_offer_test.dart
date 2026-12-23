// S11-2 AC2 and AC3: "Same as Apr 20, 2025? Milo" with "Use these" on Log
// work and Edit entry (features/log/detail_questions.dart, LastTimeOffer;
// docs/design/log-details.md 6.7).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_detail_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/census_form_helpers.dart';
import '../../support/discard_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/test_app.dart';

PracticeFields _practice(String catalogKey, Activity activity) =>
    PracticeFields(
      activity: activity,
      description: 'The practice',
      unit: PracticeUnit.acres,
      catalogKey: catalogKey,
    );

final _plots = _practice('food_plots_warm_season', Activity.supplementalFood);
final _brush = _practice('brush_management', Activity.habitatControl);

Finder get _line => find.byKey(const ValueKey('last-time'));
Finder get _use => find.byKey(const ValueKey('last-time-use'));
Finder _question(String key) => find.byKey(ValueKey('detail-$key'));
Finder get _crops => find.descendant(
  of: _question('food_plot.crops'),
  matching: find.byType(TextFormField),
);
Finder _entryField(String label) => find.widgetWithText(TextFormField, label);

String _textOf(WidgetTester tester, Finder field) =>
    tester.widget<TextFormField>(field).controller!.text;

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

void main() {
  late TestApp app;
  late Property property;

  Future<PlannedPractice> ranch(
    WidgetTester tester,
    PracticeFields practice, {
    WorkDetails Function()? workDetails,
  }) async {
    app = TestApp(moreDetailsOpen: false, workDetails: workDetails);
    property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    final (_, added) = await app.addPlan(
      property.id,
      startYear: 2025,
      practices: [practice],
    );
    await app.pump(tester);
    return added.single;
  }

  Future<LogEntry> logged(
    WidgetTester tester,
    PlannedPractice practice,
    DateTime date, [
    Map<String, (DetailKind, String)> answers = const {},
  ]) {
    app.now = app.now.add(const Duration(seconds: 1));
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(entryServiceProvider)
        .add(
          EntryFields(
            propertyId: property.id,
            practiceKey: practice.practiceKey,
            activity: practice.activity,
            startDate: date,
            amount: 7,
            unit: practice.unit,
            notes: 'Last year\'s notes',
          ),
          detailChanges: DetailChanges(
            now: {
              for (final MapEntry(:key, :value) in answers.entries)
                key: value.$2,
            },
            kinds: {
              for (final MapEntry(:key, :value) in answers.entries)
                key: value.$1,
            },
          ),
        );
  }

  const milo = {'food_plot.crops': (DetailKind.text, 'Milo')};
  final april = DateTime.utc(2025, 4, 20);

  group('S11-2 AC2: the line', () {
    testWidgets('S11-2 AC2: it is above the first question with the date and '
        'the answers, and nothing is filled in unasked', (tester) async {
      final plots = await ranch(tester, _plots);
      await logged(tester, plots, april, milo);
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      expect(find.text('Same as Apr 20, 2025? Milo'), findsOneWidget);
      expect(
        tester.getBottomLeft(_line).dy,
        lessThanOrEqualTo(tester.getTopLeft(_question('food_plot.crops')).dy),
      );
      expect(_textOf(tester, _crops), isEmpty);
      // Saved without a tap, the entry has no answer.
      await tapSave(tester);
      expect(await app.db.select(app.db.entryDetails).get(), hasLength(1));
    });

    testWidgets('S11-2 AC2: it goes when the entry has an answer, and is back '
        'when that is cleared', (tester) async {
      final plots = await ranch(tester, _plots);
      await logged(tester, plots, april, milo);
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      await _type(tester, _crops, 'O');
      expect(_line, findsNothing);
      expect(_textOf(tester, _crops), 'O', reason: 'the field kept its focus');
      await _type(tester, _crops, '');
      expect(_line, findsOneWidget);
    });

    testWidgets('S11-2 AC2: no earlier entry with an answer, no line', (
      tester,
    ) async {
      final plots = await ranch(tester, _plots);
      await logged(tester, plots, april);
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      expect(_question('food_plot.crops'), findsOneWidget);
      expect(_line, findsNothing);
    });

    testWidgets('S11-2 AC2: Edit entry has it for an entry with no answer, '
        'from an entry before it; an answered one has none', (tester) async {
      final plots = await ranch(tester, _plots);
      await logged(tester, plots, april, milo);
      final bare = await logged(tester, plots, DateTime.utc(2025, 10, 1));
      final answered = await logged(tester, plots, DateTime.utc(2026, 3, 1), {
        'food_plot.crops': (DetailKind.text, 'Oats'),
      });
      await pushTo(tester, AppRoutes.editEntry(bare.id));
      expect(find.text('Same as Apr 20, 2025? Milo'), findsOneWidget);
      await tester.tap(_use);
      await tester.pumpAndSettle();
      await tapSave(tester);
      final rows = await app.db.select(app.db.entryDetails).get();
      expect(
        rows.singleWhere((row) => row.logEntryId == bare.id).value,
        'Milo',
      );
      await pushTo(tester, AppRoutes.editEntry(answered.id));
      expect(_textOf(tester, _crops), 'Oats');
      expect(_line, findsNothing);
    });
  });

  group('S11-2 AC3: "Use these"', () {
    testWidgets('S11-2 AC3: it fills every question, the revealed ones too, '
        'and opens "More details" for a folded one; the amount, the date and '
        'the notes stay as they are', (tester) async {
      final brush = await ranch(tester, _brush);
      await logged(tester, brush, april, {
        'brush.method': (DetailKind.choices, '["chemical","dozer"]'),
        'brush.herbicide': (DetailKind.text, 'Remedy'),
        'brush.pattern': (DetailKind.choice, 'strips'),
      });
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      final date = _textOf(tester, _entryField('Date'));
      expect(_question('brush.pattern'), findsNothing, reason: 'folded');
      await tapShown(tester, _use);
      expect(_line, findsNothing);
      expect(find.text('Dozer, Herbicide'), findsOneWidget);
      expect(find.text('Remedy'), findsOneWidget);
      expect(_question('brush.strip_width'), findsOneWidget);
      await typeANumber(tester);
      expect(_textOf(tester, _entryField('Acres')), isEmpty);
      expect(_textOf(tester, _entryField('Notes')), isEmpty);
      expect(_textOf(tester, _entryField('Date')), date);
      await tapSave(tester);
      final entry = (await liveEntries(app))
          .singleWhere((entry) => entry.startDate != april);
      expect((entry.amount, entry.notes), (null, null));
      expect(
        {
          for (final row in await app.db.select(app.db.entryDetails).get())
            if (row.logEntryId == entry.id) row.detailKey: row.value,
        },
        {
          'brush.method': '["chemical","dozer"]',
          'brush.herbicide': 'Remedy',
          'brush.pattern': 'strips',
        },
      );
    });

    testWidgets('S11-2 AC3: with nothing folded filled, "More details" stays '
        'closed', (tester) async {
      final brush = await ranch(tester, _brush);
      await logged(tester, brush, april, {
        'brush.method': (DetailKind.choices, '["dozer"]'),
      });
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      await tapShown(tester, _use);
      expect(_question('brush.pattern'), findsNothing);
    });

    testWidgets('S11-2 AC3: it is a change: leaving asks', (tester) async {
      final plots = await ranch(tester, _plots);
      await logged(tester, plots, april, milo);
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      await tapShown(tester, _use);
      expect(_textOf(tester, _crops), 'Milo');
      await pageBackDiscarding(tester);
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(await liveEntries(app), hasLength(1));
    });

    testWidgets("S11-2 AC3: a census form's \"More details\" opens too", (
      tester,
    ) async {
      final aerial = await ranch(
        tester,
        censusPractice('Aerial counts', catalogKey: 'aerial_counts'),
        workDetails: () => WorkDetails(
          format: 1,
          version: 1,
          updated: DateTime.utc(2026),
          form: 'pwd888',
          sets: [
            DetailSet(
              key: 'test',
              catalogKeys: const ['aerial_counts'],
              questions: [
                DetailQuestion(
                  setKey: 'test',
                  key: 'folded',
                  kind: DetailKind.number,
                  label: 'Folded question',
                  ask: DetailAsk.more,
                ),
              ],
            ),
          ],
        ),
      );
      await logged(tester, aerial, april, {
        'test.folded': (DetailKind.number, '4'),
      });
      await pushTo(tester, AppRoutes.logPractice(aerial.practiceKey));
      expect(
        find.text('Same as Apr 20, 2025? Folded question: 4'),
        findsOneWidget,
      );
      expect(_question('test.folded'), findsNothing);
      await tapShown(tester, _use);
      expect(_question('test.folded'), findsOneWidget);
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('S11-2 (NFR-5): at 320 dp with 2.0x text, ${brightness.name}, '
        'the line wraps with its button in reach', (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final plots = await ranch(tester, _plots);
      await logged(tester, plots, april, {
        'food_plot.crops': (DetailKind.text, 'Milo, cowpeas and lablab ' * 3),
      });
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      await tester.ensureVisible(_use);
      await tester.pumpAndSettle();
      expect(tester.getRect(_line).right, lessThanOrEqualTo(304));
      expect(tester.getSize(_use).height, greaterThanOrEqualTo(48));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.tap(_use);
      await tester.pumpAndSettle();
      expect(_textOf(tester, _crops), startsWith('Milo, cowpeas'));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
