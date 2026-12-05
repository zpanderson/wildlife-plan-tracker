// D04-19 (S04-35 AC13): the Log work form and the edit form, discarded by
// a tapped Home reminder's "Discard" before a form under them whose discard
// throws, are usable again with their values: Save is enabled and Back asks
// again. What the discard deleted (new photos' and files' copies) leaves the
// form; a photo still being prepared is added when it is ready afterwards,
// and one ready while the discard ran was deleted then and isn't shown.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/form_discard_helpers.dart' show formGuardsOf;
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;

Finder get _logForm => find.byType(EntryFormScreen, skipOffstage: false);
Finder get _editForm => find.byType(EditEntryScreen, skipOffstage: false);

/// The form's Save button.
Finder get _save =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextButton));

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<TextButton>(_save).onPressed != null;

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// Frames, as a photo being prepared keeps `pumpAndSettle` from settling.
Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _typeNotes(WidgetTester tester, String text) async {
  final notes = field('Notes').last;
  await tester.ensureVisible(notes);
  await _frames(tester, 3);
  await tester.enterText(notes, text);
  await tester.pump();
}

String _notesText(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(
        of: field('Notes').last,
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

/// "Add photos", "Choose from gallery" with [names].
Future<void> _addPhotos(
  WidgetTester tester,
  PhotoTestApp photos,
  List<String> names,
) async {
  photos.galleryGives(names);
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester, 5);
  await tester.tap(button);
  await _frames(tester, 5);
  await tester.tap(find.text('Choose from gallery'));
  await _frames(tester, 5);
}

/// "Attach files" with [name].
Future<void> _attach(
  WidgetTester tester,
  PhotoTestApp photos,
  String name,
) async {
  photos.app.picker.nextFiles = [pickedFile(name)];
  final button = find.widgetWithText(OutlinedButton, 'Attach files');
  await tester.ensureVisible(button);
  await _frames(tester, 5);
  await tester.tap(button);
  await _frames(tester, 5);
}

/// The photos the intake prepares from now on, recorded by name.
Map<String, PreparedPhoto> _recordPrepared(PhotoTestApp photos) {
  final prepared = <String, PreparedPhoto>{};
  photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
    photos: [
      for (final photo in picked)
        prepared[photo.name] = preparedPhoto(
          target.propertyId,
          origin: origin,
          name: photo.name,
        ),
    ],
  );
  return prepared;
}

/// A guard under the open form, registered now: asked, it answers
/// "Discard"; its discard waits for [gate] (if any), then throws.
Object _throwingUnder(
  WidgetTester tester,
  List<String> log, {
  Completer<void>? gate,
}) {
  final owner = Object();
  formGuardsOf(tester).register(
    owner,
    FormGuard(
      ask: () async => true,
      discard: () async {
        log.add('discard under');
        if (gate != null) await gate.future;
        throw StateError('under: a file not deleted');
      },
      kept: () => log.add('kept under'),
    ),
  );
  return owner;
}

/// Asks the registry as a tapped Home reminder does and taps "Discard" in
/// the form's question ([title]); returns the registry's answer, which
/// ends with the error.
Future<Future<Object?>> _reminderDiscard(
  WidgetTester tester,
  String title,
) async {
  final asked = formGuardsOf(tester)
      .mayReplaceStack()
      .then<Object?>((_) => null, onError: (Object e) => e);
  await _frames(tester, 5);
  expect(_inDialog(title), findsOneWidget);
  await tester.tap(_inDialog(DiscardTexts.discard));
  await _frames(tester, 5);
  return asked;
}

