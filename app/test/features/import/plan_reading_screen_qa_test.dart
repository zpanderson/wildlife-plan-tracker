// QA round 1 of Sprint 14: "From your plan" (the screen) over a draft that already
// has everything in it, and the plan it ends as (S14-4; D94). Every answer
// is invented.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/plan_reading_providers.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_reading/plan_answers.dart';
import 'package:wildlife_plan_tracker/core/domain/plan_rules.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/features/import/plan_reading_screen.dart';

import '../../support/plan_answer_fixtures.dart';
import '../../support/plan_word_files.dart';
import '../../support/test_app.dart';

const _useThese = 'Use these';

/// Everything a save could change, but when it was changed and the step the
/// draft is on.
Future<Map<String, Object?>> _stored(
  TestApp app,
  String propertyId,
  String draftId,
) async {
  final result = <String, Object?>{};
  for (final (table, column, id) in [
    ('properties', 'id', propertyId),
    ('property_owners', 'property_id', propertyId),
    ('appraisal_accounts', 'property_id', propertyId),
    ('plan_versions', 'id', draftId),
    ('planned_practices', 'plan_version_id', draftId),
  ]) {
    final rows = await app.db
        .customSelect("SELECT * FROM $table WHERE $column = '$id' ORDER BY id")
        .get();
    result[table] = [
      for (final row in rows)
        {...row.data}
          ..remove('updated_at')
          ..remove('import_step'),
    ];
  }
  return result;
}

/// A property and a draft with every field the plan form has filled in
/// otherwise, a practice of the plan's with a target of its own and one in
/// the person's own words.
Future<({TestApp app, Property property, PlanVersion draft})> _full() async {
  final app = TestApp();
  final property = await app.propertyService.save(
    fields: const PropertyFields(
      name: 'Home Ranch',
      county: 'Burnet County',
      countyFips: '48053',
      totalAcres: 800,
      wildlifeAcres: 450,
      ecoregion: 'Cross Timbers and Prairies',
      ecoregionKey: 'cross_timbers_prairies',
      legalDescription: 'My own words',
    ),
    owners: const [
      OwnerFields(
        name: 'Jane Doe',
        mailingStreet: '1 Other Street',
        phone: '555',
      ),
      OwnerFields(name: 'Joe Doe'),
    ],
    accounts: const [AccountFields(number: '777', countyFips: '48053')],
  );
  await app.setLastProperty(property.id);
  final draft = await app.plans.getOrCreateDraft(property.id);
  await app.plans.updateDraft(
    draft.id,
    const PlanVersionsCompanion(
      importStep: Value(1),
      startYear: Value(2026),
      endYear: Value(2030),
      targetSpecies: Value(['Quail']),
      preparer: Value('Someone Else'),
      activities: Value([Activity.habitatControl, Activity.predatorControl]),
    ),
  );
  await app.plans.addPractice(
    draft.id,
    PracticeFields(
      activity: Activity.habitatControl,
      description: 'Burn the creek side',
      unit: PracticeUnit.acres,
      targetAmount: 25,
      catalogKey: 'prescribed_burning',
      location: 'Creek',
      years: const [2027],
    ),
  );
  await app.plans.addPractice(
    draft.id,
    practiceFields('Clear cedar by hand', Activity.habitatControl, target: 5),
  );
  await app.importService.attachFiles(draft.id, [pickedFile('Plan.docx')]);
  return (app: app, property: property, draft: draft);
}

Future<void> _openReading(
  WidgetTester tester,
  TestApp app, {
  Map<String, String> filled = ranchPlan,
  List<Override>? overrides,
}) async {
  tester.view.physicalSize = const Size(800, 6400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        ...overrides ?? readsWordAs(filledPlanDocx(filled)),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text('Continue'));
  await tapVisible(tester, find.text('Review them'));
}

/// From the Property step back to the plan's answers.
Future<void> _again(WidgetTester tester) async {
  await tapVisible(tester, find.text('Back'));
  await tapVisible(tester, find.text('Review them'));
}

List<CheckboxListTile> _ticks(WidgetTester tester) =>
    tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)).toList();

