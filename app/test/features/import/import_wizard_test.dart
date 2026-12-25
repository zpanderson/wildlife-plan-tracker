// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/platform/document_opener.dart';

import '../../support/location_helpers.dart';
import '../../support/test_app.dart';

/// A test app with one current property, "Home Ranch".
Future<(TestApp, Property)> appWithProperty() async {
  final app = TestApp();
  final property = await app.addProperty(
    'Home Ranch',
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

Future<void> tapText(WidgetTester tester, String text) =>
    tapVisible(tester, find.text(text));

Future<void> next(WidgetTester tester) =>
    tapVisible(tester, find.widgetWithText(FilledButton, 'Next'));

Finder checkbox(Activity activity) =>
    find.widgetWithText(CheckboxListTile, activity.label);

bool isTicked(WidgetTester tester, Activity activity) =>
    tester.widget<CheckboxListTile>(checkbox(activity)).value!;

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  group('Start and resume', () {
    testWidgets(
      'S01-8 AC1: with no plan, Home offers Import your plan, which opens step 1',
      (tester) async {
        final (app, _) = await appWithProperty();
        await app.pump(tester);

        expect(find.text('No plan yet'), findsOneWidget);
        expect(
          find.text('Enter your wildlife management plan to start tracking.'),
          findsOneWidget,
        );
        await tapText(tester, 'Import your plan');

        expect(appBarText('Import plan'), findsOneWidget);
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      },
    );

    testWidgets(
      'S01-8 AC2: opening the wizard makes one draft, reused when reopened',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');

        final draft = await app.draftOf(property.id);
        expect(draft, isNotNull);
        expect(draft!.importStep, 1);

        await tapVisible(tester, find.byTooltip('Close'));
        expect(find.text('Plan import in progress'), findsOneWidget);
        await tapText(tester, 'Continue');
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
        expect((await app.draftOf(property.id))!.id, draft.id);
        final versions = await app.db.select(app.db.planVersions).get();
        expect(versions, hasLength(1));
      },
    );

    testWidgets(
      'S01-8 AC3: a draft saved at step 3 shows Continue, which opens step 3 with its values',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(
          app,
          property,
          step: 3,
          changes: const PlanVersionsCompanion(
            startYear: Value(2026),
            activities: Value([Activity.habitatControl, Activity.census]),
          ),
        );
        await app.pump(tester);

        expect(find.text('Plan import in progress'), findsOneWidget);
        expect(find.text('Step 3 of 5'), findsOneWidget);
        expect(find.text('Import your plan'), findsNothing);
        await tapText(tester, 'Continue');

        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        expect(isTicked(tester, Activity.habitatControl), isTrue);
        expect(isTicked(tester, Activity.census), isTrue);
        expect(isTicked(tester, Activity.erosionControl), isFalse);
      },
    );

    testWidgets(
      'S01-8 AC5: close and system back on step 1 return to Home; back on later steps shows saved values',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(
          app,
          property,
          step: 3,
          changes: const PlanVersionsCompanion(
            startYear: Value(2025),
            preparer: Value('Pat Smith'),
            activities: Value([Activity.census]),
          ),
        );
        await app.pump(tester);
        await tapText(tester, 'Continue');
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);

        // Unsaved ticks are dropped when going back; saved values show.
        await tester.tap(checkbox(Activity.habitatControl));
        await tester.pump();
        await systemBack(tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect(fieldText(tester, 'Plan start year'), '2025');
        expect(fieldText(tester, 'Prepared by'), 'Pat Smith');
        expect(countyFieldText(tester), 'Llano');

        await tapVisible(tester, find.widgetWithText(TextButton, 'Back'));
        expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);

        await systemBack(tester);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('Step 3 of 5'), findsOneWidget);
        final draft = (await app.draftOf(property.id))!;
        expect(draft.importStep, 3);
        expect(draft.activities, [Activity.census]);
        expect(draft.preparer, 'Pat Smith');

        await tapText(tester, 'Continue');
        await tapVisible(tester, find.byTooltip('Close'));
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect((await app.draftOf(property.id))!.importStep, 3);
      },
    );

    testWidgets('S01-8 AC6: Cancel in the discard dialog changes nothing', (
      tester,
    ) async {
      final (app, property) = await appWithProperty();
      await app.pump(tester);
      await tapText(tester, 'Import your plan');

      await tester.tap(find.byTooltip('Show menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard import'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this plan import?'), findsOneWidget);
      // S02-10 AC8 replaces S01-8 AC6's text; nothing is attached here.
      expect(
        find.text(
          'The plan entered in the wizard will be deleted. Property details, '
          'such as county and acres, stay on the property. '
          // S15-7 (2026-12-25, D103): what the map keeps is named too.
          'Places you drew and the boundary stay on the map.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Discard this plan import?'), findsNothing);
      expect(find.text('Step 1 of 5: Attach plan'), findsOneWidget);
      expect(await app.draftOf(property.id), isNotNull);
    });

    testWidgets(
      'S01-8 AC6: Discard deletes the draft, its practices, its document and the file',
      (tester) async {
        final (app, property) = await appWithProperty();
        final draft = await seedDraft(
          app,
          property,
          step: 1,
          changes: const PlanVersionsCompanion(
            activities: Value([Activity.census]),
          ),
        );
        final document = await app.importService.attachDocument(
          draft.id,
          pickedFile('Plan 2024.PDF'),
        );
        await app.plans.addPractice(
          draft.id,
          PracticeFields(
            activity: Activity.census,
            description: 'Spotlight counts',
            unit: PracticeUnit.each,
          ),
        );
        await app.pump(tester);
        await tapText(tester, 'Continue');

        await tester.tap(find.byTooltip('Show menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard import'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(find.text('No plan yet'), findsOneWidget);
        expect(await app.draftOf(property.id), isNull);
        final version = await (app.db.select(
          app.db.planVersions,
        )..where((v) => v.id.equals(draft.id))).getSingle();
        expect(version.deletedAt, isNotNull);
        final practices = await app.db.select(app.db.plannedPractices).get();
        expect(practices.single.deletedAt, isNotNull);
        final documents = await app.db.select(app.db.documents).get();
        expect(documents.single.deletedAt, isNotNull);
        expect(app.store.files, isEmpty);
        expect(app.store.deleted, [document.localPath]);
      },
    );
  });

  group('Step 1: Attach plan', () {
    testWidgets(
      'S01-8 AC7: a picked PDF is copied, stored as planSource and shown with its size',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');

        app.picker.next = pickedFile('Plan 2024.PDF', size: 2400000);
        // S02-10 AC2 renames the button.
        await tapText(tester, 'Choose documents');

        final document = (await app.db.select(app.db.documents).get()).single;
        expect(document.kind, DocumentKind.planSource);
        expect(document.fileName, 'Plan 2024.PDF');
        expect(document.mimeType, 'application/pdf');
        expect(document.sizeBytes, 2400000);
        expect(
          document.localPath,
          'documents/${property.id}/${document.id}.pdf',
        );
        expect(app.store.files.keys, [document.localPath]);
        expect(await app.planDocumentIdOf(property.id), document.id);
        // S02-10 AC3: the file shows as a row with a menu, instead of the
        // "Open" and "Replace" buttons.
        expect(find.text('Plan 2024.PDF'), findsOneWidget);
        expect(find.text('Document · 2.4 MB'), findsOneWidget);
        expect(find.byTooltip('File options'), findsOneWidget);
        expect(find.text('Open'), findsNothing);
        expect(find.text('Replace'), findsNothing);
      },
    );

    testWidgets('S01-8 AC8: a canceled picker changes nothing', (tester) async {
      final (app, property) = await appWithProperty();
      await app.pump(tester);
      await tapText(tester, 'Import your plan');

      app.picker.next = null;
      await tapText(tester, 'Choose documents');

      expect(app.picker.calls, 1);
      expect(await app.db.select(app.db.documents).get(), isEmpty);
      expect(app.store.files, isEmpty);
      expect(await app.planDocumentIdOf(property.id), isNull);
      expect(find.text('Choose documents'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    // S02-10 AC4 (as S02-11 AC7 ends it) replaces S01-8 AC9's types and
    // message: DOC and JPG are attached now.
    testWidgets(
      'S01-8 AC9: unknown types and no extension are refused; .PDF and .Docx are accepted',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');

        for (final name in ['Plan.pages', 'Photo.gif', 'Plan']) {
          app.picker.next = pickedFile(name);
          await tapText(tester, 'Choose documents');
          expect(
            find.text(
              "$name can't be attached. Choose PDF, Word (DOC or DOCX), "
              'OpenDocument (ODT), RTF or text (TXT) files, or photos of the '
              'pages (JPG, PNG, HEIC or TIFF).',
            ),
            findsOneWidget,
            reason: name,
          );
          expect(await app.db.select(app.db.documents).get(), isEmpty);
          expect(app.store.files, isEmpty);
          ScaffoldMessenger.of(tester.element(find.byType(Scaffold).last))
              .removeCurrentSnackBar();
          await tester.pumpAndSettle();
        }

        app.picker.next = pickedFile('Plan.Docx');
        await tapText(tester, 'Choose documents');
        expect(find.text('Plan.Docx'), findsOneWidget);
        app.picker.next = pickedFile('Plan 2024.PDF');
        await fileOption(tester, 'Plan.Docx', 'Replace');
        expect(find.text('Plan 2024.PDF'), findsOneWidget);
        expect(await app.planDocumentIdOf(property.id), isNotNull);
      },
    );

    testWidgets(
      'S01-8 AC10: Replace attaches the new file, soft-deletes the old row and deletes its copy',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');
        app.picker.next = pickedFile('Plan 2024.PDF');
        await tapText(tester, 'Choose documents');
        final old = (await app.db.select(app.db.documents).get()).single;

        // S02-10 AC6 moves "Replace" into the file's menu.
        app.picker.next = pickedFile('Plan 2025.docx', size: 50000);
        await fileOption(tester, 'Plan 2024.PDF', 'Replace');

        final rows = await app.db.select(app.db.documents).get();
        expect(rows, hasLength(2));
        final replaced = rows.singleWhere((d) => d.id == old.id);
        final current = rows.singleWhere((d) => d.id != old.id);
        expect(replaced.deletedAt, isNotNull);
        expect(current.deletedAt, isNull);
        expect(current.fileName, 'Plan 2025.docx');
        expect(app.store.deleted, [old.localPath]);
        expect(app.store.files.keys, [current.localPath]);
        expect(await app.planDocumentIdOf(property.id), current.id);
        expect(find.text('Plan 2025.docx'), findsOneWidget);
        expect(find.text('Document · <0.1 MB'), findsOneWidget);
      },
    );

    testWidgets(
      'S01-8 AC11: Continue without a document opens step 2 with no source document',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');

        await tapText(tester, 'Continue without a document');

        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        final draft = (await app.draftOf(property.id))!;
        expect(await app.planDocumentIdOf(property.id), isNull);
        expect(draft.importStep, 2);
        // Nothing attached: no "View plan document" action.
        expect(find.byTooltip('View plan document'), findsNothing);
      },
    );

    testWidgets(
      'S01-8 AC12: Open and View plan document call the opener; no app shows a snackbar',
      (tester) async {
        final (app, property) = await appWithProperty();
        await app.pump(tester);
        await tapText(tester, 'Import your plan');
        app.picker.next = pickedFile('Plan 2024.PDF');
        await tapText(tester, 'Choose documents');
        final document = (await app.db.select(app.db.documents).get()).single;
        // Step 1 opens a file from its row rather than the AppBar action.
        expect(find.byTooltip('View plan document'), findsNothing);

        // S02-10 AC3: tapping the row replaces S01-8 AC12's "Open".
        await tapText(tester, 'Plan 2024.PDF');
        expect(app.opener.calls.single.path, '/app-docs/${document.localPath}');
        expect(app.opener.calls.single.mimeType, 'application/pdf');
        expect(find.byType(SnackBar), findsNothing);

        await next(tester);
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        app.opener.result = DocumentOpenResult.noAppToOpen;
        await tester.tap(find.byTooltip('View plan document'));
        await tester.pumpAndSettle();
        expect(app.opener.calls, hasLength(2));
        expect(app.opener.calls.last.path, '/app-docs/${document.localPath}');
        expect(app.opener.calls.last.mimeType, 'application/pdf');
        // S02-10 AC7 replaces S01-8 AC12's message.
        expect(
          find.text(
            'No app on this phone can open PDF files. Install one from the '
            'Play Store and try again.',
          ),
          findsOneWidget,
        );
        expect((await app.draftOf(property.id))!.importStep, 2);
      },
    );
  });

  group('Step 2: Property', () {
    testWidgets(
      'S01-8 AC14: property fields are filled in and the plan fields are shown',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        // County and Ecoregion are pickers since S02-6; the district shows
        // only when there is one.
        expect(countyFieldText(tester), 'Llano');
        expect(find.byKey(const ValueKey('district-section')), findsNothing);
        expect(fieldText(tester, 'Total acres'), '1,250');
        expect(fieldText(tester, 'Wildlife acres'), '800');
        expect(ecoregionValue(tester), 'edwards_plateau');
        expect(field('Plan start year'), findsOneWidget);
        final ongoing = find.widgetWithText(SwitchListTile, 'Ongoing plan');
        expect(tester.widget<SwitchListTile>(ongoing).value, isTrue);
        expect(field('Plan end year'), findsNothing);
        expect(field('Target species'), findsOneWidget);
        expect(find.text('Separate with commas'), findsOneWidget);
        expect(field('Prepared by'), findsOneWidget);

        await tapVisible(tester, ongoing);
        expect(field('Plan end year'), findsOneWidget);
      },
    );

    testWidgets(
      'S01-8 AC15: invalid years and acres show errors and the step stays',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        Future<void> expectError(String message) async {
          await next(tester);
          expect(find.text(message), findsOneWidget, reason: message);
          expect(find.text('Step 2 of 5: Property'), findsOneWidget);
          expect((await app.draftOf(property.id))!.importStep, 2);
        }

        await expectError("Enter the plan's start year");
        for (final year in ['26', '1989', '2028']) {
          await tester.enterText(field('Plan start year'), year);
          await expectError('Enter a year between 1990 and 2027');
        }
        await tester.enterText(field('Plan start year'), '2026');
        await tapVisible(
          tester,
          find.widgetWithText(SwitchListTile, 'Ongoing plan'),
        );
        await tester.enterText(field('Plan end year'), '2025');
        await expectError("End year can't be before the start year");

        await tester.enterText(field('Plan end year'), '2030');
        for (final acres in ['abc', '0', '-5']) {
          await tester.enterText(field('Total acres'), acres);
          await expectError('Enter a number greater than 0');
        }
        await tester.enterText(field('Total acres'), '12.345');
        await expectError('Use at most 2 decimal places');
        await tester.enterText(field('Total acres'), '800');
        await tester.enterText(field('Wildlife acres'), '900');
        await expectError("Wildlife acres can't be more than total acres");
      },
    );

    testWidgets(
      'S01-8 AC16: Next saves the property and plan fields together and opens step 3',
      (tester) async {
        final (app, property) = await appWithProperty();
        await seedDraft(app, property, step: 2);
        await app.pump(tester);
        await tapText(tester, 'Continue');

        await pickCounty(tester, 'mason', 'Mason County');
        await tester.enterText(field('Total acres'), '1,300.5');
        await tester.enterText(field('Wildlife acres'), '900');
        await chooseEcoregion(tester, 'Blackland Prairies');
        await tester.enterText(field('Plan start year'), '2026');
        await tester.enterText(
          field('Target species'),
          ' White-tailed deer, ,Bobwhite quail ',
        );
        await tester.enterText(field('Prepared by'), 'TPWD biologist');
        await next(tester);

        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final updated = (await app.properties.getById(property.id))!;
        expect(updated.county, 'Mason County');
        expect(updated.countyFips, '48319');
        expect(updated.appraisalDistrict, 'Mason Appraisal District');
        expect(updated.totalAcres, 1300.5);
        expect(updated.wildlifeAcres, 900);
        expect(updated.ecoregion, 'Blackland Prairies');
        expect(updated.ecoregionKey, 'blackland_prairies');
        expect(updated.name, 'Home Ranch');
        final draft = (await app.draftOf(property.id))!;
        expect(draft.startYear, 2026);
        expect(draft.endYear, isNull);
        expect(draft.targetSpecies, ['White-tailed deer', 'Bobwhite quail']);
        expect(draft.preparer, 'TPWD biologist');
        expect(draft.importStep, 3);
      },
    );

    testWidgets('S01-8 AC16: a fixed plan saves its end year', (tester) async {
      final (app, property) = await appWithProperty();
      await seedDraft(app, property, step: 2);
      await app.pump(tester);
      await tapText(tester, 'Continue');

      await tester.enterText(field('Plan start year'), '2024');
      await tapVisible(
        tester,
        find.widgetWithText(SwitchListTile, 'Ongoing plan'),
      );
      await tester.enterText(field('Plan end year'), '2028');
      await next(tester);

      final draft = (await app.draftOf(property.id))!;
      expect(draft.startYear, 2024);
      expect(draft.endYear, 2028);
    });
  });

  group('Step 3: Activities', () {
    Future<TestApp> openStep3(WidgetTester tester) async {
      final (app, property) = await appWithProperty();
      await seedDraft(
        app,
        property,
        step: 3,
        changes: const PlanVersionsCompanion(startYear: Value(2026)),
      );
      await app.pump(tester);
      await tapText(tester, 'Continue');
      return app;
    }

    testWidgets(
      'S01-8 AC17: seven activity checkboxes in enum order, none ticked',
      (tester) async {
        await openStep3(tester);

        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        final tiles = tester.widgetList<CheckboxListTile>(
          find.byType(CheckboxListTile),
        );
        expect(tiles.map((t) => (t.title! as Text).data), [
          for (final activity in Activity.values) activity.label,
        ]);
        expect(tiles.every((t) => t.value == false), isTrue);
      },
    );

    testWidgets('S01-8 AC18: the coverage banner follows the ticked boxes', (
      tester,
    ) async {
      await openStep3(tester);

      expect(
        find.text(
          "This plan covers 0 of the 7 activities. It doesn't meet the "
          'minimum of 3.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.error_outline), findsOneWidget);

      for (final activity in Activity.values.take(3)) {
        await tapVisible(tester, checkbox(activity));
      }
      expect(
        find.text(
          'This plan covers 3 of the 7 activities. If any one of them is '
          'missed in a year, the property drops below the minimum of 3.',
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.info), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsNothing);

      await tapVisible(tester, checkbox(Activity.census));
      expect(find.textContaining('This plan covers'), findsNothing);
      expect(find.byIcon(Icons.info), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    // S02-19 AC10 replaces S01-8 AC19's refusal (NFR-15).
    testWidgets(
      'S02-19 AC10: with no activity ticked, the error-level banner shows and Next saves the step and opens step 4',
      (tester) async {
        final app = await openStep3(tester);
        final propertyId = (await app.properties.getAll()).single.id;

        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text('Recommendation'), findsOneWidget);
        expect(
          find.text(
            "This plan covers 0 of the 7 activities. It doesn't meet the "
            'minimum of 3.',
          ),
          findsOneWidget,
        );
        await next(tester);
        expect(
          find.text('Tick at least one activity to continue.'),
          findsNothing,
        );
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final draft = (await app.draftOf(propertyId))!;
        expect(draft.importStep, 4);
        expect(draft.activities, isEmpty);
      },
    );

    testWidgets(
      'S01-8 AC20: Next stores the ticked activities in enum order and opens step 4',
      (tester) async {
        final app = await openStep3(tester);
        final propertyId = (await app.properties.getAll()).single.id;

        await tapVisible(tester, checkbox(Activity.census));
        await tapVisible(tester, checkbox(Activity.supplementalWater));
        await tapVisible(tester, checkbox(Activity.habitatControl));
        await next(tester);

        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final draft = (await app.draftOf(propertyId))!;
        expect(draft.activities, [
          Activity.habitatControl,
          Activity.supplementalWater,
          Activity.census,
        ]);
        expect(draft.importStep, 4);
      },
    );
  });
}
