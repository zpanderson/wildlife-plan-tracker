// S04-19 AC2 and AC3: the entry form, new or editing an entry, uses the
// guard (D31): "Discard changes?" when its inputs differ from when it
// opened, S03-16 AC5's and S03-18 AC8's prompt instead when new photos or
// files were added, and no dialog with nothing changed.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show documentsOf, ranch, receipt, tapButton;
import 'log_work_test.dart' show dateText, pickDay;

Future<List<LogEntry>> storedEntries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

Finder get logForm => find.byType(EntryFormScreen);
Finder get editForm => find.byType(EditEntryScreen);

Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> appBarBack(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

/// The text of the form field labeled [label].
String fieldText(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: field(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

Future<void> type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pumpAndSettle();
  await tester.enterText(field(label), text);
  await tester.pump();
}

/// The guards registered in the running app.
FormGuards guardsOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

/// Entry [entryId]'s photos that aren't deleted.
Future<List<Photo>> livePhotos(PhotoTestApp photos, String entryId) async => [
  for (final row in await photos.rowsOfEntry(entryId))
    if (row.deletedAt == null) row,
];

/// An entry on Mar 14, 2026 with two saved photos and a saved receipt.
Future<LogEntry> entryWithFiles(PhotoTestApp photos, Property property) async {
  final entry = await photos.entry(property.id);
  await photos.onEntry(property.id, entry.id, [
    preparedPhoto(property.id, name: 'a.jpg'),
    preparedPhoto(property.id, name: 'b.jpg'),
  ]);
  await documentsOf(photos).addAttached(
    [receipt(property.id)],
    propertyId: property.id,
    entryId: entry.id,
  );
  return entry;
}

void main() {
  group('S04-19 AC3: opened and closed with nothing changed, no dialog', () {
    for (final (name, back) in [
      ("the app bar's back", appBarBack),
      ('system back', systemBack),
    ]) {
      testWidgets('S04-19 AC3: "Log work" for a practice, then $name', (
        tester,
      ) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        expect(logForm, findsOneWidget);
        expect(guardsOf(tester).hasChanges, isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(logForm, findsNothing);
      });

      testWidgets('S04-19 AC3: "Edit entry" of an entry with saved photos and '
          'a receipt, its snapshot taken once it loaded, then $name', (
        tester,
      ) async {
        final (photos, property, _) = await ranch();
        final entry = await entryWithFiles(photos, property);
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.editEntry(entry.id));
        expect(appBarText('Edit entry'), findsOneWidget);
        expect(find.byType(PhotoThumbnail), findsNWidgets(2));
        expect(fieldText(tester, 'What was done'), 'Filled feeders');
        expect(guardsOf(tester).hasChanges, isFalse);
        await back(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(editForm, findsNothing);
      });
    }

    testWidgets('S04-19 AC3: typing a letter and deleting it, and turning '
        '"Date range" on and off again, is no change', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await type(tester, 'Notes', 'H');
      expect(guardsOf(tester).hasChanges, isTrue);
      await type(tester, 'Notes', '');
      final range = find.byKey(const ValueKey('date-range-toggle'));
      await tapVisible(tester, range);
      await tapVisible(tester, range);
      expect(guardsOf(tester).hasChanges, isFalse);
      await systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(logForm, findsNothing);
    });
  });

  group('S04-19 AC2 AC3: with a change, "Discard changes?"', () {
    testWidgets('S04-19 AC3: a new entry with typed notes asks; "Keep '
        'editing" keeps them; "Discard" closes and saves nothing', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await type(tester, 'Notes', 'Half done');
      expect(guardsOf(tester).count, 1);

      await appBarBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      expect(
        find.text("What you changed here won't be saved."),
        findsOneWidget,
      );
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(logForm, findsOneWidget);
      expect(fieldText(tester, 'Notes'), 'Half done');

      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(logForm, findsNothing);
      expect(await storedEntries(photos), isEmpty);
      expect(guardsOf(tester).hasChanges, isFalse);
    });

    testWidgets('S04-19 AC3: an edit with changed hours and "Date range" '
        'asks; "Discard" closes and the entry is as it was', (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await entryWithFiles(photos, property);
      final before = (await storedEntries(photos)).single;
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      await type(tester, 'Hours worked', '3');
      await tapVisible(tester, find.byKey(const ValueKey('date-range-toggle')));
      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(fieldText(tester, 'Hours worked'), '3');
      expect(
        find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
        isTrue,
      );

      await appBarBack(tester);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(editForm, findsNothing);
      final after = (await storedEntries(photos)).single;
      expect(after, before);
      expect(await livePhotos(photos, entry.id), hasLength(2));
    });

    testWidgets('S04-19 AC3: removing a saved photo from an edit is a '
        'change: "Discard changes?", and the photo stays', (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await entryWithFiles(photos, property);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      final saved = await photos.rowsOfEntry(entry.id);
      // The viewer opened from the form changes only the form (S03-16 AC9).
      await tester.ensureVisible(thumbnail(saved.first.id));
      await tester.pumpAndSettle();
      await tester.tap(thumbnail(saved.first.id));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete photo'));
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(editForm, findsOneWidget);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      await systemBack(tester);
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(editForm, findsNothing);
      expect(await livePhotos(photos, entry.id), hasLength(2));
    });
  });

  group('S04-19 AC3: new photos or files show the existing prompt instead', () {
    testWidgets('S04-19 AC3: a new photo with typed notes shows only "Discard '
        '1 new photo?"; its Discard deletes the photo\'s files and closes', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await type(tester, 'Notes', 'Half done');
      photos.galleryGives(['b.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      await appBarBack(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Discard 1 new photo?'),
        ),
        findsOneWidget,
      );
      expect(discardChangesDialog, findsNothing);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(fieldText(tester, 'Notes'), 'Half done');

      await systemBack(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(logForm, findsNothing);
      expect(photos.intake.discarded, hasLength(1));
      expect(await storedEntries(photos), isEmpty);
    });

    testWidgets('S04-19 AC3: a new file alone, on an edit, shows "Discard 1 '
        'new file?" and not "Discard changes?"', (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await entryWithFiles(photos, property);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(entry.id));
      photos.app.picker.nextFiles = [pickedFile('Invoice.pdf')];
      await tapButton(tester, 'Attach files');
      await systemBack(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Discard 1 new file?'),
        ),
        findsOneWidget,
      );
      expect(discardChangesDialog, findsNothing);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(editForm, findsNothing);
      expect(photos.attachments.discarded, hasLength(1));
    });
  });

  group(
    'Observation 59: the end date counts only while "Date range" is on',
    () {
      Finder range() => find.byKey(const ValueKey('date-range-toggle'));

      testWidgets('Observation 59: a new entry with another end date, range '
          'off and then on again (the end date starts over at the start '
          'date), is no change', (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await tapVisible(tester, range());
        await pickDay(tester, 'End date', 27);
        expect(guardsOf(tester).hasChanges, isTrue);
        await tapVisible(tester, range());
        expect(guardsOf(tester).hasChanges, isFalse);
        await tapVisible(tester, range());
        expect(dateText(tester, 'End date'), dateText(tester, 'Start date'));
        expect(guardsOf(tester).hasChanges, isTrue, reason: 'range on');
        await tapVisible(tester, range());
        await systemBack(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(logForm, findsNothing);
      });

      testWidgets('Observation 59: an edit saved as a range: turning the range '
          'off is a change, and so is turning it on again, since its end date '
          'starts over at the start date', (tester) async {
        final (photos, property, _) = await ranch();
        final entry = await photos.app.entries.add(
          EntryFields(
            propertyId: property.id,
            activity: Activity.supplementalFood,
            startDate: DateTime.utc(2026, 3, 10),
            endDate: DateTime.utc(2026, 3, 14),
            description: 'Filled feeders',
          ),
        );
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.editEntry(entry.id));
        expect(guardsOf(tester).hasChanges, isFalse);
        await tapVisible(tester, range());
        expect(guardsOf(tester).hasChanges, isTrue);
        await tapVisible(tester, range());
        expect(dateText(tester, 'End date'), 'Mar 10, 2026');
        expect(guardsOf(tester).hasChanges, isTrue);
        await systemBack(tester);
        expect(discardChangesDialog, findsOneWidget);
      });
    },
  );
}