void main() {
  testWidgets('QA S14-4: over a full draft nothing starts ticked, so there is '
      'nothing to use', (tester) async {
    final (:app, :property, :draft) = await _full();
    final before = await _stored(app, property.id, draft.id);
    await _openReading(tester, app);
    expect(_ticks(tester), isNotEmpty);
    for (final tick in _ticks(tester)) {
      expect(tick.value, isFalse, reason: (tick.title! as Text).data);
    }
    final use = find.descendant(
      of: find.byKey(const ValueKey('use-plan')),
      matching: find.byType(FilledButton),
      matchRoot: true,
    );
    expect(tester.widget<FilledButton>(use).onPressed, isNull);
    expect(await _stored(app, property.id, draft.id), before);
  });

  testWidgets('QA S14-4: every tick used, then used again: lists grow once, '
      'and the rest of a practice stays', (tester) async {
    final (:app, :property, :draft) = await _full();
    await _openReading(tester, app);
    for (var i = 0; i < _ticks(tester).length; i++) {
      final tick = find.byType(CheckboxListTile).at(i);
      if (tester.widget<CheckboxListTile>(tick).value == false &&
          tester.widget<CheckboxListTile>(tick).onChanged != null) {
        await tapVisible(tester, tick);
      }
    }
    await tapVisible(tester, find.byType(RadioListTile<String>).first);
    await tapVisible(tester, find.text(_useThese));
    expect(find.byType(PlanReadingScreen), findsNothing);
    final once = await _stored(app, property.id, draft.id);
    final version = (await app.plans.getVersion(draft.id))!;
    expect((version.startYear, version.endYear), (2027, 2031));
    expect(version.targetSpecies, ['Quail', 'Deer', 'Turkey']);
    final owners = await app.owners.getForProperty(property.id);
    expect(
      [for (final o in owners) (o.name, o.mailingStreet, o.phone)],
      [
        ('Jane Doe', '1 Other Street', '555'),
        ('Joe Doe', null, null),
        ('Pat Sample', '12 Example Road', '325-555-0100'),
      ],
    );
    final practices = await app.plans.getPractices(draft.id);
    expect(practices, hasLength(5));
    final burning = practices.singleWhere(
      (p) => p.catalogKey == 'prescribed_burning',
    );
    expect(
      (burning.description, burning.location, burning.targetAmount),
      ('Burn the creek side', 'Creek', 40),
    );
    expect(burning.years, [2027]);

    // Everything is entered now, so there is nothing left to tick or use.
    await _again(tester);
    expect(_ticks(tester), isEmpty);
    await tester.tap(find.text(_useThese));
    await tester.pumpAndSettle();
    expect(find.byType(PlanReadingScreen), findsOneWidget);
    expect(await _stored(app, property.id, draft.id), once);
  });

  testWidgets('QA S14-4: a save that fails partway changes nothing, says so, '
      'and works the next time', (tester) async {
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: const PropertyFields(name: 'Home Ranch'),
      owners: const [],
    );
    await app.setLastProperty(property.id);
    final draft = await app.plans.getOrCreateDraft(property.id);
    await app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(importStep: Value(1)),
    );
    await app.importService.attachFiles(draft.id, [pickedFile('Plan.docx')]);
    final before = await _stored(app, property.id, draft.id);
    // The last practice can't be written: the disk is full, say.
    await app.db.customStatement(
      'CREATE TRIGGER full BEFORE INSERT ON planned_practices '
      "WHEN NEW.catalog_key = 'spotlight_counts' "
      "BEGIN SELECT RAISE(ABORT, 'full'); END",
    );
    await _openReading(tester, app);
    await tapVisible(tester, find.text(_useThese));
    expect(
      find.text("Your plan's answers couldn't be saved. Try again."),
      findsOneWidget,
    );
    expect(find.byType(PlanReadingScreen), findsOneWidget);
    expect(await _stored(app, property.id, draft.id), before);

    await app.db.customStatement('DROP TRIGGER full');
    await tapVisible(tester, find.text(_useThese));
    expect(find.byType(PlanReadingScreen), findsNothing);
    expect(await app.plans.getPractices(draft.id), hasLength(3));
  });

  testWidgets('QA S14-4: the finished plan reads on Home as the plan says', (
    tester,
  ) async {
    final app = TestApp();
    final property = await app.propertyService.save(
      fields: const PropertyFields(name: 'Home Ranch'),
      owners: const [],
    );
    await app.setLastProperty(property.id);
    final draft = await app.plans.getOrCreateDraft(property.id);
    await app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(importStep: Value(1)),
    );
    await app.importService.attachFiles(draft.id, [pickedFile('Plan.docx')]);
    await _openReading(
      tester,
      app,
      filled: {...ranchPlan, 'part1.year': '2026-2030'},
    );
    await tapVisible(tester, find.byType(RadioListTile<String>).first);
    await tapVisible(tester, find.text(_useThese));
    await tester.enterText(field('Wildlife acres'), '300');
    await tapVisible(tester, find.text('Next'));
    await tapVisible(tester, find.text('Next'));
    await tapVisible(tester, find.text('Next'));
    await tapVisible(tester, find.text('Save plan'));
    expect(
      (await app.plans.getVersion(draft.id))!.status,
      PlanVersionStatus.active,
    );
    expect(
      find.textContaining('This plan covers 3 of the 7 activities.'),
      findsOneWidget,
    );
    expect(find.text('0 of 7'), findsOneWidget);
    expect(find.text('0 of 40 acres'), findsOneWidget);
    expect(find.text('Not in plan'), findsNWidgets(4));

    // Work on the plan's own practice counts, by its amount from the plan.
    final burning = (await app.plans.getPractices(draft.id))
        .singleWhere((p) => p.catalogKey == 'prescribed_burning');
    await app.logWork(
      propertyId: property.id,
      practice: burning,
      date: DateTime.utc(2026, 11, 20),
      amount: 40,
    );
    await tester.pumpAndSettle();
    expect(find.text('1 of 7'), findsOneWidget);
    expect(find.text('40 of 40 acres'), findsOneWidget);
  });

  testWidgets('QA S14-4 D14-2: an answer the reader couldn\'t place is first '
      'and in view, with its part, and isn\'t one the app has no place '
      'for', (tester) async {
    // What LibreOffice's PDF gives for "N/A" typed in Part V's box for
    // erosion control: its row, with habitat control's X, isn't read.
    final reading = readAnswers(
      foundAnswers(
        PlanReadBy.pdf,
        const {
          'part2.total_acreage': '500',
          'part4.goals': 'More native grass.',
          'part5.census': 'X',
        },
        unread: {
          for (final key in ['habitat_control', 'erosion_control'])
            planForm.fieldByKey('part5.$key')!.number,
        },
        loose: const [PlanLooseText('X Habitat control', after: 64)],
      ),
    );
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    final draft = await app.plans.getOrCreateDraft(property.id);
    await app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(importStep: Value(1)),
    );
    await app.importService.attachFiles(draft.id, [pickedFile('Plan.pdf')]);
    await _openReading(
      tester,
      app,
      overrides: [
        planFileReadingProvider.overrideWith((ref, file) async => reading),
      ],
    );
    final notRead = find.byKey(const ValueKey('not-read'));
    for (final text in [
      "Couldn't be read",
      'Only some of "Part V. Qualifying Wildlife Management Activities" could '
          'be read in this file. Check that part of your plan and enter what '
          'is missing yourself.',
      "The app couldn't tell where these belong. Check that part of your plan "
          'and enter them yourself.',
      'X Habitat control',
      'In "Part V. Qualifying Wildlife Management Activities"',
    ]) {
      expect(
        find.descendant(of: notRead, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(
      tester.getTopLeft(notRead).dy,
      lessThan(tester.getTopLeft(find.text('Property')).dy),
    );
    // What was read, but has no field, is still folded at the end.
    await tapVisible(tester, find.byKey(const ValueKey('also-written')));
    final also = find.byKey(const ValueKey('also-written-list'));
    expect(
      find.descendant(of: also, matching: find.textContaining('native grass')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: also, matching: find.text('X Habitat control')),
      findsNothing,
    );
  });

  testWidgets('QA S14-4, round 2: of two files looked at, one replaced is '
      'asked about again, with its own answers', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    final draft = await app.plans.getOrCreateDraft(property.id);
    await app.plans.updateDraft(
      draft.id,
      const PlanVersionsCompanion(importStep: Value(1)),
    );
    await app.importService.attachFiles(draft.id, [
      pickedFile('One.docx'),
      pickedFile('Two.docx'),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          planFileReadingProvider.overrideWith(
            (ref, file) async => readWord(switch (file.name) {
              'One.docx' => const {'part2.total_acreage': '500'},
              'Two.docx' => const {
                'part2.total_acreage': '600',
                'part5.census': 'X',
              },
              _ => const {
                'part2.total_acreage': '700',
                'part5.census': 'X',
                'part3.deer': 'X',
              },
            }),
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Continue'));

    Future<void> look(String button, String acres) async {
      await tapVisible(tester, find.widgetWithText(FilledButton, button));
      expect(find.text(acres), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }

    await look('Review 1 answer', 'Total acres: 500');
    await look('Review 2 answers', 'Total acres: 600');
    expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);

    app.picker.next = pickedFile('Newer.docx');
    await fileOption(tester, 'One.docx', 'Replace');
    expect(find.widgetWithText(FilledButton, 'Next'), findsNothing);
    await look('Review 3 answers', 'Total acres: 700');
    expect(find.widgetWithText(FilledButton, 'Next'), findsOneWidget);
    // Nothing was ticked in, so nothing was saved.
    expect((await app.properties.getById(property.id))!.totalAcres, isNull);
  });
}
