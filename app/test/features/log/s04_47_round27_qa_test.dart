// QA round 27 (S04-47) on the entry form, outside the developer's tests:
// - AC1 with the form over another pushed screen (the Agenda): only the
//   form closes, its caller's push gets `true`, and once it has closed the
//   same reminder is pushed at once (no stale busy registration).
// - AC1 while Save waits for a photo being prepared (the developer's three
//   wait for the position).
// - Reading 5: a file from "Attach files" that comes back between
//   "Discard" and the form's close is discarded (`_attachFiles`'
//   `_discarding` check, which the developer's tests don't reach).
// - Reading 1 (as built): a pushed reminder tapped while "Discard" deletes
//   the new files is dropped with no message.
// - D04-16 (and as built): a camera photo whose gallery copy failed, ready
//   after "Discard", says "The photo was added, … It's kept in the app."
//   on the screen under the closed form, though it was deleted. (Fixed on
//   2026-12-05: no such message; the "(as built)" test was deleted, and a
//   twin with the gallery copy refused was added.)
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/document_providers.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/photo_intake.dart';
import 'package:wildlife_plan_tracker/core/data/photo_providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/attachments.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_labels.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/platform/plan_file_picker.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../core/app/notification_discard_test.dart'
    show guardsOf, notesText, payloadFor, typeNotes;
import '../../support/document_fakes.dart';
import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/photo_widget_helpers.dart'
    show PhotoTestApp, preparedPhoto;
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;
import 'log_work_test.dart' show storedEntries;

Finder get _message => find.text(EntryTexts.savingWait);
Finder get _logForm => find.byType(EntryFormScreen, skipOffstage: false);
Finder get _save => find.widgetWithText(FilledButton, 'Save');

final _fix = LoggedFix.tryCreate(30.0051234, -97.9951234, 8)!;

/// A new form's position request that answers only when the test says.
class _HeldLocation implements EntryLocation {
  final answers = <Completer<LoggedFix?>>[];

  @override
  Future<LoggedFix?> request() {
    final answer = Completer<LoggedFix?>();
    answers.add(answer);
    return answer.future;
  }
}

/// Receipts whose discarding ([discardHold]) and files' preparation
/// ([filesHold]) can be held.
class _HeldDiscards extends FakeAttachmentService {
  Completer<void>? discardHold;
  Completer<void>? filesHold;

