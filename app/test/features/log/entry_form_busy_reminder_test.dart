// S04-47 on the entry form: a tapped reminder whose route is pushed
// (`/log/new?…`, `/schedule?…`, `/properties/<id>`) while Save waits is
// dropped with "Saving… The form closes when the entry is saved." (AC1);
// with no busy form it is pushed at once, as before (AC3); and "Discard"
// with photos being prepared closes the form at once, each photo being
// deleted when its preparation ends (AC4). The position, the photos and
// the receipts are held by fakes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/attachment_service.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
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
import 'package:wildlife_plan_tracker/core/platform/photo_source.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../core/app/notification_discard_test.dart'
    show guardsOf, notesText, openLogForm, payloadFor, typeNotes;
import '../../support/document_fakes.dart';
import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/photo_widget_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;
import 'log_work_test.dart' show storedEntries;

Finder get _message => find.text(EntryTexts.savingWait);
Finder get _logForm => find.byType(EntryFormScreen, skipOffstage: false);
Finder get _editForm => find.byType(EditEntryScreen, skipOffstage: false);
Finder get _save => find.widgetWithText(FilledButton, 'Save');
const _notSaved = "The entry couldn't be saved.";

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

/// Receipts whose preparation ([attachHold]) and discarding
/// ([discardHold]) can be held.
class _HeldAttachments extends FakeAttachmentService {
  Completer<void>? attachHold;
  Completer<void>? discardHold;
  var discardCalls = 0;

  @override
  Future<AttachOutcome> attachPhoto(
    PickedPhoto photo, {
    required PhotoOrigin origin,
    required String propertyId,
    required int existing,
    required AttachmentTarget target,
    required DocumentKind kind,
  }) async {
    final gate = attachHold;
    if (gate != null) await gate.future;
    return super.attachPhoto(
      photo,
      origin: origin,
      propertyId: propertyId,
      existing: existing,
      target: target,
      kind: kind,
    );
  }

