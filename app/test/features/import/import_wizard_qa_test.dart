// QA widget tests for S01-8 (guided import part 1): back and close on every
// step, resuming, discarding, attach failures, the year fields at their
// limits, "Ongoing", exactly 3 or 0 activities, several properties and
// very long text.
//
// Reads use plain queries (see the note in test/support/test_app.dart).
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/catalog_provider.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';
import 'package:wildlife_plan_tracker/core/platform/file_store.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';

import '../../support/test_app.dart';

/// A test app with one current property, "Home Ranch".
Future<(TestApp, Property)> appWithProperty({
  String name = 'Home Ranch',
}) async {
  final app = TestApp();
  final property = await app.addProperty(
    name,
    county: 'Llano',
    totalAcres: 1250,
    wildlifeAcres: 800,
    ecoregion: 'Edwards Plateau',
  );
  await app.setLastProperty(property.id);
  return (app, property);
}

/// A draft for [property] saved at [step] with [changes].
Future<PlanVersion> seedDraft(
  TestApp app,
  Property property, {
  required int step,
  PlanVersionsCompanion changes = const PlanVersionsCompanion(),
}) async {
  final draft = await app.plans.getOrCreateDraft(property.id);
  return app.plans.updateDraft(
    draft.id,
    changes.copyWith(importStep: Value(step)),
  );
}

/// A draft at [step] with start year 2026, census ticked and one census
/// practice, so every step can be shown.
Future<PlanVersion> seedCompleteDraft(
  TestApp app,
  Property property, {
  int step = 5,
}) async {
  final draft = await seedDraft(
    app,
    property,
    step: step,
    changes: const PlanVersionsCompanion(
      startYear: Value(2026),
      preparer: Value('Pat Smith'),
      activities: Value([Activity.census]),
    ),
  );
  await app.plans.addPractice(
    draft.id,
    PracticeFields(
      activity: Activity.census,
      description: 'Spotlight counts',
      unit: PracticeUnit.each,
    ),
  );
  return draft;
}

/// The app's overrides with another [store].
List<Override> overridesWith(TestApp app, {required FileStore store}) => [
  databaseProvider.overrideWithValue(app.db),
  clockProvider.overrideWithValue(app.clock),
  planFilePickerProvider.overrideWithValue(app.picker),
  fileStoreProvider.overrideWithValue(store),
  documentOpenerProvider.overrideWithValue(app.opener),
  catalogProvider.overrideWith((ref) => diskCatalog()),
];

/// A store whose copies always fail, as when the phone is out of space.
class FailingDocumentStore extends FakeFileStore {
  @override
  Future<int> save(FileKey key, PickedFile file) async =>
      throw const FileSystemFailure();
}

final class FileSystemFailure implements Exception {
  const FileSystemFailure();
}

Future<void> tapText(WidgetTester tester, String text) =>
    tapVisible(tester, find.text(text));

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Future<void> backButton(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(TextButton, 'Back'));

Future<void> close(WidgetTester tester) =>
    tapVisible(tester, find.byTooltip('Close'));

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Finder checkbox(Activity activity) =>
    find.widgetWithText(CheckboxListTile, activity.label);

bool isTicked(WidgetTester tester, Activity activity) =>
    tester.widget<CheckboxListTile>(checkbox(activity)).value!;

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

Finder ongoingSwitch() => find.widgetWithText(SwitchListTile, 'Ongoing plan');

Future<void> openDiscardDialog(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Discard import'));
  await tester.pumpAndSettle();
}