  @override
  Future<AttachOutcome> attachFiles(
    List<PickedFile> files, {
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    final gate = filesHold;
    if (gate != null) await gate.future;
    return super.attachFiles(
      files,
      propertyId: propertyId,
      existing: existing,
      target: target,
      kind: kind,
    );
  }

  @override
  Future<void> discard(Iterable<PreparedDocument> documents) async {
    final gate = discardHold;
    if (gate != null) await gate.future;
    await super.discard(documents);
  }
}

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// Pumps [photos]' app with [attachments] for receipts and files.
Future<void> _pumpWith(
  WidgetTester tester,
  PhotoTestApp photos,
  _HeldDiscards attachments,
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

void main() {
  group('QA S04-47 AC1 (round 27): only the form closes', () {
    testWidgets('QA S04-47 AC1: the entry form pushed over the Agenda, Save '
        'waiting for the position; the report reminder (/properties/<id>) '
        'is dropped; once saved, the form alone closes to the Agenda, its '
        'push gets true, and the same reminder tapped then is pushed at '
        'once', (tester) async {
      final (app, home, _) = await scheduleApp();
      final creek = await app.addProperty('Creek Place');
      await app.addPlan(
        creek.id,
        practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
      );
      final location = _HeldLocation();
      app.entryLocation = location;
      await app.pump(tester);

      await pushTo(tester, '/schedule?propertyId=${home.id}&month=2026-12');
      expect(appBarText('Agenda'), findsOneWidget);
      final practices = await app.plans.getSavedPractices(home.id);
      final result = routerOf(tester).push<Object?>(
        AppRoutes.logPractice(practices.first.practiceKey, propertyId: home.id),
      );
      await tester.pumpAndSettle();
      expect(_logForm, findsOneWidget);
      await typeNotes(tester, 'Checked both troughs');
      await tester.tap(_save);
      await _frames(tester, 3);

      final report = AppRoutes.propertyDetails(creek.id);
      app.notifications.tap(payloadFor(report));
      await _frames(tester, 3);
      expect(_message, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(appBarText('Creek Place'), findsNothing, reason: 'dropped');
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
      expect(notesText(tester), 'Checked both troughs');

      location.answers.single.complete(_fix);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(await result, isTrue, reason: "the caller's result");
      expect(_logForm, findsNothing);
      expect(appBarText('Agenda'), findsOneWidget, reason: 'not popped');
      final entries = await storedEntries(app);
      expect(entries, hasLength(1));
      expect(entries.single.notes, 'Checked both troughs');
      expect(guardsOf(tester).count, 0);

      // No busy registration is left behind: the same reminder now opens.
      app.notifications.tap(payloadFor(report));
      await tester.pumpAndSettle();
      expect(_message, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(appBarText('Agenda'), findsOneWidget);
    });

    testWidgets('QA S04-47 AC1: a form whose only change is a photo being '
        'prepared, Save waiting for it: a practice chore\'s reminder '
        '(/log/new) is dropped with "Saving…"; when the photo is ready the '
        'entry is saved once with it and the form closes to Home', (
      tester,
    ) async {
      final (photos, property, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      photos.intake.hold = Completer<void>();
      photos.galleryGives(['held.jpg']);
      final add = find.widgetWithText(OutlinedButton, 'Add photos');
      await tester.ensureVisible(add);
      await _frames(tester, 5);
      await tester.tap(add);
      await _frames(tester, 5);
      await tester.tap(find.text('Choose from gallery'));
      await _frames(tester, 5);

      await tester.tap(_save);
      await _frames(tester, 3);
      final chore = Uri(
        path: '/log/new',
        queryParameters: {
          'propertyId': property.id,
          'practiceKey': key,
          'date': 'today',
        },
      ).toString();
      for (var tap = 0; tap < 2; tap++) {
        photos.app.notifications.tap(payloadFor(chore));
        await _frames(tester, 3);
        expect(_message, findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget, reason: 'once');
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsOneWidget, reason: 'nothing pushed');
      }

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      final entries = await photos.db.select(photos.db.logEntries).get();
      expect(entries, hasLength(1));
      final rows = await photos.db.select(photos.db.photos).get();
      expect(rows.map((row) => row.fileName), ['held.jpg']);
      expect(photos.intake.discarded, isEmpty);
    });
  });

  group('QA S04-47 reading 5 (round 27)', () {
    testWidgets('QA S04-47 AC4 (reading 5): a file from "Attach files" that '
        'comes back between "Discard" and the form\'s close is discarded '
        'with the other new file, not put on the form', (tester) async {
      final (photos, _, key) = await ranch();
      final attachments = _HeldDiscards();
      await _pumpWith(tester, photos, attachments);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _attach(tester, photos, 'Feed store.pdf');
      attachments.filesHold = Completer<void>();
      await _attach(tester, photos, 'Seed invoice.pdf');

      attachments.discardHold = Completer<void>();
      await tester.pageBack();
      await _frames(tester, 5);
      expect(_inDialog('Discard 1 new file?'), findsOneWidget);
      await tester.tap(_inDialog('Discard'));
      await _frames(tester, 3);
      expect(_logForm, findsOneWidget, reason: 'still closing');

      attachments.filesHold!.complete();
      await _frames(tester, 3);
      expect(find.text('Seed invoice.pdf'), findsNothing, reason: 'not added');
      attachments.discardHold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(
        attachments.discarded.map((d) => d.fileName),
        unorderedEquals(['Feed store.pdf', 'Seed invoice.pdf']),
      );
      expect(await photos.db.select(photos.db.documents).get(), isEmpty);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
    });
  });

  group('QA S04-47 reading 1 (round 27, as built)', () {
    testWidgets('QA S04-47 reading 1 (as built): a pushed reminder tapped '
        'while "Discard" deletes the new file is dropped with no message; '
        'the form then closes to Home and nothing is pushed', (tester) async {
      final (photos, _, key) = await ranch();
      final attachments = _HeldDiscards();
      await _pumpWith(tester, photos, attachments);
      final creek = await photos.app.addProperty('Creek Place');
      await pushTo(tester, AppRoutes.logPractice(key));
      await _attach(tester, photos, 'Feed store.pdf');

      attachments.discardHold = Completer<void>();
      await tester.pageBack();
      await _frames(tester, 5);
      await tester.tap(_inDialog('Discard'));
      await _frames(tester, 3);
      expect(_logForm, findsOneWidget, reason: 'deleting the file');

      photos.app.notifications.tap(
        payloadFor('/schedule?propertyId=${creek.id}&month=2026-12'),
      );
      await _frames(tester, 3);
      expect(appBarText('Agenda'), findsNothing, reason: 'dropped');
      expect(find.byType(SnackBar), findsNothing, reason: 'silently');
      expect(find.byType(AlertDialog), findsNothing);

      attachments.discardHold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Agenda'), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(attachments.discarded.map((d) => d.fileName), ['Feed store.pdf']);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
    });
  });
  group('QA S04-47 D04-16 (round 27)', () {
    /// A new entry with a camera photo held in preparation whose gallery
    /// copy failed (or, with [refused], was refused); Back, "Discard", then
    /// the photo is ready.
    Future<PhotoTestApp> discardBeforeReady(
      WidgetTester tester, {
      bool refused = false,
    }) async {
      final (photos, property, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      photos.intake.hold = Completer<void>();
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        photos: [
          preparedPhoto(
            property.id,
            origin: PhotoOrigin.camera,
            name: picked.single.name,
          ),
        ],
        galleryFailed: !refused,
        galleryRefused: refused,
      );
      photos.cameraGives('IMG_0001.jpg');
      final add = find.widgetWithText(OutlinedButton, 'Add photos');
      await tester.ensureVisible(add);
      await _frames(tester, 5);
      await tester.tap(add);
      await _frames(tester, 5);
      await tester.tap(find.text('Take photo'));
      await _frames(tester, 5);
      await tester.pageBack();
      await _frames(tester, 5);
      await tester.tap(_inDialog('Discard'));
      await _frames(tester);
      expect(_logForm, findsNothing);
      photos.intake.hold!.complete();
      await _frames(tester, 3);
      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded, hasLength(1), reason: 'deleted');
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
      expect(appBarText('Home Ranch'), findsOneWidget);
      return photos;
    }

    testWidgets('QA S04-47 D04-16: a camera photo ready after "Discard" '
        'closed the form is deleted, and no message says it was added or '
        'kept in the app', (tester) async {
      await discardBeforeReady(tester);
      expect(find.text(galleryFailedMessage), findsNothing);
      expect(find.textContaining('The photo was added'), findsNothing);
    });
    // Unskipped on 2026-12-05 with D04-16's fix (S04-48 and S04-49's
    // batch); its "(as built)" twin, which expected the message, was
    // deleted. The twin below has the gallery copy refused.

    testWidgets('QA S04-47 D04-16: a camera photo whose gallery copy was '
        'refused, ready after "Discard" closed the form, is deleted, and no '
        'message says it was added', (tester) async {
      await discardBeforeReady(tester, refused: true);
      expect(find.text(galleryRefusedMessage), findsNothing);
      expect(find.textContaining('The photo was added'), findsNothing);
    });
  });
}
