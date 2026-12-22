// S10-4: Log work asks about the job (docs/design/log-details.md 6.7,
// 6.10; D84, D88). The practice's questions on the plain form, on each
// census form and on Edit entry: where each shows, by kind, what Save
// writes, and what leaving asks. Run with the fold at the app's default
// (closed until opened).
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_kinds.dart';
import 'package:wildlife_plan_tracker/core/domain/details/work_details.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/log/census/census_parts.dart';
import 'package:wildlife_plan_tracker/features/log/detail_questions.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/census_form_helpers.dart';
import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart' show refuseWrites;
import '../../support/schedule_helpers.dart' show pushTo;
import '../../support/test_app.dart';

PracticeFields _practice(
  String description,
  Activity activity,
  String? catalogKey,
) => PracticeFields(
  activity: activity,
  description: description,
  unit: PracticeUnit.acres,
  catalogKey: catalogKey,
);

final _foodPlots = _practice(
  'Warm-season food plots',
  Activity.supplementalFood,
  'food_plots_warm_season',
);
final _brush = _practice(
  'Brush management',
  Activity.habitatControl,
  'brush_management',
);
final _aerial = censusPractice('Aerial counts', catalogKey: 'aerial_counts');

/// Home Ranch with a plan of [practice] alone, pumped at Home.
Future<(TestApp, Property, PlannedPractice)> _ranch(
  WidgetTester tester,
  PracticeFields practice, {
  WorkDetails Function()? workDetails,
}) async {
  final app = TestApp(moreDetailsOpen: false, workDetails: workDetails);
  final property = await app.addProperty('Home Ranch');
  await app.setLastProperty(property.id);
  final (_, added) = await app.addPlan(property.id, practices: [practice]);
  await app.pump(tester);
  return (app, property, added.single);
}

/// The app's own write path, so a test's entry is saved as the form's is.
EntryService _service(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)))
        .read(entryServiceProvider);

/// An entry of [practice] on Nov 2, 2026 with [answers], given as (kind,
/// stored value) by detail key.
Future<LogEntry> _logged(
  WidgetTester tester,
  Property property,
  PlannedPractice practice,
  Map<String, (DetailKind, String)> answers,
) => _service(tester).add(
  EntryFields(
    propertyId: property.id,
    practiceKey: practice.practiceKey,
    activity: practice.activity,
    startDate: DateTime.utc(2026, 11, 2),
    amount: 2,
    unit: practice.unit,
  ),
  detailChanges: DetailChanges(
    now: {for (final MapEntry(:key, :value) in answers.entries) key: value.$2},
    kinds: {
      for (final MapEntry(:key, :value) in answers.entries) key: value.$1,
    },
  ),
);

/// Every live answer as stored, by detail key.
Future<Map<String, String?>> _stored(TestApp app) async => {
  for (final row in await app.db.select(app.db.entryDetails).get())
    if (row.deletedAt == null) row.detailKey: row.value,
};

Finder _question(String detailKey) => find.byKey(ValueKey('detail-$detailKey'));
Finder _field(String detailKey) => find.descendant(
  of: _question(detailKey),
  matching: find.byType(TextFormField),
);
Finder _option(String detailKey, String option) =>
    find.byKey(ValueKey('detail-$detailKey-$option'));
Finder _row(String detailKey) => find.byKey(ValueKey('detail-$detailKey-row'));
Finder get _fold => find.byKey(const ValueKey('more-details'));
Finder get _done => find.byKey(const ValueKey('detail-checklist-done'));
Finder _entryField(String label) => find.widgetWithText(TextFormField, label);

/// Expects [finders] on the form from top to bottom.
void _expectOrder(WidgetTester tester, List<Finder> finders) {
  for (final finder in finders) {
    expect(finder, findsOneWidget);
  }
  for (var i = 1; i < finders.length; i++) {
    expect(
      tester.getTopLeft(finders[i]).dy,
      greaterThan(tester.getTopLeft(finders[i - 1]).dy),
      reason: '${finders[i]}',
    );
  }
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

/// A set for spotlight counts and harvest records, which the file asks
/// nothing, so each census form has a first and a folded question.
WorkDetails _censusDetails() => WorkDetails(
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
          key: 'first',
          kind: DetailKind.text,
          label: 'First question',
          ask: DetailAsk.first,
        ),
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
);

