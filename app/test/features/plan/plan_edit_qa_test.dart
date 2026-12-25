// QA probes for S02-13 (round 8a): the Plan screen and editing a saved
// plan. Work logged (Q92), the new-version dialog's validations and its
// date picker, discarding with files attached, deleting a practice with
// entries, leaving the wizard mid-edit, a mid-year version, and 320 dp at
// 2.0x text in both themes.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/plan_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/timing_window.dart';
import 'package:wildlife_plan_tracker/features/plan/plan_screen.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/test_app.dart';

String fieldText(WidgetTester tester, String label) =>
    tester.widget<TextFormField>(field(label)).controller!.text;

Finder dialogButton(String label) => find.descendant(
  of: find.byType(AlertDialog),
  matching: find.widgetWithText(TextButton, label),
);

/// The message [text] shown under the field labeled [label].
Finder messageUnder(String label, String text) =>
    find.descendant(of: field(label), matching: find.text(text));

/// Opens the "Takes effect" picker, types [date] (MM/DD/YYYY) and taps OK.
Future<void> pickEffectiveDate(WidgetTester tester, String date) async {
  // 2026-12-21 (S08-1): the box itself is tapped, not the field's center:
  // with the 14 sp error line (nothing below 14 sp) that center falls on
  // the box's lower edge, under the caret's handle.
  await tapVisible(
    tester,
    find.descendant(
      of: field('Takes effect'),
      matching: find.byType(EditableText),
    ),
  );
  await tester.tap(find.byTooltip('Switch to input'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.byType(TextField),
    ),
    date,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('OK'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tapSaveVersion(WidgetTester tester) async {
  await tester.tap(dialogButton('Save version'));
  await tester.pumpAndSettle();
}

Future<void> openMenuDiscard(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Show menu'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Discard changes'));
  await tester.pumpAndSettle();
}

const keptText =
    'The saved plan stays as it is. Property details you changed, such as '
    // S15-7 (2026-12-25, D103): what the map keeps is named too.
    'county and acres, are kept. '
    "Changes to places are kept for the saved plan's practices, and places "
    'you drew and the boundary stay on the map.';

/// A version's practice descriptions, in order.
Future<List<String>> practiceNames(TestApp app, String versionId) async => [
  for (final p in await app.plans.getPractices(versionId)) p.description,
];

/// Roboto Regular and Medium from the SDK's material fonts (as in
/// `attach_bar_qa_test.dart`), so text has real widths rather than the test
/// font's square glyphs; null when the SDK has none.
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

/// Checks the tap-target and contrast guidelines (AC14) on the screen as
/// it is.
Future<void> expectGuidelines(WidgetTester tester, String screen) async {
  for (final (name, guideline) in [
    ('tap target', androidTapTargetGuideline),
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

void main() {
  group('Work logged decides in place or a new version (AC7, AC8, Q92)', () {
    testWidgets(
      'QA S02-13 AC7: with only a soft-deleted entry under v1, "Save changes" saves in place with "Plan updated"',
      (tester) async {
        final plan = await appWithSavedPlan();
        final entry = await plan.app.logWork(
          propertyId: plan.property.id,
          practice: plan.practices.first,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
        await plan.app.entries.softDelete(entry.id);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Target species'), 'Mule deer');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);

        expect(find.text('Save as version 2'), findsNothing);
        expect(find.text('Plan updated'), findsOneWidget);
        expect(find.text('Version 1'), findsOneWidget);
        expect(find.text('Mule deer'), findsOneWidget);
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
      },
    );

    testWidgets(
      'QA S02-13 AC8 (Q92): a Done mark for the year v1 sets, with no entries, asks "Save as version 2"',
      (tester) async {
        final plan = await appWithSavedPlan();
        await plan.app.completions.markDone(
          plan.property.id,
          plan.practices.last.practiceKey,
          2026,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);

        expect(find.text('Save as version 2'), findsOneWidget);
        expect(
          find.text(
            'Work is already logged under version 1, so your changes are '
            'saved as a new version.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'QA S02-13 AC2 AC7 AC8 AC9 (Q92): v2 from Jan 1, 2027 is edited in place while only a 2026 mark exists; a 2027 mark makes it "Save as version 3", defaulting to Jan 2, 2027',
      (tester) async {
        final plan = await appWithSavedPlan();
        await saveSecondVersion(
          plan,
          effectiveFrom: DateTime.utc(2027, 1, 1),
          note: 'Added food plots',
        );
        // 2026's targets are v1's (Q92), so this mark isn't work under v2.
        await plan.app.completions.markDone(
          plan.property.id,
          plan.practices.last.practiceKey,
          2026,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Target species'), 'Mule deer');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);

        expect(find.text('Save as version 3'), findsNothing);
        expect(find.text('Plan updated'), findsOneWidget);
        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('Takes effect Jan 1, 2027'), findsOneWidget);
        expect(find.text('What changed: Added food plots'), findsOneWidget);
        expect(find.text('Mule deer'), findsOneWidget);

        // A 2027 mark is v2's work.
        await plan.app.completions.markDone(
          plan.property.id,
          plan.practices.last.practiceKey,
          2027,
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        await reviewAndSave(tester);
        expect(find.text('Save as version 3'), findsOneWidget);
        expect(
          find.text(
            'Work is already logged under version 2, so your changes are '
            'saved as a new version.',
          ),
          findsOneWidget,
        );
        expect(fieldText(tester, 'Takes effect'), 'Jan 2, 2027');

        await pickEffectiveDate(tester, '01/01/2027');
        expect(
          messageUnder(
            'Takes effect',
            'The new version must take effect after Jan 1, 2027.',
          ),
          findsOneWidget,
        );
        await pickEffectiveDate(tester, '01/02/2027');
        await tester.enterText(field('What changed'), 'Census twice');
        await tester.pumpAndSettle();
        await tapSaveVersion(tester);

        expect(find.text('Plan saved as version 3'), findsOneWidget);
        expect(find.text('Version 3'), findsOneWidget);
        expect(find.text('Takes effect Jan 2, 2027'), findsOneWidget);
        expect(find.text('What changed: Census twice'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect([for (final v in versions) v.versionNumber], [1, 2, 3]);
        expect(versions[1].effectiveTo, DateTime.utc(2027, 1, 1));
      },
    );
  });

  group('The new-version dialog (AC8, AC9)', () {
    Future<SavedPlan> openDialog(WidgetTester tester) async {
      final plan = await appWithSavedPlan();
      await plan.app.logWork(
        propertyId: plan.property.id,
        practice: plan.practices.first,
        date: DateTime.utc(2026, 3, 10),
        amount: 20,
      );
      await pumpTall(plan.app, tester);
      await openEditWizard(tester);
      await reviewAndSave(tester);
      expect(find.text('Save as version 2'), findsOneWidget);
      return plan;
    }

    testWidgets(
      'QA S02-13 AC8: the picker opens on the default date and offers Jan 1, 2026 (v1\'s first day) to Dec 31, 2028; Dec 31, 2025 is out of its range',
      (tester) async {
        await openDialog(tester);
        // 2026-12-21 (S08-1): the box itself is tapped, not the field's
        // center, which the 14 sp error line moves onto the caret's handle.
        await tapVisible(
          tester,
          find.descendant(
            of: field('Takes effect'),
            matching: find.byType(EditableText),
          ),
        );
        final picker = tester.widget<DatePickerDialog>(
          find.byType(DatePickerDialog),
        );
        expect(picker.firstDate, DateTime(2026, 1, 1));
        expect(picker.lastDate, DateTime(2028, 12, 31));
        expect(picker.initialDate, DateTime(2026, 11, 28));

        await tester.tap(find.byTooltip('Switch to input'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(DatePickerDialog),
            matching: find.byType(TextField),
          ),
          '12/31/2025',
        );
        await tester.tap(
          find.descendant(
            of: find.byType(DatePickerDialog),
            matching: find.text('OK'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Out of range.'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(DatePickerDialog),
            matching: find.text('Cancel'),
          ),
        );
        await tester.pumpAndSettle();
        // Canceling the picker keeps the default.
        expect(fieldText(tester, 'Takes effect'), 'Nov 28, 2026');
      },
    );

    testWidgets(
      'QA S02-13 AC9: dates on and around the edges: Jan 1, 2026 and Jan 1 or Dec 31, 2028 are refused under the field; Jan 2 and Dec 31, 2026, Jan 1 and Dec 31, 2027 are accepted',
      (tester) async {
        await openDialog(tester);
        const notAfter = 'The new version must take effect after Jan 1, 2026.';
        const tooLate = 'Choose a date no later than Dec 31, 2027.';
        for (final (date, message) in [
          ('01/01/2026', notAfter),
          ('01/02/2026', null),
          ('12/31/2026', null),
          ('01/01/2027', null),
          ('12/31/2027', null),
          ('01/01/2028', tooLate),
          ('12/31/2028', tooLate),
        ]) {
          await pickEffectiveDate(tester, date);
          for (final text in [notAfter, tooLate]) {
            expect(
              messageUnder('Takes effect', text),
              text == message ? findsOneWidget : findsNothing,
              reason: '$date: $text',
            );
          }
        }
      },
    );

    testWidgets(
      'QA S02-13 AC9: an empty, spaces-only or 501-character note is refused under its field and nothing is saved; 500 characters, and 500 emoji, are accepted',
      (tester) async {
        final plan = await openDialog(tester);
        const required = 'Describe what changed';
        const tooLong = 'Use 500 characters or fewer';

        await tapSaveVersion(tester);
        expect(messageUnder('What changed', required), findsOneWidget);
        expect(find.text('Save as version 2'), findsOneWidget);

        await tester.enterText(field('What changed'), '   \n  \n ');
        await tester.pumpAndSettle();
        expect(messageUnder('What changed', required), findsOneWidget);
        await tapSaveVersion(tester);
        expect(find.text('Save as version 2'), findsOneWidget);

        await tester.enterText(field('What changed'), 'x' * 501);
        await tester.pumpAndSettle();
        expect(messageUnder('What changed', tooLong), findsOneWidget);
        await tapSaveVersion(tester);
        expect(find.text('Save as version 2'), findsOneWidget);
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNotNull);

        // 500 user-perceived characters, each several code units.
        await tester.enterText(field('What changed'), '👍🏽' * 500);
        await tester.pumpAndSettle();
        expect(messageUnder('What changed', tooLong), findsNothing);
        // 500 plain characters with spaces around them (trimmed).
        await tester.enterText(field('What changed'), '  ${'y' * 500}  ');
        await tester.pumpAndSettle();
        expect(messageUnder('What changed', tooLong), findsNothing);
        expect(messageUnder('What changed', required), findsNothing);
        await tapSaveVersion(tester);

        expect(find.text('Plan saved as version 2'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect(versions.last.changeNote, 'y' * 500);
        expect(find.text('What changed: ${'y' * 500}'), findsOneWidget);
      },
    );

    testWidgets(
      'QA S02-13 AC9: a new version from Jan 1, 2027 reads "Takes effect Jan 1, 2027" and v1 runs through Dec 31, 2026; v2, with no work, is then edited in place and keeps its date',
      (tester) async {
        final plan = await openDialog(tester);
        await pickEffectiveDate(tester, '01/01/2027');
        await tester.enterText(field('What changed'), 'From next year');
        await tester.pumpAndSettle();
        await tapSaveVersion(tester);

        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('Takes effect Jan 1, 2027'), findsOneWidget);
        var versions = await savedVersions(plan.app, plan.property.id);
        expect(versions.first.effectiveTo, DateTime.utc(2026, 12, 31));

        // v2 has no work, so the next edit is in place and keeps its date.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        await reviewAndSave(tester);
        expect(find.text('Plan updated'), findsOneWidget);
        expect(find.text('Takes effect Jan 1, 2027'), findsOneWidget);
        versions = await savedVersions(plan.app, plan.property.id);
        expect(versions, hasLength(2));
      },
    );

    testWidgets(
      'QA S02-13 AC9: "Save version" with both fields wrong shows both messages and saves nothing; "Cancel" then keeps the draft on Review',
      (tester) async {
        final plan = await openDialog(tester);
        await pickEffectiveDate(tester, '01/01/2026');
        await tapSaveVersion(tester);
        expect(
          messageUnder(
            'Takes effect',
            'The new version must take effect after Jan 1, 2026.',
          ),
          findsOneWidget,
        );
        expect(
          messageUnder('What changed', 'Describe what changed'),
          findsOneWidget,
        );
        expect(await savedVersions(plan.app, plan.property.id), hasLength(1));
        await tester.tap(dialogButton('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Step 5 of 5: Review'), findsOneWidget);
        final save = tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Save changes'),
        );
        expect(save.onPressed, isNotNull);
      },
    );
  });

  group('A mid-year version (AC2, AC7, AC8)', () {
    testWidgets(
      'QA S02-13 AC2 AC7 AC8 AC9: v2 from Jul 1, 2026 edited in place keeps "In effect from Jul 1, 2026" though its start year changes; with work under v2 the next edit is "Save as version 3" after Jul 1',
      (tester) async {
        final plan = await appWithSavedPlan();
        final v2 = await saveSecondVersion(
          plan,
          effectiveFrom: DateTime.utc(2026, 7, 1),
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('In effect from Jul 1, 2026'), findsOneWidget);
        expect(find.text('What changed: Dropped burning'), findsOneWidget);

        // Work under v1 only: v2 is edited in place (S02-12 AC11).
        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        await nextStep(tester);
        await tester.enterText(field('Plan start year'), '2025');
        await tester.pumpAndSettle();
        await reviewAndSave(tester);
        expect(find.text('Plan updated'), findsOneWidget);
        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('In effect from Jul 1, 2026'), findsOneWidget);
        expect(find.text('2025 onward'), findsOneWidget);

        // An entry dated Aug 1 is under v2.
        final v2Practice = (await plan.app.plans.getPractices(v2.id)).first;
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: v2Practice,
          date: DateTime.utc(2026, 8, 1),
          amount: 5,
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        await reviewAndSave(tester);
        expect(find.text('Save as version 3'), findsOneWidget);
        expect(
          find.text(
            'Work is already logged under version 2, so your changes are '
            'saved as a new version.',
          ),
          findsOneWidget,
        );
        expect(fieldText(tester, 'Takes effect'), 'Nov 28, 2026');
        await pickEffectiveDate(tester, '07/01/2026');
        expect(
          messageUnder(
            'Takes effect',
            'The new version must take effect after Jul 1, 2026.',
          ),
          findsOneWidget,
        );
        await pickEffectiveDate(tester, '10/01/2026');
        await tester.enterText(field('What changed'), 'Autumn change');
        await tester.pumpAndSettle();
        await tapSaveVersion(tester);

        expect(find.text('Plan saved as version 3'), findsOneWidget);
        expect(find.text('Version 3'), findsOneWidget);
        expect(find.text('In effect from Oct 1, 2026'), findsOneWidget);
        expect(find.text('What changed: Autumn change'), findsOneWidget);
        final versions = await savedVersions(plan.app, plan.property.id);
        expect(
          [for (final v in versions) v.effectiveTo],
          [DateTime.utc(2026, 6, 30), DateTime.utc(2026, 9, 30), null],
        );
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-13 AC2 AC14: the Plan screen with v2\'s header, "What changed" and the unsaved-changes card meets both guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final plan = await appWithSavedPlan(
          files: ['Plan 2024.PDF', 'IMG_1.jpg'],
        );
        await saveSecondVersion(plan, effectiveFrom: DateTime.utc(2026, 7, 1));
        await plan.app.plans.startEdit(plan.property.id);
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);
        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('In effect from Jul 1, 2026'), findsOneWidget);
        expect(find.text('What changed: Dropped burning'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsOneWidget);
        await expectGuidelines(tester, 'Plan screen, v2');
      },
    );

    testWidgets(
      'QA S02-13 AC14: at 2.0x text, the new-version dialog with both messages meets both guidelines (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final plan = await appWithSavedPlan();
        await plan.app.logWork(
          propertyId: plan.property.id,
          practice: plan.practices.first,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await reviewAndSave(tester);
        await pickEffectiveDate(tester, '01/01/2026');
        await tapSaveVersion(tester);
        expect(
          messageUnder('What changed', 'Describe what changed'),
          findsOneWidget,
        );
        expect(
          messageUnder(
            'Takes effect',
            'The new version must take effect after Jan 1, 2026.',
          ),
          findsOneWidget,
        );
        await expectGuidelines(tester, 'New version dialog, 2.0x, errors');
      },
    );
  }

  group('Discarding with files attached during the edit (AC12)', () {
    testWidgets(
      'QA S02-13 AC12: a replaced file counts as one attached; Discard deletes only the replacement, and the saved PDF stays linked and opens',
      (tester) async {
        final plan = await appWithSavedPlan();
        final saved = (await plan.app.planDocuments.documentsFor(
          plan.version.id,
        )).single;
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        plan.app.picker.next = pickedFile('Plan 2025.docx');
        await fileOption(tester, 'Plan 2024.PDF', 'Replace');
        expect(find.text('Plan 2025.docx'), findsOneWidget);
        final replacement = [
          for (final path in plan.app.store.files.keys)
            if (path != saved.localPath) path,
        ].single;
        // The saved file is only unlinked from the draft, not deleted.
        expect(plan.app.store.deleted, isEmpty);

        await openMenuDiscard(tester);
        expect(
          find.text(
            '$keptText The file you attached while editing will be deleted.',
          ),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();

        expect(plan.app.store.deleted, [replacement]);
        expect(planDocumentValue('Plan 2024.PDF'), findsOneWidget);
        await tapVisible(tester, find.widgetWithText(TextButton, 'Open'));
        expect(
          plan.app.opener.calls.single.path,
          '${FakeFileStore.root}/${saved.localPath}',
        );
      },
    );

    testWidgets(
      'QA S02-13 AC12: a file attached then removed during the edit is deleted at once and not counted; a saved file removed from the draft is kept',
      (tester) async {
        final plan = await appWithSavedPlan(
          files: ['Plan 2024.PDF', 'IMG_1.jpg'],
        );
        final saved = await plan.app.planDocuments.documentsFor(
          plan.version.id,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        plan.app.picker.nextFiles = [pickedFile('Amendment.docx')];
        await tapVisible(tester, find.text('Add documents'));
        await fileOption(tester, 'Amendment.docx', 'Remove');
        await tester.tap(dialogButton('Remove'));
        await tester.pumpAndSettle();
        expect(plan.app.store.deleted, hasLength(1));
        await fileOption(tester, 'IMG_1.jpg', 'Remove');
        await tester.tap(dialogButton('Remove'));
        await tester.pumpAndSettle();
        expect(plan.app.store.deleted, hasLength(1));

        await openMenuDiscard(tester);
        expect(find.text(keptText), findsOneWidget);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(plan.app.store.deleted, hasLength(1));
        expect(await fileNamesOf(plan.app, plan.version.id), [
          'Plan 2024.PDF',
          'IMG_1.jpg',
        ]);
        for (final d in saved) {
          expect(plan.app.store.files.keys, contains(d.localPath));
        }
      },
    );

    testWidgets(
      'QA S02-13 AC6 AC12: "Discard changes" on the Plan screen\'s card names 2 attached files and deletes them; changed acres are kept',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        plan.app.picker.nextFiles = [
          pickedFile('IMG_1.jpg'),
          pickedFile('IMG_2.jpg'),
        ];
        await tapVisible(tester, find.text('Add page photos'));
        await nextStep(tester);
        await tester.enterText(field('Total acres'), '1,400');
        await tester.pumpAndSettle();
        await nextStep(tester);
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        await tapVisible(tester, find.byTooltip('Close'));

        expect(find.text('Unsaved plan changes'), findsOneWidget);
        await tapVisible(
          tester,
          find.widgetWithText(OutlinedButton, 'Discard changes'),
        );
        expect(
          find.text(
            '$keptText The 2 files you attached while editing will be '
            'deleted.',
          ),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(plan.app.store.deleted, hasLength(2));
        expect(find.text('Unsaved plan changes'), findsNothing);
        expect(planDocumentValue('Plan 2024.PDF'), findsOneWidget);
        final property = (await plan.app.properties.getById(plan.property.id))!;
        expect(property.totalAcres, 1400);
      },
    );
  });

  group('Deleting a practice that has entries (AC13)', () {
    testWidgets(
      'QA S02-13 AC13: a practice whose only entry was deleted gets no "Work already logged" line',
      (tester) async {
        final plan = await appWithSavedPlan();
        final entry = await plan.app.logWork(
          propertyId: plan.property.id,
          practice: plan.practices.first,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
        await plan.app.entries.softDelete(entry.id);
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        for (var i = 1; i < 4; i++) {
          await nextStep(tester);
        }
        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(tester, find.text('Delete practice'));
        expect(find.text('Delete this practice?'), findsOneWidget);
        expect(find.text('Work already logged for it is kept.'), findsNothing);
      },
    );

    testWidgets(
      'QA S02-13 AC13: deleting a practice with entries and saving v2 keeps its entries under v1, where the practice stays',
      (tester) async {
        final plan = await appWithSavedPlan();
        final burn = plan.practices.first;
        final entry = await plan.app.logWork(
          propertyId: plan.property.id,
          practice: burn,
          date: DateTime.utc(2026, 3, 10),
          amount: 20,
        );
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        for (var i = 1; i < 4; i++) {
          await nextStep(tester);
        }
        await tapVisible(tester, find.text('Prescribed burning'));
        await tapVisible(tester, find.text('Delete practice'));
        expect(
          find.text('Work already logged for it is kept.'),
          findsOneWidget,
        );
        await tester.tap(dialogButton('Delete'));
        await tester.pumpAndSettle();
        await reviewAndSave(tester);
        await pickEffectiveDate(tester, '07/01/2026');
        await tester.enterText(field('What changed'), 'Dropped burning');
        await tester.pumpAndSettle();
        await tapSaveVersion(tester);

        expect(find.text('Version 2'), findsOneWidget);
        expect(find.text('Prescribed burning'), findsNothing);
        final kept = (await plan.app.entries.getEntry(entry.id))!;
        expect(kept.planVersionId, plan.version.id);
        expect(kept.practiceKey, burn.practiceKey);
        expect(await practiceNames(plan.app, plan.version.id), [
          'Prescribed burning',
          'Spotlight counts',
        ]);
      },
    );
  });

  group('Leaving the wizard mid-edit (AC6)', () {
    testWidgets(
      'QA S02-13 AC6: edits made before leaving are kept; the Plan screen shows the saved plan meanwhile; "Edit plan" and "Continue editing" reopen the same draft at its step; Save then removes the card',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        await openEditWizard(tester);
        await nextStep(tester);
        await tester.enterText(field('Target species'), 'Mule deer');
        await tester.pumpAndSettle();
        await nextStep(tester);
        await nextStep(tester);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        final draft = (await plan.app.plans.getEditDraft(plan.property.id))!;
        // System back goes to the step before, as in the import.
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Step 3 of 5: Activities'), findsOneWidget);
        await nextStep(tester);
        await tapVisible(tester, find.byTooltip('Close'));

        expect(find.text('Unsaved plan changes'), findsOneWidget);
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        // The saved plan, not the draft, until "Save changes".
        expect(find.text('White-tailed deer, Bobwhite quail'), findsOneWidget);
        expect(find.text('Mule deer'), findsNothing);

        await tapVisible(tester, find.widgetWithText(TextButton, 'Edit plan'));
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        expect(
          (await plan.app.plans.getEditDraft(plan.property.id))!.id,
          draft.id,
        );
        await tapVisible(tester, find.byTooltip('Close'));
        await tapVisible(tester, find.text('Continue editing'));
        expect(find.text('Step 4 of 5: Practices'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 5: Property'), findsOneWidget);
        expect(fieldText(tester, 'Target species'), 'Mule deer');

        await reviewAndSave(tester);
        expect(find.text('Plan updated'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsNothing);
        expect(find.text('Mule deer'), findsOneWidget);
        expect(await plan.app.plans.getEditDraft(plan.property.id), isNull);
      },
    );

    testWidgets(
      'QA S02-13 AC6: the wizard opened on its own at /properties/<id>/plan/edit closes to the Plan screen with the card; Back on step 1 does the same',
      (tester) async {
        final plan = await appWithSavedPlan();
        await pumpTall(plan.app, tester);
        GoRouter.of(tester.element(find.byType(Scaffold).first))
            .go('/properties/${plan.property.id}/plan/edit');
        await tester.pumpAndSettle();
        expect(appBarText('Edit plan'), findsOneWidget);
        await tapVisible(tester, find.byTooltip('Close'));
        // Nothing in the plan changed, so S03-30 AC2 asks first; "Keep
        // draft" closes as before (S03-30 AC3).
        await tapVisible(tester, find.widgetWithText(TextButton, 'Keep draft'));
        expect(find.byType(PlanScreen), findsOneWidget);
        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsOneWidget);

        await tapVisible(tester, find.text('Continue editing'));
        expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tapVisible(tester, find.widgetWithText(TextButton, 'Keep draft'));
        expect(appBarText('Plan'), findsOneWidget);
        expect(find.text('Unsaved plan changes'), findsOneWidget);
      },
    );
  });

  testWidgets(
    'QA S02-13 D02-50: right after "Plan updated", "Edit plan" then "Next" can be tapped at 360 x 640 dp',
    (tester) async {
      tester.view.physicalSize = const Size(720, 1280);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final plan = await appWithSavedPlan();
      await plan.app.pump(tester);
      await openEditWizard(tester);
      await reviewAndSave(tester);
      expect(find.text('Plan updated'), findsOneWidget);

      // Within the snackbar's 4 seconds.
      await tester.tap(find.widgetWithText(TextButton, 'Edit plan'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 5: Plan document'), findsOneWidget);
      final next = find.widgetWithText(FilledButton, 'Next');
      final snackBars = find.byType(SnackBar);
      if (snackBars.evaluate().isNotEmpty) {
        expect(
          tester.getRect(snackBars.last).overlaps(tester.getRect(next)),
          isFalse,
        );
      }
      await tester.tap(next, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('Step 2 of 5: Property'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    },
  );

  group('320 dp at 2.0x text, light and dark', () {
    for (final brightness in Brightness.values) {
      testWidgets(
        'QA S02-13 AC1 AC2 AC6 AC8 AC12 AC14: the Plan screen with long texts, each edit step, the new-version dialog with both messages and the discard dialog fit 320 dp at 2.0x (${brightness.name})',
        (tester) async {
          final fonts = materialFonts();
          if (fonts == null) {
            fail('No material_fonts/Roboto-Regular.ttf in this Flutter SDK');
          }
          await tester.runAsync(() => loadRoboto(fonts));
          tester.platformDispatcher.platformBrightnessTestValue = brightness;
          addTearDown(
            tester.platformDispatcher.clearPlatformBrightnessTestValue,
          );
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          tester.view.physicalSize = const Size(640, 1280);
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);

          final long = 'Brush ${'management ' * 19}'.substring(0, 200);
          final plan = await appWithSavedPlan(
            files: ['Plan 2024.PDF', 'IMG_1.jpg', 'IMG_2.jpg'],
            practices: [
              PracticeFields(
                activity: Activity.habitatControl,
                description: long,
                unit: PracticeUnit.acres,
                targetAmount: 10000000,
                location: 'L' * 200,
                window: TimingWindow(12, 2),
              ),
              spotlightCounts(),
            ],
          );
          await saveSecondVersion(
            plan,
            effectiveFrom: DateTime.utc(2027, 1, 1),
            note: 'Changed ${'everything ' * 49}'.substring(0, 500),
          );
          await plan.app.plans.startEdit(plan.property.id);
          await plan.app.pump(tester);
          expect(tester.takeException(), isNull);

          await openPlanScreen(tester);
          expect(tester.takeException(), isNull, reason: 'Plan screen');
          expect(find.text('Unsaved plan changes'), findsOneWidget);
          // Below the card, built but off screen at 2.0x.
          expect(
            find.text('Takes effect Jan 1, 2027', skipOffstage: false),
            findsOneWidget,
          );
          await tester.drag(find.byType(ListView), const Offset(0, -3000));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'Plan screen, end');
          await tester.drag(find.byType(ListView), const Offset(0, 3000));
          await tester.pumpAndSettle();

          await tapVisible(tester, find.text('Discard changes'));
          expect(find.text('Discard your plan changes?'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'discard dialog');
          await tester.tap(dialogButton('Cancel'));
          await tester.pumpAndSettle();

          await tapVisible(tester, find.text('Continue editing'));
          for (final step in [
            'Step 1 of 5: Plan document',
            'Step 2 of 5: Property',
            'Step 3 of 5: Activities',
            'Step 4 of 5: Practices',
            'Step 5 of 5: Review',
          ]) {
            expect(find.text(step), findsOneWidget);
            expect(tester.takeException(), isNull, reason: step);
            if (!step.startsWith('Step 5')) await nextStep(tester);
          }

          // v2 has no work: log a 2027 mark so the dialog opens.
          await plan.app.completions.markDone(
            plan.property.id,
            plan.practices.last.practiceKey,
            2027,
          );
          await saveChanges(tester);
          expect(find.text('Save as version 3'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'dialog');
          await tester.enterText(field('What changed'), 'z' * 501);
          await tester.pumpAndSettle();
          await pickEffectiveDate(tester, '01/01/2027');
          await tapSaveVersion(tester);
          expect(
            find.text('The new version must take effect after Jan 1, 2027.'),
            findsOneWidget,
          );
          expect(find.text('Use 500 characters or fewer'), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'dialog, errors');
          for (final label in ['Cancel', 'Save version']) {
            final size = tester.getSize(dialogButton(label));
            expect(size.height, greaterThanOrEqualTo(48), reason: label);
          }
        },
      );
    }
  });
}