  @override
  Future<void> discard(Iterable<PreparedDocument> documents) async {
    discardCalls++;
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

Future<void> _refuseEntries(AppDatabase db) => db.customStatement(
  'CREATE TRIGGER s04_47_refuse BEFORE INSERT ON log_entries '
  "BEGIN SELECT RAISE(ABORT, 'refused'); END",
);

/// Home Ranch (current, the schedule plan, "Water source checks" overdue)
/// and Creek Place (Fence repair, year-round), on 2026-12-10, with the
/// position held.
Future<(TestApp, Property, Property, PlannedPractice, _HeldLocation)>
_ranches() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  final (_, [fence]) = await app.addPlan(
    creek.id,
    practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
  );
  final location = _HeldLocation();
  app.entryLocation = location;
  return (app, home, creek, fence, location);
}

/// The three kinds of pushed route a reminder has, for Creek Place.
String _choreRoute(Property creek, PlannedPractice fence) => Uri(
  path: '/log/new',
  queryParameters: {
    'propertyId': creek.id,
    'practiceKey': fence.practiceKey,
    'date': 'today',
  },
).toString();

String _agendaRoute(Property creek) =>
    '/schedule?propertyId=${creek.id}&month=2026-12';

String _reportRoute(Property creek) => AppRoutes.propertyDetails(creek.id);

Future<String?> _current(TestApp app) =>
    app.settings.getValue(SettingKeys.lastPropertyId);

/// Taps [route]'s notification twice, as an impatient user would.
Future<void> _tapTwice(WidgetTester tester, TestApp app, String route) async {
  app.notifications.tap(payloadFor(route));
  await _frames(tester, 3);
  app.notifications.tap(payloadFor(route));
  await _frames(tester, 3);
}

/// The dropped tap: the message once, no dialog, nothing pushed.
void _expectDropped(WidgetTester tester) {
  expect(_message, findsOneWidget);
  expect(find.byType(SnackBar), findsOneWidget, reason: 'once');
  expect(find.byType(AlertDialog), findsNothing);
  expect(_logForm, findsOneWidget, reason: 'nothing pushed');
  expect(find.text('Fence repair'), findsNothing);
  expect(appBarText('Agenda'), findsNothing);
  expect(appBarText('Creek Place'), findsNothing);
}

/// "Add photos", "Choose from gallery" with [names], the photos held in
/// preparation.
Future<void> _addHeldPhotos(
  WidgetTester tester,
  PhotoTestApp photos, [
  List<String> names = const ['held.jpg'],
]) async {
  photos.intake.hold = Completer<void>();
  await _addPhotos(tester, photos, names);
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

/// "Add receipt photo", "Choose from gallery".
Future<void> _addReceipt(WidgetTester tester, PhotoTestApp photos) async {
  photos.galleryGives(['till slip.jpg']);
  final button = find.widgetWithText(OutlinedButton, 'Add receipt photo');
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

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

/// Back, then "Discard" in the question that shows ([title]).
Future<void> _backAndDiscard(WidgetTester tester, String title) async {
  await tester.pageBack();
  await _frames(tester, 5);
  expect(_inDialog(title), findsOneWidget);
  await tester.tap(_inDialog('Discard'));
}

/// Pumps [photos]' app with [attachments] for receipts and files.
Future<void> _pumpWith(
  WidgetTester tester,
  PhotoTestApp photos,
  _HeldAttachments attachments,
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

void main() {
  group('S04-47 AC1: a pushed route while the entry form\'s Save waits', () {
    testWidgets('S04-47 AC1: a practice chore\'s reminder (/log/new) while '
        'Save waits for the position, the form changed: "Saving…" shows '
        'once, no dialog, nothing pushed, the current property stays; '
        'then the entry is saved once with the tapped values and the form '
        'closes to Home', (tester) async {
      final (app, home, creek, fence, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);

      await _tapTwice(tester, app, _choreRoute(creek, fence));
      _expectDropped(tester);
      expect(await _current(app), home.id);
      expect(notesText(tester), 'Burned the east unit');

      location.answers.single.complete(_fix);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final entries = await storedEntries(app);
      expect(entries, hasLength(1));
      expect(entries.single.notes, 'Burned the east unit');
      expect(entries.single.propertyId, home.id);
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(find.text('Fence repair'), findsNothing);
      expect(await _current(app), home.id);
    });

    testWidgets('S04-47 AC1: an Agenda reminder (/schedule) while Save of an '
        'unchanged form from Home\'s overdue row waits: the tap is dropped '
        'with "Saving…"; when the entry is saved the form closes and Home '
        'shows "Entry saved"', (tester) async {
      useTallScreen(tester);
      final (app, home, creek, _, location) = await _ranches();
      await app.pump(tester);
      final water = (await app.plans.getSavedPractices(home.id))
          .firstWhere((p) => p.description == 'Water source checks');
      await tester.ensureVisible(_homeRow(water));
      await tester.pumpAndSettle();
      await tester.tap(_homeRow(water));
      await tester.pumpAndSettle();
      expect(_logForm, findsOneWidget);
      expect(guardsOf(tester).count, 0, reason: 'unchanged');

      await tester.tap(_save);
      await _frames(tester, 3);
      expect(guardsOf(tester).count, 1, reason: 'busy');
      await _tapTwice(tester, app, _agendaRoute(creek));
      _expectDropped(tester);
      expect(await _current(app), home.id);

      location.answers.single.complete(null);
      var sawSaved = false;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.text('Entry saved').evaluate().isNotEmpty) sawSaved = true;
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(sawSaved, isTrue, reason: 'Home shows "Entry saved"');
      expect(find.byType(EntryFormScreen), findsNothing);
      expect(appBarText('Agenda'), findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await storedEntries(app), hasLength(1));
    });

    testWidgets('S04-47 AC1 AC3: the report reminder (/properties/<id>) '
        'while Save waits is dropped; the save fails: "The entry couldn\'t '
        'be saved." shows and the form keeps its values; the same reminder '
        'tapped then is pushed over the form, and Back returns to it with '
        'its values', (tester) async {
      final (app, home, creek, _, location) = await _ranches();
      await app.pump(tester);
      await _refuseEntries(app.db);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);

      await _tapTwice(tester, app, _reportRoute(creek));
      _expectDropped(tester);
      expect(await _current(app), home.id);

      location.answers.single.complete(null);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(_notSaved), findsOneWidget);
      expect(_message, findsNothing);
      expect(_logForm, findsOneWidget);
      expect(notesText(tester), 'Burned the east unit');
      expect(await storedEntries(app), isEmpty);

      // After a save that failed, the form isn't busy: the push goes on,
      // with no question though the form has a change (S04-19 AC5).
      app.notifications.tap(payloadFor(_reportRoute(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(notesText(tester), 'Burned the east unit');
    });
  });

  group('S04-47 AC3: with no busy form, a pushed route opens at once', () {
    testWidgets('S04-47 AC3: a practice chore\'s reminder over a changed '
        'entry form whose Save isn\'t running opens its form at once, with '
        'no question; Back from it returns to the first form with its '
        'values', (tester) async {
      final (app, home, creek, fence, _) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Half done');
      expect(guardsOf(tester).count, 1, reason: 'changed');

      app.notifications.tap(payloadFor(_choreRoute(creek, fence)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_message, findsNothing);
      expect(find.text('Fence repair'), findsOneWidget);
      expect(_logForm, findsNWidgets(2));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Fence repair'), findsNothing);
      expect(find.byType(EntryFormScreen), findsOneWidget);
      expect(notesText(tester), 'Half done');
    });
  });

  group('S04-47 AC4: "Discard" with photos being prepared', () {
    testWidgets('S04-47 AC4: a new entry with a prepared photo and one being '
        'prepared: "Discard" closes the form at once; the prepared copy is '
        'deleted then, the other once it is ready; no entry, no photo row, '
        'no exception', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await typeNotes(tester, 'Filled both feeders');
      await _addPhotos(tester, photos, ['ready.jpg']);
      await _addHeldPhotos(tester, photos);

      await _backAndDiscard(tester, 'Discard 2 new photos?');
      await _frames(tester);
      expect(_logForm, findsNothing, reason: 'gone before the photo is ready');
      expect(find.byType(AlertDialog), findsNothing);
      expect(photos.intake.discarded.map((photo) => photo.fileName), [
        'ready.jpg',
      ]);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded.map((photo) => photo.fileName), [
        'ready.jpg',
        'held.jpg',
      ], reason: 'each copy discarded once');
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
    });

    testWidgets('S04-47 AC4: editing an entry, "Discard" with a photo being '
        'prepared closes the form at once; once the photo is ready its copy '
        'is discarded and the entry\'s row is unchanged', (tester) async {
      final (photos, property, _) = await ranch();
      final entry = await photos.entry(property.id);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.entry(entry.id));
      await tester.tap(find.byTooltip('Edit entry'));
      await tester.pumpAndSettle();
      expect(_editForm, findsOneWidget);
      await _addHeldPhotos(tester, photos);

      await _backAndDiscard(tester, 'Discard 1 new photo?');
      await _frames(tester);
      expect(_editForm, findsNothing, reason: 'gone before the photo is ready');
      expect(photos.intake.discarded, isEmpty);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded, hasLength(1));
      expect(await photos.rowsOfEntry(entry.id), isEmpty);
      final after = (await photos.db.select(photos.db.logEntries).get()).single;
      expect(after.updatedAt, entry.updatedAt);
      expect(after.description, entry.description);
    });

    testWidgets('S04-47 AC4: a photo whose preparation fails after '
        '"Discard" closed the form leaves nothing: no copy to discard, no '
        'entry, no photo row and no exception', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      photos.intake.next = (picked, target, origin) => PhotoIntakeResult(
        messages: ["${picked.single.name} couldn't be added."],
      );
      await _addHeldPhotos(tester, photos);

      await _backAndDiscard(tester, 'Discard 1 new photo?');
      await _frames(tester);
      expect(_logForm, findsNothing, reason: 'gone before it fails');

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded, isEmpty, reason: 'nothing was made');
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
    });

    testWidgets('S04-47 AC4: "Discard" in the question a tapped Home route '
        'asks goes Home at once, before the photo is ready; once it is, its '
        'copy is discarded once and nothing is saved', (tester) async {
      final (photos, _, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _addHeldPhotos(tester, photos);

      photos.app.notifications.tap(payloadFor('/home?propertyId=${creek.id}'));
      await _frames(tester, 5);
      expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
      await tester.tap(_inDialog('Discard'));
      await _frames(tester);
      expect(_logForm, findsNothing, reason: 'gone before the photo is ready');
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(photos.intake.discarded, isEmpty);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(photos.intake.discarded, hasLength(1));
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
    });

    testWidgets('S04-47 AC4: a photo that is ready between "Discard" and the '
        'form\'s close (the new file still being deleted) is discarded, not '
        'put back on the form', (tester) async {
      final (photos, _, key) = await ranch();
      final attachments = _HeldAttachments();
      await _pumpWith(tester, photos, attachments);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _attach(tester, photos, 'Feed store.pdf');
      await _addHeldPhotos(tester, photos);

      attachments.discardHold = Completer<void>();
      await _backAndDiscard(tester, 'Discard 1 new photo and 1 file?');
      await _frames(tester, 3);
      expect(attachments.discardCalls, 1, reason: 'the file is being deleted');
      expect(_logForm, findsOneWidget, reason: 'still closing');

      photos.intake.hold!.complete();
      await _frames(tester, 3);
      expect(photos.intake.discarded, hasLength(1), reason: 'discarded');
      expect(find.byType(PhotoThumbnail), findsNothing, reason: 'not added');

      attachments.discardHold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(photos.intake.discarded, hasLength(1), reason: 'once');
      expect(attachments.discarded.map((d) => d.fileName), ['Feed store.pdf']);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(await photos.db.select(photos.db.photos).get(), isEmpty);
    });

    testWidgets('S04-47 AC4: a receipt still being added when "Discard" '
        'closes the form is discarded when it is ready, as before', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      final attachments = _HeldAttachments();
      await _pumpWith(tester, photos, attachments);
      await pushTo(tester, AppRoutes.logPractice(key));
      await typeNotes(tester, 'Filled both feeders');
      await _addHeldPhotos(tester, photos);
      attachments.attachHold = Completer<void>();
      await _addReceipt(tester, photos);

      await _backAndDiscard(tester, 'Discard 1 new photo?');
      await _frames(tester);
      expect(_logForm, findsNothing);

      attachments.attachHold!.complete();
      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(attachments.discarded.map((d) => d.fileName), ['till slip.jpg']);
      expect(photos.intake.discarded, hasLength(1));
      expect(await photos.db.select(photos.db.documents).get(), isEmpty);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
    });

    testWidgets('S04-47 AC4: a receipt that is ready between "Discard" and '
        'the form\'s close is discarded, not put on the form', (tester) async {
      final (photos, _, key) = await ranch();
      final attachments = _HeldAttachments();
      await _pumpWith(tester, photos, attachments);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _attach(tester, photos, 'Feed store.pdf');
      attachments.attachHold = Completer<void>();
      await _addReceipt(tester, photos);

      attachments.discardHold = Completer<void>();
      await _backAndDiscard(tester, 'Discard 1 new file?');
      await _frames(tester, 3);
      expect(_logForm, findsOneWidget, reason: 'still closing');

      attachments.attachHold!.complete();
      await _frames(tester, 3);
      attachments.discardHold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(
        attachments.discarded.map((d) => d.fileName),
        unorderedEquals(['Feed store.pdf', 'till slip.jpg']),
      );
      expect(await photos.db.select(photos.db.documents).get(), isEmpty);
    });
  });
}

/// S08-10 (2026-12-21): [practice]'s row on Home's one list, flagged
/// "Overdue" (it was a row of "Overdue practices").
Finder _homeRow(PlannedPractice practice) =>
    find.byKey(ValueKey('practice-${practice.practiceKey}'));