void main() {
  group('S10-4: where the questions show', () {
    testWidgets('S10-4: a food plot is asked what was planted, right under '
        'its acres, and the answer is saved with the entry', (tester) async {
      final (app, _, plots) = await _ranch(tester, _foodPlots);
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      _expectOrder(tester, [
        _entryField('Acres'),
        _question('food_plot.crops'),
        _entryField('Notes'),
        _fold,
      ]);
      expect(find.text('What did you plant?'), findsOneWidget);
      expect(
        find.text('Milo, cowpeas, wheat, oats'),
        findsOneWidget,
        reason: 'the hint',
      );
      await _type(tester, _entryField('Acres'), '2');
      await _type(tester, _field('food_plot.crops'), '  Milo and lablab ');
      await tapSave(tester);
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(await _stored(app), {'food_plot.crops': 'Milo and lablab'});
      final entry = (await liveEntries(app)).single;
      final row = (await app.db.select(app.db.entryDetails).get()).single;
      expect(row.logEntryId, entry.id);
      expect(row.createdAt, entry.createdAt);
    });

    testWidgets('S10-4: what an option reveals shows right under its '
        'question; a folded question leads "More details", with what it '
        'reveals under it', (tester) async {
      final (_, _, brush) = await _ranch(tester, _brush);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      expect(_question('brush.herbicide'), findsNothing);
      expect(_question('brush.pattern'), findsNothing, reason: 'folded');
      await tapShown(tester, _row('brush.method'));
      await tapShown(tester, _option('brush.method', 'dozer'));
      await tapShown(tester, _option('brush.method', 'chemical'));
      await tapShown(tester, _done);
      _expectOrder(tester, [
        _entryField('Acres'),
        _question('brush.method'),
        _question('brush.herbicide'),
        _question('brush.rate'),
        _entryField('Notes'),
        _fold,
      ]);
      expect(find.text('Dozer, Herbicide'), findsOneWidget);
      await tapShown(tester, _fold);
      await tapShown(tester, _option('brush.pattern', 'strips'));
      _expectOrder(tester, [
        _fold,
        _question('brush.pattern'),
        _question('brush.strip_width'),
        _question('brush.strip_length'),
        _entryField('Hours worked'),
      ]);
    });

    testWidgets('S10-4: a question revealed by a revealed one shows under '
        'that one, not at the end', (tester) async {
      final (_, _, riparian) = await _ranch(
        tester,
        _practice(
          'Riparian management',
          Activity.habitatControl,
          'riparian_wetland_management',
        ),
      );
      await pushTo(tester, AppRoutes.logPractice(riparian.practiceKey));
      await tapShown(tester, _option('riparian.where', 'riparian'));
      await tapShown(tester, _option('riparian.where', 'wetland'));
      await tapShown(tester, _row('riparian.work'));
      await tapShown(tester, _option('riparian.work', 'planted_trees'));
      await tapShown(tester, _done);
      _expectOrder(tester, [
        _question('riparian.where'),
        _question('riparian.work'),
        _question('riparian.trees'),
        _question('riparian.wetland_work'),
        _entryField('Notes'),
      ]);
    });

    testWidgets('S10-4: a practice with no questions, and unplanned work, '
        'show the form as it was', (tester) async {
      final (_, _, burn) = await _ranch(
        tester,
        _practice(
          'Prescribed burning',
          Activity.habitatControl,
          'prescribed_burning',
        ),
      );
      for (final location in [
        AppRoutes.logPractice(burn.practiceKey),
        AppRoutes.logUnplannedWork(Activity.habitatControl),
      ]) {
        await pushTo(tester, location);
        expect(find.byType(EntryFormScreen), findsOneWidget);
        for (final view in tester.widgetList<DetailQuestionsView>(
          find.byType(DetailQuestionsView, skipOffstage: false),
        )) {
          expect(
            tester.getSize(find.byWidget(view, skipOffstage: false)).height,
            0,
          );
        }
        // The date's link, the amount, then notes one gap below it.
        final amount = tester.getRect(
          find
              .byType(TextFormField)
              .at(location == AppRoutes.logPractice(burn.practiceKey) ? 1 : 2),
        );
        final notes = tester.getRect(_entryField('Notes'));
        expect(notes.top - amount.bottom, 16);
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('S10-4: a questions file that can\'t be read opens the plain '
        'form', (tester) async {
      final (app, _, plots) = await _ranch(
        tester,
        _foodPlots,
        workDetails: () => throw const FormatException('newer'),
      );
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      expect(_question('food_plot.crops'), findsNothing);
      await _type(tester, _entryField('Acres'), '2');
      await tapSave(tester);
      expect(await liveEntries(app), hasLength(1));
    });
  });

  group('S10-4: by kind', () {
    testWidgets('S10-4: up to six options are chips, more are a row with a '
        'checklist; one of several is one chip at most, and tapping it again '
        'clears it', (tester) async {
      final (app, _, predators) = await _ranch(
        tester,
        _practice(
          'Predator control',
          Activity.predatorControl,
          'predator_management',
        ),
      );
      await pushTo(tester, AppRoutes.logPractice(predators.practiceKey));
      // Seven animals: a row. Five ways: chips.
      expect(_row('predator.species'), findsOneWidget);
      expect(find.text(DetailQuestionTexts.chooseAny), findsOneWidget);
      expect(find.byType(FilterChip), findsNWidgets(5));
      await tapShown(tester, _row('predator.species'));
      expect(find.byType(CheckboxListTile), findsNWidgets(7));
      await tapShown(tester, _option('predator.species', 'raccoon'));
      await tapShown(tester, _option('predator.species', 'coyotes'));
      // Closed by a tap outside: what was checked stays.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(DetailChecklistSheet), findsNothing);
      expect(find.text('Coyotes, Raccoons'), findsOneWidget);
      await tapShown(tester, _option('predator.method', 'trapping'));
      await tapShown(tester, _option('predator.method', 'shooting'));
      await tapSave(tester);
      expect(await _stored(app), {
        'predator.species': '["coyotes","raccoon"]',
        'predator.method': '["shooting","trapping"]',
      });
    });

    testWidgets('S10-4: a choice and a yes or no are chips with one chosen at '
        'most; a number is stored as a plain decimal', (tester) async {
      final (app, _, water) = await _ranch(
        tester,
        _practice('Diversion', Activity.erosionControl, 'water_diversion'),
      );
      await pushTo(tester, AppRoutes.logPractice(water.practiceKey));
      await tapShown(tester, _option('diversion.type', 'channel'));
      await tapShown(tester, _option('diversion.type', 'ridge'));
      // The check is beside the word, not over it.
      final ridge = _option('diversion.type', 'ridge');
      expect(
        tester
            .getRect(
              find.descendant(of: ridge, matching: find.byIcon(Icons.check)),
            )
            .right,
        lessThan(
          tester
              .getRect(find.descendant(of: ridge, matching: find.text('Ridge')))
              .left,
        ),
      );
      bool selected(String question, String option) =>
          tester.widget<ChoiceChip>(_option(question, option)).selected;
      expect(selected('diversion.type', 'channel'), isFalse);
      expect(selected('diversion.type', 'ridge'), isTrue);
      await _type(tester, _field('diversion.length'), '1,250.50');
      await tapShown(tester, _fold);
      await tapShown(tester, _option('diversion.vegetated', 'no'));
      await tapShown(tester, _option('diversion.vegetated', 'no'));
      expect(selected('diversion.vegetated', 'no'), isFalse);
      await tapSave(tester);
      expect(await _stored(app), {
        'diversion.type': 'ridge',
        'diversion.length': '1250.5',
      });
    });
  });

  group('S10-4: Save', () {
    testWidgets('S10-4: with every question empty it writes the entry and no '
        'detail row', (tester) async {
      final (app, _, brush) = await _ranch(tester, _brush);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      await _type(tester, _entryField('Acres'), '5');
      await tapSave(tester);
      expect(await liveEntries(app), hasLength(1));
      expect(await app.db.select(app.db.entryDetails).get(), isEmpty);
    });

    testWidgets('S10-4: an answer that no longer shows is cleared, and one '
        'hidden and shown again before Save keeps its text', (tester) async {
      final (app, property, brush) = await _ranch(tester, _brush);
      final entry = await _logged(tester, property, brush, {
        'brush.method': (DetailKind.choices, '["chemical","dozer"]'),
        'brush.herbicide': (DetailKind.text, 'Remedy'),
      });
      Future<void> toggleHerbicide() async {
        await tapShown(tester, _row('brush.method'));
        await tapShown(tester, _option('brush.method', 'chemical'));
        await tapShown(tester, _done);
      }

      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(find.text('Dozer, Herbicide'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Remedy'), findsOneWidget);
      await toggleHerbicide();
      expect(_question('brush.herbicide'), findsNothing);
      await toggleHerbicide();
      expect(find.widgetWithText(TextFormField, 'Remedy'), findsOneWidget);
      await toggleHerbicide();
      await tapSave(tester);
      expect(await _stored(app), {
        'brush.method': '["dozer"]',
        'brush.herbicide': null,
      });
    });

    testWidgets('S10-4 (6.10): a value of the wrong shape blocks Save, under '
        'the fold too, which opens for it; a hidden one never does', (
      tester,
    ) async {
      final (app, _, brush) = await _ranch(tester, _brush);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      await tapShown(tester, _fold);
      await tapShown(tester, _option('brush.pattern', 'strips'));
      await _type(tester, _field('brush.strip_width'), 'x' * 201);
      await tapShown(tester, _fold);
      expect(_question('brush.strip_width'), findsOneWidget);
      await tapSave(tester);
      expect(await liveEntries(app), isEmpty);
      expect(find.text('Use 200 characters or fewer'), findsOneWidget);
      await tapShown(tester, _option('brush.pattern', 'block'));
      await tapSave(tester);
      expect(await liveEntries(app), hasLength(1));
      expect(await _stored(app), {'brush.pattern': 'block'});
    });

    testWidgets('S10-4: a number that isn\'t one says so', (tester) async {
      final (app, _, pond) = await _ranch(
        tester,
        _practice('Pond', Activity.erosionControl, 'pond_construction'),
      );
      await pushTo(tester, AppRoutes.logPractice(pond.practiceKey));
      await _type(tester, _field('pond.surface_acres'), 'two');
      expect(find.text('Enter a number of 0 or more'), findsOneWidget);
      await tapSave(tester);
      expect(await liveEntries(app), isEmpty);
    });

    testWidgets('S10-4: the answers are in the entry\'s own transaction: when '
        'they can\'t be written, neither is the entry, and the form stays', (
      tester,
    ) async {
      final (app, _, plots) = await _ranch(tester, _foodPlots);
      await refuseWrites(app.db, 'entry_details');
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      await _type(tester, _field('food_plot.crops'), 'Milo');
      await tapSave(tester);
      expect(find.text("The entry couldn't be saved."), findsOneWidget);
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(await app.db.select(app.db.logEntries).get(), isEmpty);
    });
  });

  group('S10-4: Edit entry', () {
    testWidgets('S10-4: it shows the stored answers, opens the fold for one '
        'there, writes only what changed and says "Entry updated"', (
      tester,
    ) async {
      final (app, property, brush) = await _ranch(tester, _brush);
      final entry = await _logged(tester, property, brush, {
        'brush.method': (DetailKind.choices, '["dozer"]'),
        'brush.pattern': (DetailKind.choice, 'mosaic'),
      });
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pumpAndSettle();
      expect(find.text('Dozer'), findsOneWidget);
      expect(
        tester.widget<ChoiceChip>(_option('brush.pattern', 'mosaic')).selected,
        isTrue,
      );
      app.now = app.now.add(const Duration(hours: 1));
      await tapShown(tester, _option('brush.pattern', 'block'));
      await tapSave(tester);
      expect(find.text('Entry updated'), findsOneWidget);
      final rows = {
        for (final row in await app.db.select(app.db.entryDetails).get())
          row.detailKey: row,
      };
      expect(rows['brush.pattern']!.value, 'block');
      expect(
        rows['brush.pattern']!.updatedAt.isAfter(
          rows['brush.method']!.updatedAt,
        ),
        isTrue,
      );
    });

    testWidgets('S10-4: answers to another set\'s questions, as after the '
        'plan\'s practice became another, are not asked, written or cleared', (
      tester,
    ) async {
      final (app, property, plots) = await _ranch(tester, _foodPlots);
      final entry = await _logged(tester, property, plots, {
        'brush.method': (DetailKind.choices, '["dozer"]'),
      });
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      expect(_question('brush.method'), findsNothing);
      await _type(tester, _field('food_plot.crops'), 'Oats');
      await tapSave(tester);
      expect(await _stored(app), {
        'brush.method': '["dozer"]',
        'food_plot.crops': 'Oats',
      });
    });

    testWidgets('S10-4 (D16): an option this build doesn\'t know stays '
        'through a change to another', (tester) async {
      final (app, property, brush) = await _ranch(tester, _brush);
      final entry = await _logged(tester, property, brush, {
        'brush.method': (DetailKind.choices, '["dozer","laser"]'),
      });
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await tapShown(tester, _row('brush.method'));
      await tapShown(tester, _option('brush.method', 'dozer'));
      await tapShown(tester, _option('brush.method', 'chain'));
      await tapShown(tester, _done);
      await tapSave(tester);
      expect(await _stored(app), {'brush.method': '["chain","laser"]'});
    });
  });

  group('S10-4 (D42): leaving', () {
    testWidgets('S10-4: Back asks after an answer changed, typed or chosen, '
        'and not once it is as it was', (tester) async {
      final (app, _, brush) = await _ranch(tester, _brush);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      Future<void> toggle(String option) async {
        await tapShown(tester, _row('brush.method'));
        await tapShown(tester, _option('brush.method', option));
        await tapShown(tester, _done);
      }

      await toggle('dozer');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      // Text typed into a question that hides again isn't saved, so it
      // doesn't ask either.
      await toggle('chemical');
      await _type(tester, _field('brush.herbicide'), 'Remedy');
      await toggle('chemical');
      await toggle('dozer');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(await liveEntries(app), isEmpty);
    });

    testWidgets('S10-4: typing an answer alone asks', (tester) async {
      final (app, _, plots) = await _ranch(tester, _foodPlots);
      await pushTo(tester, AppRoutes.logPractice(plots.practiceKey));
      await _type(tester, _field('food_plot.crops'), 'Milo');
      await pageBackDiscarding(tester);
      expect(await liveEntries(app), isEmpty);
    });
  });

  group('S10-4: the census forms', () {
    for (final kind in builtCensusParts.keys) {
      testWidgets('S10-4: ${kind.name}: the first question is on the form '
          'and the folded one leads its "More details"; both are saved with '
          'the record', (tester) async {
        final (app, _, aerial) = await _ranch(
          tester,
          _aerial,
          workDetails: _censusDetails,
        );
        await pushTo(tester, AppRoutes.logPractice(aerial.practiceKey));
        await _type(tester, _field('test.first'), 'Two passes');
        await tapShown(tester, censusRow);
        await tester.tap(kindOption(kind));
        await tester.pumpAndSettle();
        // What was typed before the part was added stays.
        _expectOrder(tester, [_question('test.first'), moreDetails]);
        expect(find.text('Two passes'), findsOneWidget);
        await tapShown(tester, moreDetails);
        final fields = find.byKey(const ValueKey('census-more-details-fields'));
        expect(
          find
              .descendant(of: fields, matching: find.byType(TextFormField))
              .first
              .evaluate()
              .single
              .widget,
          _field('test.folded').evaluate().single.widget,
        );
        await _type(tester, _field('test.folded'), '-1');
        // An error under the closed fold opens it.
        await tapShown(tester, moreDetails);
        expect(_question('test.folded'), findsNothing);
        await tapSave(tester);
        expect(_question('test.folded'), findsOneWidget);
        expect(await liveEntries(app), isEmpty);
        await _type(tester, _field('test.folded'), '3');
        switch (kind) {
          case CensusKind.harvest:
            await tapShown(
              tester,
              find.byKey(const ValueKey('harvest-sex-male')),
            );
          case CensusKind.otherSurvey ||
              CensusKind.count ||
              CensusKind.observation:
            break;
        }
        await tapSave(tester);
        final entry = (await liveEntries(app)).single;
        expect(await _stored(app), {
          'test.first': 'Two passes',
          'test.folded': '3',
        });
        // Edit entry shows them on the same form, with the fold open.
        await pushTo(tester, AppRoutes.editEntry(entry.id));
        expect(find.text('Two passes'), findsOneWidget);
        await _type(tester, _field('test.folded'), '4');
        await tapSave(tester);
        expect((await _stored(app))['test.folded'], '4');
      });
    }

    testWidgets('S10-4: an aerial count is asked its aircraft and how much '
        'was flown', (tester) async {
      final (app, _, aerial) = await _ranch(tester, _aerial);
      await pushTo(tester, AppRoutes.logPractice(aerial.practiceKey));
      await tapShown(tester, _option('aerial.aircraft', 'helicopter'));
      await tapShown(tester, _option('aerial.area', 'other'));
      await _type(tester, _field('aerial.percent'), '75%');
      await tapSave(tester);
      expect(await _stored(app), {
        'aerial.aircraft': 'helicopter',
        'aerial.area': 'other',
        'aerial.percent': '75%',
      });
    });
  });

  for (final brightness in Brightness.values) {
    testWidgets('S10-4 (NFR-5): at 320 dp with 2.0x text, ${brightness.name}, '
        'nothing overflows or is cut and every target is 48 dp', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final (_, _, fence) = await _ranch(
        tester,
        // The longest chips and questions of the file.
        _practice('Fences', Activity.habitatControl, 'fence_modification'),
      );
      await pushTo(tester, AppRoutes.logPractice(fence.practiceKey));
      await tapShown(
        tester,
        _option('fence_mod.technique', 'replace_sections'),
      );
      final chips = find.descendant(
        of: _question('fence_mod.technique'),
        matching: find.byType(FilterChip),
      );
      expect(chips, findsNWidgets(3));
      for (final chip in chips.evaluate()) {
        final rect = tester.getRect(find.byWidget(chip.widget));
        expect(rect.right, lessThanOrEqualTo(304));
        expect(rect.height, greaterThanOrEqualTo(48));
        final text = find.descendant(
          of: find.byWidget(chip.widget),
          matching: find.textContaining('net-wire', findRichText: true),
        );
        expect(
          tester.renderObject<RenderParagraph>(text.first).didExceedMaxLines,
          isFalse,
        );
      }
      // A field is heard with its question.
      expect(
        find.bySemanticsLabel(RegExp('Gap width, replaced sections')),
        findsOneWidget,
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('S10-4 (NFR-5): the checklist at 320 dp with 2.0x text, '
        '${brightness.name}: every option can be reached and checked', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher
        ..textScaleFactorTestValue = 2
        ..platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final (_, _, brush) = await _ranch(tester, _brush);
      await pushTo(tester, AppRoutes.logPractice(brush.practiceKey));
      await tapShown(tester, _row('brush.method'));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await tester.scrollUntilVisible(
        _option('brush.method', 'chemical'),
        100,
        scrollable: find.descendant(
          of: find.byType(DetailChecklistSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await tapShown(tester, _option('brush.method', 'chemical'));
      // "Done" stays in view, whatever the list's length.
      await tester.tap(_done);
      await tester.pumpAndSettle();
      expect(_question('brush.herbicide'), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