void main() {
  group('D04-19: the entry form kept after the registry discarded it', () {
    testWidgets('D04-19: Log work with notes, a prepared photo, a file and a '
        'photo being prepared: once the reminder is dropped, the form is '
        'usable again with its notes; the deleted photo and file are gone '
        'from it; the photo being prepared is added when ready, not deleted, '
        'and Save writes it', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      final log = <String>[];
      final under = _throwingUnder(tester, log);
      await pushTo(tester, AppRoutes.logPractice(key));
      final prepared = _recordPrepared(photos);
      await _typeNotes(tester, 'Filled both feeders');
      await _addPhotos(tester, photos, ['ready.jpg']);
      await _attach(tester, photos, 'Feed store.pdf');
      photos.intake.hold = Completer<void>();
      await _addPhotos(tester, photos, ['held.jpg']);
      expect(find.byType(PhotoThumbnail), findsNWidgets(2));
      expect(find.text('Feed store.pdf'), findsOneWidget);

      final asked = await _reminderDiscard(
        tester,
        'Discard 2 new photos and 1 file?',
      );
      expect(await asked, isA<StateError>());
      await _frames(tester);
      expect(log, ['discard under', 'kept under']);
      formGuardsOf(tester).unregister(under);

      // Usable again, with its values.
      expect(tester.takeException(), isNull);
      expect(_logForm, findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(_notesText(tester), 'Filled both feeders');
      expect(formGuardsOf(tester).count, 1);
      // What the discard deleted isn't shown; the photo being prepared is.
      expect(photos.intake.discarded.map((p) => p.fileName), ['ready.jpg']);
      expect(photos.attachments.discarded.map((d) => d.fileName), [
        'Feed store.pdf',
      ]);
      expect(find.text('Feed store.pdf'), findsNothing);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Ready after the form was kept: added, not deleted.
      photos.intake.hold!.complete();
      await _frames(tester);
      expect(photos.intake.discarded.map((p) => p.fileName), ['ready.jpg']);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      final entry = (await photos.db.select(photos.db.logEntries).get()).single;
      expect(entry.notes, 'Filled both feeders');
      final rows = await photos.rowsOfEntry(entry.id);
      expect([for (final row in rows) row.id], [prepared['held.jpg']!.id]);
      expect(await photos.db.select(photos.db.documents).get(), isEmpty);
    });

    testWidgets('D04-19: a photo ready while the discard runs is deleted then '
        'and not shown once the form is kept; Back then asks "Discard '
        'changes?" and "Discard" closes the form, nothing written', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      final log = <String>[];
      final gate = Completer<void>();
      final under = _throwingUnder(tester, log, gate: gate);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');
      photos.intake.hold = Completer<void>();
      await _addPhotos(tester, photos, ['held.jpg']);

      final asked = await _reminderDiscard(tester, 'Discard 1 new photo?');
      expect(log, ['discard under'], reason: 'the form under it waits');
      photos.intake.hold!.complete();
      await _frames(tester);
      expect(photos.intake.discarded.map((p) => p.fileName), ['held.jpg']);

      gate.complete();
      expect(await asked, isA<StateError>());
      await _frames(tester);
      formGuardsOf(tester).unregister(under);
      expect(tester.takeException(), isNull);
      expect(_logForm, findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(find.byType(PhotoThumbnail), findsNothing);
      expect(photos.intake.discarded, hasLength(1), reason: 'once');

      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(_logForm, findsNothing);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
    });

    testWidgets('D04-19: editing an entry with a saved photo, a new photo and '
        'new notes: once the reminder is dropped, the form is usable again; '
        'the new photo is gone, the saved one stays, Back asks "Discard '
        'changes?" and Save writes the notes only', (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      final saved = await photos.onEntry(property.id, entry.id, [
        preparedPhoto(property.id, name: 'saved.jpg'),
      ]);
      await photos.pump(tester);
      final log = <String>[];
      final under = _throwingUnder(tester, log);
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pumpAndSettle();
      expect(_editForm, findsOneWidget);
      await _typeNotes(tester, 'Both feeders');
      await _addPhotos(tester, photos, ['new.jpg']);
      expect(find.byType(PhotoThumbnail), findsNWidgets(2));

      final asked = await _reminderDiscard(tester, 'Discard 1 new photo?');
      expect(await asked, isA<StateError>());
      await tester.pumpAndSettle();
      formGuardsOf(tester).unregister(under);
      expect(tester.takeException(), isNull);
      expect(_editForm, findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(_notesText(tester), 'Both feeders');
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(photos.intake.discarded.map((p) => p.fileName), ['new.jpg']);
      expect(formGuardsOf(tester).count, 1);

      // No new photo is left, so Back asks "Discard changes?".
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();

      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(_editForm, findsNothing);
      final stored = (await photos.app.entries.getEntry(entry.id))!;
      expect(stored.notes, 'Both feeders');
      final rows = await photos.rowsOfEntry(entry.id);
      expect([for (final row in rows) row.id], [saved.single.id]);
      expect(rows.single.deletedAt, isNull);
    });
  });
}
