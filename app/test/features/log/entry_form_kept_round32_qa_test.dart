// QA round 32 (v0.4.0): D04-19 on the Log work form, beyond the
// developer's entry_form_kept_after_discard_test.dart. A receipt still
// being added when a tapped reminder's "Discard" runs ends right on either
// side of `kept` (deleted when it comes back during the discard, added
// when it comes back after), and a later reminder asks again about only
// what the form holds, and discards it. The developer's reading 2, a photo
// ready in the same turn as the throw that keeps the form, is pinned as
// built (observation 138).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/document_providers.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/prepared_photo.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/document_fakes.dart';
import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import '../../support/form_discard_helpers.dart' show formGuardsOf;
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;

Finder get _logForm => find.byType(EntryFormScreen, skipOffstage: false);

Finder get _save =>
    find.descendant(of: find.byType(AppBar), matching: find.byType(TextButton));

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<TextButton>(_save).onPressed != null;

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// An attachment service whose "Attach files" waits for [hold] when set.
class _HeldAttachments extends FakeAttachmentService {
  Completer<void>? hold;

  @override
  Future<AttachOutcome> attachFiles(
    List<PickedFile> files, {
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    final gate = hold;
    if (gate != null) await gate.future;
    return super.attachFiles(
      files,
      propertyId: propertyId,
      existing: existing,
      target: target,
      kind: kind,
    );
  }
}

/// [photos]'s app, as `PhotoTestApp.pump` builds it, with [attachments].
Future<void> _pump(
  WidgetTester tester,
  PhotoTestApp photos,
  FakeAttachmentService attachments,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...photos.app.overrides,
        ...mapOverrides(
          tiles: photos.map.tiles,
          surface: photos.map.surface,
          location: photos.map.location,
        ),
        photoSourceProvider.overrideWithValue(photos.source),
        photoIntakeProvider.overrideWithValue(photos.intake),
        attachmentServiceProvider.overrideWithValue(attachments),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
}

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

/// "Attach files" with [name]; the service may hold it.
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

/// A guard under the open form: it answers "Discard"; its discard waits
/// for [gate] (if any), then throws.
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
/// the form's question ([title]); returns the registry's answer (null, or
/// the error).
Future<Future<Object?>> _reminderDiscard(
  WidgetTester tester,
  String title,
) async {
  final asked = formGuardsOf(tester)
      .mayReplaceStack()
      .then<Object?>((answer) => answer, onError: (Object e) => e);
  await _frames(tester, 5);
  expect(_inDialog(title), findsOneWidget);
  await tester.tap(_inDialog(DiscardTexts.discard));
  await _frames(tester, 5);
  return asked;
}

void main() {
  group('QA round 32: the Log work form kept after the registry discarded '
      'it', () {
    testWidgets('QA D04-19: a receipt that comes back while the discard runs '
        'is deleted and never shown; once the form is kept, a receipt that '
        'comes back is added, and Save writes only it', (tester) async {
      final (photos, _, key) = await ranch();
      final attachments = _HeldAttachments();
      await _pump(tester, photos, attachments);
      final log = <String>[];
      final gate = Completer<void>();
      final under = _throwingUnder(tester, log, gate: gate);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Filled both feeders');
      attachments.hold = Completer<void>();
      await _attach(tester, photos, 'During.pdf');
      expect(find.text('During.pdf'), findsNothing, reason: 'still adding');

      final asked = await _reminderDiscard(tester, DiscardTexts.title);
      expect(log, ['discard under'], reason: 'the guard under it waits');
      // The receipt comes back while the discard runs.
      attachments.hold!.complete();
      await _frames(tester);
      expect(attachments.discarded.map((d) => d.fileName), ['During.pdf']);
      expect(find.text('During.pdf'), findsNothing);

      gate.complete();
      expect(await asked, isA<StateError>());
      await _frames(tester);
      formGuardsOf(tester).unregister(under);
      expect(tester.takeException(), isNull);
      expect(_logForm, findsOneWidget);
      expect(_saveEnabled(tester), isTrue);
      expect(find.text('During.pdf'), findsNothing);

      attachments.hold = Completer<void>();
      await _attach(tester, photos, 'After.pdf');
      attachments.hold!.complete();
      await _frames(tester);
      expect(find.text('After.pdf'), findsOneWidget);
      expect(attachments.discarded.map((d) => d.fileName), ['During.pdf']);

      await tester.tap(_save);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      final entry = (await photos.db.select(photos.db.logEntries).get()).single;
      expect(entry.notes, 'Filled both feeders');
      final documents = await photos.db.select(photos.db.documents).get();
      expect([for (final d in documents) d.fileName], ['After.pdf']);
    });

    testWidgets('QA D04-19: once the form is kept, a later tapped reminder '
        'asks about only the photo it now holds ("Discard 1 new photo?", not '
        'the deleted ones), and its "Discard" deletes that photo and lets '
        'the navigation go on', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      final log = <String>[];
      final under = _throwingUnder(tester, log);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');
      await _addPhotos(tester, photos, ['one.jpg', 'two.jpg']);
      photos.intake.hold = Completer<void>();
      await _addPhotos(tester, photos, ['held.jpg']);

      final first = await _reminderDiscard(tester, 'Discard 3 new photos?');
      expect(await first, isA<StateError>());
      await _frames(tester);
      formGuardsOf(tester).unregister(under);
      expect(photos.intake.discarded.map((p) => p.fileName), [
        'one.jpg',
        'two.jpg',
      ]);
      photos.intake.hold!.complete();
      await _frames(tester);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(formGuardsOf(tester).count, 1);

      final second = await _reminderDiscard(tester, 'Discard 1 new photo?');
      expect(await second, isTrue);
      await _frames(tester);
      expect(photos.intake.discarded.map((p) => p.fileName), [
        'one.jpg',
        'two.jpg',
        'held.jpg',
      ]);
      expect(tester.takeException(), isNull);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
    });

    testWidgets('QA D04-19, S04-35 AC13: Log work whose only change was a new '
        'photo is unchanged once kept (the photo is gone): it isn\'t '
        'registered, and Back closes it at once with no question', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      final log = <String>[];
      final under = _throwingUnder(tester, log);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _addPhotos(tester, photos, ['only.jpg']);
      expect(formGuardsOf(tester).count, 2);

      final asked = await _reminderDiscard(tester, 'Discard 1 new photo?');
      expect(await asked, isA<StateError>());
      await _frames(tester);
      formGuardsOf(tester).unregister(under);
      expect(photos.intake.discarded.map((p) => p.fileName), ['only.jpg']);
      expect(find.byType(PhotoThumbnail), findsNothing);
      expect(formGuardsOf(tester).count, 0);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA observation 138 (as built; the developer\'s reading 2): '
        'a camera photo whose gallery copy failed, ready in the same turn as '
        'the throw that keeps the form, is added and kept, but "couldn\'t be '
        'saved to the phone\'s gallery" isn\'t shown then; it shows with the '
        'next such photo', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      final log = <String>[];
      final gate = Completer<void>();
      final under = _throwingUnder(tester, log, gate: gate);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        photos: [
          for (final photo in picked)
            preparedPhoto(
              target.propertyId,
              origin: PhotoOrigin.camera,
              name: photo.name,
              galleryCopy: GalleryCopyState.failed,
            ),
        ],
        galleryFailed: true,
      );
      Future<void> takePhoto(String name) async {
        photos.cameraGives(name);
        final button = find.widgetWithText(OutlinedButton, 'Add photos');
        await tester.ensureVisible(button);
        await _frames(tester, 5);
        await tester.tap(button);
        await _frames(tester, 5);
        await tester.tap(find.text('Take photo'));
        await _frames(tester, 5);
      }

      photos.intake.hold = Completer<void>();
      await takePhoto('first.jpg');
      final asked = await _reminderDiscard(tester, 'Discard 1 new photo?');
      // The photo is ready, and the discard under the form throws, in the
      // same turn: the form reads "discarding" for the message, then is
      // kept before the photo reaches its list.
      photos.intake.hold!.complete();
      gate.complete();
      await _frames(tester);
      expect(await asked, isA<StateError>());
      formGuardsOf(tester).unregister(under);
      expect(photos.intake.discarded, isEmpty);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(find.text(galleryFailedMessage), findsNothing);
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      photos.intake.hold = null;
      await takePhoto('second.jpg');
      expect(find.text(galleryFailedMessage), findsOneWidget);
      expect(find.byType(PhotoThumbnail), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  });
}