void main() {
  group('back, close and resume', () {
    testWidgets(
      'QA S01-8 AC5: system back on steps 5, 4, 3 and 2 goes back one step each, showing saved values',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedCompleteDraft(app, property);
        await app.pump(tester);
        await tapText(tester, 'Continue');
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);

        await systemBack(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(find.text('Spotlight counts'), findsOneWidget);

        await systemBack(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect(isTicked(tester, Activity.census), isTrue);

        await systemBack(tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect(fieldText(tester, 'Plan start year'), '2026');
        expect(fieldText(tester, 'Prepared by'), 'Pat Smith');

        await systemBack(tester);
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
        await systemBack(tester);
        expect(appBarText('Home Ranch'), findsOneWidget);
        // Going back never changes the saved step.
        expect(find.text('Step 5 of 5'), findsOneWidget);
        expect((await app.draftOf(property.id))!.importStep, 5);
      },
    );

    testWidgets(
      'QA S01-8 AC5: Close on steps 2, 4 and 5 returns to Home, dropping unsaved edits and keeping saved steps',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedCompleteDraft(app, property);
        await app.pump(tester);

        await tapText(tester, 'Continue');
        await close(tester);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);

        await tapText(tester, 'Continue');
        await systemBack(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        await close(tester);
        expect(find.text('Step 5 of 5'), findsOneWidget);

        await tapText(tester, 'Continue');
        await tapVisible(
          tester,
          find.descendant(
            of: find.byKey(const ValueKey('review-property')),
            matching: find.text('Edit'),
          ),
        );
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        await tester.enterText(field('Prepared by'), 'Someone else');
        await tester.enterText(field('Plan start year'), '2020');
        await close(tester);

        final draft = (await app.draftOf(property.id))!;
        expect(draft.preparer, 'Pat Smith');
        expect(draft.startYear, 2026);
        expect(draft.importStep, 5);
        expect(await app.plans.getPractices(draft.id), hasLength(1));
      },
    );

    for (final (step, heading) in [
      (2, 'Step 2 of 5: Property'),
      (4, 'Step 4 of 5: Practices'),
      (5, 'Step 5 of 5: Review'),
    ]) {
      testWidgets('QA S01-8 AC3: Continue resumes at the saved step $step', (
        tester,
      ) async {
        final (app, property) = await appWithProperty();
        await seedCompleteDraft(app, property, step: step);
        await app.pump(tester);
        expect(find.text('Step $step of 5'), findsOneWidget);
        await tapText(tester, 'Continue');
        expect(find.text(heading), findsOneWidget);
      });
    }

    testWidgets(
      'QA S01-8 AC4 (simulated restart): after Next on step 3, a new app on the same database continues at step 4 with the ticks kept',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(
          app,
          property,
          step: 3,
          changes: const PlanVersionsCompanion(startYear: Value(2026)),
        );
        await app.pump(tester);
        await tapText(tester, 'Continue');
        await tapVisible(tester, checkbox(Activity.supplementalWater));
        await tapVisible(tester, checkbox(Activity.habitatControl));
        await next(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);

        // Not a force-stop: the widget tree and providers are thrown away
        // and rebuilt on the same database.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await app.pump(tester);

        expect(find.text('Step 4 of 5'), findsOneWidget);
        await tapText(tester, 'Continue');
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('practices-habitatControl')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('practices-supplementalWater')),
          findsOneWidget,
        );
        await backButton(tester);
        expect(isTicked(tester, Activity.habitatControl), isTrue);
        expect(isTicked(tester, Activity.supplementalWater), isTrue);
        expect(isTicked(tester, Activity.census), isFalse);
      },
    );

    testWidgets(
      'QA S01-8 AC2: each property has its own draft, and switching shows each one\'s plan card',
      (tester) async {
        final (app, a) = await appWithProperty(name: 'A Ranch');
        await app.addProperty('B Ranch');
        await seedDraft(app, a, step: 3);
        await app.pump(tester);
        expect(find.text('Plan import in progress'), findsOneWidget);
        expect(find.text('Step 3 of 5'), findsOneWidget);

        await tester.tap(appBarText('A Ranch'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'B Ranch'));
        await tester.pumpAndSettle();
        expect(appBarText('B Ranch'), findsOneWidget);
        expect(find.text('No plan yet'), findsOneWidget);

        await tapText(tester, 'Import your plan');
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
        await close(tester);
        expect(find.text('Step 1 of 5'), findsOneWidget);

        await tester.tap(appBarText('B Ranch'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(ListTile, 'A Ranch'));
        await tester.pumpAndSettle();
        expect(find.text('Step 3 of 5'), findsOneWidget);

        final drafts = await app.db.select(app.db.planVersions).get();
        expect(drafts, hasLength(2));
        expect(drafts.map((d) => d.propertyId).toSet(), hasLength(2));
      },
    );
  });

  group('discard and attach', () {
    testWidgets(
      'QA S01-8 AC6 AC10: Discard after a Replace deletes both documents and both copies; a new import starts empty',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');
        final first = (await app.draftOf(property.id))!;

        app.picker.next = pickedFile('Plan 2024.PDF');
        await tapText(tester, 'Choose documents');
        app.picker.next = pickedFile('Plan 2025.docx');
        // S02-10 AC6: "Replace" is in the file's menu.
        await fileOption(tester, 'Plan 2024.PDF', 'Replace');
        await next(tester);
        await tester.enterText(field('Plan start year'), '2026');
        await next(tester);
        await tapVisible(tester, checkbox(Activity.census));
        await next(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);

        await openDiscardDialog(tester);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(find.text('No plan yet'), findsOneWidget);
        final documents = await app.db.select(app.db.documents).get();
        expect(documents, hasLength(2));
        expect(documents.every((d) => d.deletedAt != null), isTrue);
        expect(app.store.files, isEmpty);
        expect(app.store.deleted.toSet(), {
          for (final d in documents) d.localPath,
        });

        await tapText(tester, 'Import your plan');
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
        expect(find.text('Choose documents'), findsOneWidget);
        expect(find.text('Plan 2025.docx'), findsNothing);
        final fresh = (await app.draftOf(property.id))!;
        expect(fresh.id, isNot(first.id));
        expect(fresh.versionNumber, 1);
        expect(fresh.activities, isEmpty);
        expect(fresh.startYear, isNull);
      },
    );

    testWidgets(
      'QA S01-8 AC6: Discard on step 2 also closes the wizard and leaves the property itself in place',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        await openDiscardDialog(tester);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('No plan yet'), findsOneWidget);
        expect(await app.draftOf(property.id), isNull);
        expect(await app.properties.getById(property.id), isNotNull);
      },
    );

    testWidgets(
      'QA S01-8 AC7: a copy that fails shows "The file couldn\'t be attached." and stores nothing',
      (tester) async {
        final (app, property) = await appWithProperty();
        final store = FailingDocumentStore();
        await tester.pumpWidget(
          ProviderScope(
            overrides: overridesWith(app, store: store),
            child: const WildlifePlanTrackerApp(),
          ),
        );
        await tester.pumpAndSettle();
        await tapText(tester, 'Import your plan');

        app.picker.next = pickedFile('Plan 2024.PDF');
        await tapText(tester, 'Choose documents');

        expect(find.text("The file couldn't be attached."), findsOneWidget);
        expect(await app.db.select(app.db.documents).get(), isEmpty);
        expect(await app.planDocumentIdOf(property.id), isNull);
        expect(find.text('Choose documents'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S01-8 AC12: a missing file and a failed open show their own messages',
      (tester) async {
        final (app, _) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');
        app.picker.next = pickedFile('Plan 2024.PDF');
        await tapText(tester, 'Choose documents');

        // S02-10 AC3: tapping the file's row opens it.
        app.opener.result = DocumentOpenResult.fileNotFound;
        await tapText(tester, 'Plan 2024.PDF');
        expect(
          find.text('This file is no longer on this phone.'),
          findsOneWidget,
        );
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();

        app.opener.result = DocumentOpenResult.failed;
        await tapText(tester, 'Plan 2024.PDF');
        expect(find.text("This file couldn't be opened."), findsOneWidget);
        expect(app.opener.calls, hasLength(2));
      },
    );
  });

  group('step 2 years and Ongoing', () {
    testWidgets(
      'QA S01-8 AC15: 1990, next year (2027) and an end year equal to the start year are accepted',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        await tester.enterText(field('Plan start year'), ' 1990 ');
        await next(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect((await app.draftOf(property.id))!.startYear, 1990);

        await backButton(tester);
        expect(fieldText(tester, 'Plan start year'), '1990');
        await tester.enterText(field('Plan start year'), '2027');
        await tapVisible(tester, ongoingSwitch());
        await tester.enterText(field('Plan end year'), '2027');
        await next(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.startYear, 2027);
        expect(draft.endYear, 2027);
      },
    );

    testWidgets(
      'QA S01-8 AC15: Ongoing off asks for an end year from 1990 to 2100 (developer\'s messages)',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        await tester.enterText(field('Plan start year'), '2026');
        await tapVisible(tester, ongoingSwitch());
        await next(tester);
        expect(find.text("Enter the plan's end year"), findsOneWidget);
        for (final year in ['2101', '20300', 'abc']) {
          await tester.enterText(field('Plan end year'), year);
          await next(tester);
          expect(
            find.text('Enter a year between 1990 and 2100'),
            findsOneWidget,
            reason: year,
          );
        }
        await tester.enterText(field('Plan end year'), '2100');
        await next(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect((await app.draftOf(property.id))!.endYear, 2100);
      },
    );

    testWidgets(
      'QA S01-8 AC15 AC16: turning Ongoing back on after an invalid end year hides it and saves no end year',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        await tester.enterText(field('Plan start year'), '2026');
        await tapVisible(tester, ongoingSwitch());
        await tester.enterText(field('Plan end year'), '2025');
        await next(tester);
        expect(
          find.text("End year can't be before the start year"),
          findsOneWidget,
        );

        await tapVisible(tester, ongoingSwitch());
        expect(field('Plan end year'), findsNothing);
        await next(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.startYear, 2026);
        expect(draft.endYear, isNull);
      },
    );

    testWidgets(
      'QA S01-8 AC16: a resumed fixed plan shows Ongoing off with its end year; switching to Ongoing clears it',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(
          app,
          property,
          step: 2,
          changes: const PlanVersionsCompanion(
            startYear: Value(2024),
            endYear: Value(2028),
          ),
        );
        await app.pump(tester);
        await tapText(tester, 'Continue');

        expect(tester.widget<SwitchListTile>(ongoingSwitch()).value, isFalse);
        expect(fieldText(tester, 'Plan end year'), '2028');
        await tapVisible(tester, ongoingSwitch());
        await next(tester);

        final draft = (await app.draftOf(property.id))!;
        expect(draft.startYear, 2024);
        expect(draft.endYear, isNull);
      },
    );

    testWidgets(
      'QA S01-8 AC16: very long county, species and preparer are saved in full and the step does not overflow',
      (tester) async {
        final (app, property) = await appWithProperty();
        // Since S02-6 the county is picked from a list, so a very long
        // county is Sprint 1 text already saved on the property.
        final county = 'Llano ${'and Mason ' * 30}'.trim();
        await app.properties.update(
          property.id,
          PropertyFields.of(property).copyWith(county: county),
        );
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        // S02-7 limits species to 20 names of up to 100 characters, and the
        // preparer to 100 characters: the longest values still allowed.
        final species = [
          for (var i = 1; i <= 20; i++)
            'Species number $i ${'x' * 100}'.substring(0, 100),
        ];
        final preparer = ('Texas Parks and Wildlife biologist ' * 3).substring(
          0,
          100,
        );
        expect(preparer.trim().length, 100);
        await tester.enterText(field('Plan start year'), '2026');
        await tester.enterText(field('Target species'), species.join(', '));
        await tester.enterText(field('Prepared by'), preparer);
        await next(tester);

        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect((await app.properties.getById(property.id))!.county, county);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.targetSpecies, species);
        expect(draft.preparer, preparer.trim());
        await backButton(tester);
        expect(fieldText(tester, 'Target species'), species.join(', '));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('step 3 with exactly 3 or 0 activities', () {
    Future<(TestApp, Property)> openStep3(WidgetTester tester) async {
      final (app, property) = await appWithProperty();
      await seedDraft(
        app,
        property,
        step: 3,
        changes: const PlanVersionsCompanion(startYear: Value(2026)),
      );
      await app.pump(tester);
      await tapText(tester, 'Continue');
      return (app, property);
    }

    testWidgets(
      'QA S01-8 AC18 AC19 AC20: exactly 3 ticked shows the caution banner, and Next saves them and opens step 4 with 3 sections',
      (tester) async {
        final (app, property) = await openStep3(tester);
        for (final activity in [
          Activity.census,
          Activity.erosionControl,
          Activity.supplementalShelter,
        ]) {
          await tapVisible(tester, checkbox(activity));
        }
        expect(find.byIcon(Icons.info), findsOneWidget);
        expect(find.textContaining('covers 3 of the 7'), findsOneWidget);

        await next(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        for (final name in [
          'erosionControl',
          'supplementalShelter',
          'census',
        ]) {
          expect(find.byKey(ValueKey('practices-$name')), findsOneWidget);
        }
        final draft = (await app.draftOf(property.id))!;
        expect(draft.activities, [
          Activity.erosionControl,
          Activity.supplementalShelter,
          Activity.census,
        ]);
        expect(draft.importStep, 4);
      },
    );

    testWidgets(
      'QA S01-8 AC18 AC19 (S02-19 AC10): going from 4 to 3 brings the caution back; unticking to 0 shows the error banner and Next still goes on',
      (tester) async {
        final (app, property) = await openStep3(tester);
        for (final activity in Activity.values.take(4)) {
          await tapVisible(tester, checkbox(activity));
        }
        expect(find.textContaining('This plan covers'), findsNothing);
        await tapVisible(tester, checkbox(Activity.values.first));
        expect(find.byIcon(Icons.info), findsOneWidget);
        for (final activity in Activity.values.skip(1).take(3)) {
          await tapVisible(tester, checkbox(activity));
        }
        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.textContaining('covers 0 of the 7'), findsOneWidget);

        // S02-19 AC10 (NFR-15): no activity no longer blocks Next.
        await next(tester);
        expect(
          find.text('Tick at least one activity to continue.'),
          findsNothing,
        );
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.activities, isEmpty);
        expect(draft.importStep, 4);
      },
    );
  });
}
