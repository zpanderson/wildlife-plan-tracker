// QA round 22 (2026-12-05): S04-25 "The entry form while Save waits".
// Probes beyond the developer's tests: a photo finishing during the
// position wait (AC5), the lock against taps on a prepared photo and
// "Add receipt photo", a hardware keyboard and the Tab key, and screen
// readers (AC1); the message shown again once it has gone (AC2); "Entry
// saved" on Home after the message (AC2, AC4); the registration dropped in
// the frame the save fails (AC6); and, as built, a reminder that pushes a
// route while Save waits, and input that reaches the focused field before
// the first frame after the tap.
// Changed on 2026-12-05 for S04-47: the observation 84 and 86 tests now
// expect the reminder dropped and the form closed at once after "Discard".
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
// 2026-12-21 (D08-1, L3): Log work's amount is labeled with what is
// counted ("Acres", "Head", "How many times"), not "Amount"; unplanned
// work, with its own unit, keeps "Amount".
import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/widgets/action_bar.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../core/app/notification_discard_test.dart'
    show guardsOf, notesText, openLogForm, payloadFor, typeNotes;
import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/photo_widget_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;
import 'log_work_test.dart' show storedEntries;

Finder get _message => find.text(EntryTexts.savingWait);
Finder get _logForm => find.byType(EntryFormScreen);
Finder get _save => find.widgetWithText(FilledButton, 'Save');
Finder get _savingPhotos =>
    find.widgetWithText(FilledButton, savingPhotosLabel);
Finder get _finding => find.widgetWithText(FilledButton, findingPositionLabel);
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

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

bool _focused(WidgetTester tester, String label) => tester
    .state<EditableTextState>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .widget
    .focusNode
    .hasFocus;

Future<void> _refuseEntries(AppDatabase db) => db.customStatement(
  'CREATE TRIGGER qa_round22_refuse BEFORE INSERT ON log_entries '
  "BEGIN SELECT RAISE(ABORT, 'refused'); END",
);

/// Home Ranch (current, the schedule plan, "Water source checks" overdue)
/// and Creek Place (Fence repair, year-round), on 2026-12-10, with the
/// position held.
Future<(TestApp, Property, Property, _HeldLocation)> _ranches() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  await app.addPlan(
    creek.id,
    practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
  );
  final location = _HeldLocation();
  app.entryLocation = location;
  return (app, home, creek, location);
}

/// "Add photos", "Choose from gallery", the photo held in preparation.
Future<void> _addHeldPhoto(WidgetTester tester, PhotoTestApp photos) async {
  photos.intake.hold = Completer<void>();
  photos.galleryGives(['held.jpg']);
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester, 5);
  await tester.tap(button);
  await _frames(tester, 5);
  await tester.tap(find.text('Choose from gallery'));
  await _frames(tester, 5);
}

/// The semantics data of the node holding [finder].
SemanticsData _semanticsOf(WidgetTester tester, Finder finder) =>
    tester.getSemantics(finder).getSemanticsData();

void main() {
  group('QA S04-25 AC1 AC5 (round 22): the lock', () {
    testWidgets('QA S04-25 AC5: a photo that finishes while Save still '
        'waits for the position is saved with the entry and the fix; the '
        'form stays locked between the two waits', (tester) async {
      useTallScreen(tester);
      final (photos, _, key) = await ranch();
      final location = _HeldLocation();
      photos.app.entryLocation = location;
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await typeNotes(tester, 'Filled both feeders');
      await _addHeldPhoto(tester, photos);

      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_savingPhotos, findsOneWidget);
      photos.intake.hold!.complete();
      await _frames(tester, 5);
      expect(_finding, findsOneWidget, reason: 'now waits for the position');
      expect(tester.widget<FilledButton>(_finding).onPressed, isNull);

      // Still locked: the prepared photo doesn't open, typing changes
      // nothing, "Add receipt photo" opens no sheet.
      final thumbnails = find.descendant(
        of: photoSection,
        matching: find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('photo-'),
        ),
      );
      expect(thumbnails, findsWidgets);
      final before = locationOf(tester);
      await tester.tap(thumbnails.first, warnIfMissed: false);
      await _frames(tester, 5);
      expect(locationOf(tester), before, reason: 'no viewer');
      await tester.enterText(field('Notes'), 'Changed');
      await _frames(tester, 3);
      expect(notesText(tester), 'Filled both feeders');
      final receipt = find.widgetWithText(OutlinedButton, 'Add receipt photo');
      await tester.ensureVisible(receipt);
      await _frames(tester, 3);
      await tester.tap(receipt, warnIfMissed: false);
      await _frames(tester, 5);
      expect(find.text('Take photo'), findsNothing);

      location.answers.single.complete(_fix);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      final entry = (await photos.db.select(photos.db.logEntries).get()).single;
      expect(entry.notes, 'Filled both feeders');
      expect(entry.loggedLatitude, _fix.latitude);
      expect(await photos.rowsOfEntry(entry.id), hasLength(1));
      expect(photos.intake.discarded, isEmpty);
    });

    testWidgets('QA S04-25 AC1: once locked, a hardware keyboard reaches no '
        'field: typed keys change nothing and Tab focuses no field', (
      tester,
    ) async {
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await typeANumber(tester);
      await typeNotes(tester, 'Burned the east unit');
      expect(_focused(tester, 'Notes'), isTrue);
      await tester.tap(_save);
      await tester.pump();
      expect(_focused(tester, 'Notes'), isFalse);

      for (final key in [
        LogicalKeyboardKey.keyA,
        LogicalKeyboardKey.backspace,
        LogicalKeyboardKey.enter,
      ]) {
        await tester.sendKeyEvent(key);
      }
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        for (final label in ['Acres', 'Hours worked', 'Cost', 'Notes']) {
          expect(_focused(tester, label), isFalse, reason: 'Tab #$i: $label');
        }
      }
      expect(notesText(tester), 'Burned the east unit');
      expect(tester.testTextInput.hasAnyClients, isFalse);

      location.answers.single.complete(null);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect((await storedEntries(app)).single.notes, 'Burned the east unit');
    });

    testWidgets('QA S04-25 AC1: for a screen reader, the locked fields and '
        'switch offer no action (a double tap does nothing), but are still '
        'read; Save reads "Finding your position…" and is disabled', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');

      final notes = find.descendant(
        of: field('Notes'),
        matching: find.byType(EditableText),
      );
      final dateRange = find.byKey(const ValueKey('date-range-toggle'));
      expect(
        _semanticsOf(tester, dateRange).hasAction(SemanticsAction.tap),
        isTrue,
      );
      expect(
        _semanticsOf(tester, notes).hasAction(SemanticsAction.tap),
        isTrue,
      );

      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_finding, findsOneWidget);
      final range = _semanticsOf(tester, dateRange);
      expect(range.hasAction(SemanticsAction.tap), isFalse);
      expect(
        range.label,
        contains('Took more than one day?'),
        reason: 'still read',
      );
      final notesNode = _semanticsOf(tester, notes);
      expect(notesNode.hasAction(SemanticsAction.tap), isFalse);
      expect(notesNode.hasAction(SemanticsAction.setText), isFalse);
      expect(notesNode.value, 'Burned the east unit', reason: 'still read');
      final save = _semanticsOf(tester, _finding);
      expect(save.label, findingPositionLabel);
      expect(save.flagsCollection.isEnabled, Tristate.isFalse);

      location.answers.single.complete(null);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      semantics.dispose();
    });
  });

  group('QA S04-25 AC2 AC4 (round 22): the message', () {
    testWidgets('QA S04-25 AC2: Back after the message has gone (4 s) '
        'shows it again, once; the save still closes the form once', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _addHeldPhoto(tester, photos);
      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_savingPhotos, findsOneWidget);

      await tester.pageBack();
      await _frames(tester, 3);
      expect(_message, findsOneWidget);
      // The snack bar's 4 s and its animations.
      await _frames(tester, 60);
      expect(_message, findsNothing);
      expect(_logForm, findsOneWidget);

      await tester.pageBack();
      await _frames(tester, 3);
      expect(_message, findsOneWidget);
      await tester.binding.handlePopRoute();
      await _frames(tester, 3);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(_message, findsNothing);
      expect(await photos.db.select(photos.db.logEntries).get(), hasLength(1));
    });

    testWidgets('QA S04-25 AC2 AC4: from Home\'s overdue row, Back while '
        'Save waits shows the message; when the entry is saved the form '
        'closes, the message goes and Home shows "Entry saved"', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      final water = (await app.plans.getSavedPractices(home.id))
          .firstWhere((p) => p.description == 'Water source checks');
      await tester.ensureVisible(_homeRow(water));
      await tester.pumpAndSettle();
      await tester.tap(_homeRow(water));
      await tester.pumpAndSettle();
      expect(_logForm, findsOneWidget);

      await tester.tap(_save);
      await _frames(tester, 3);
      await tester.binding.handlePopRoute();
      await _frames(tester, 3);
      expect(_message, findsOneWidget);

      location.answers.single.complete(_fix);
      // Frame by frame: the message never comes back on Home.
      var sawSaved = false;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (_logForm.evaluate().isEmpty) {
          expect(_message.evaluate().length <= 1, isTrue);
        }
        if (find.text('Entry saved').evaluate().isNotEmpty) sawSaved = true;
      }
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(sawSaved, isTrue, reason: '"Entry saved" shows on Home');
      expect(_message, findsNothing);
      expect((await storedEntries(app)).single.loggedLatitude, _fix.latitude);
    });

    testWidgets('QA S04-25 AC6 AC4: in the very frame the save fails, the '
        'unchanged form is unregistered, unlocked, and "The entry couldn\'t '
        'be saved." is the snack bar on screen', (tester) async {
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await _refuseEntries(app.db);
      await openLogForm(tester, app, home);
      await tester.tap(_save);
      await _frames(tester, 3);
      await tester.pageBack();
      await _frames(tester, 3);
      expect(_message, findsOneWidget);
      expect(guardsOf(tester).count, 1);

      location.answers.single.complete(null);
      var frames = 0;
      while (tester
              // 2026-12-21 (S08-2, L1): Save moved from the app bar to the
              // bottom action bar.
              .widget<FilledButton>(
                find.descendant(
                  of: find.byType(BottomActionBar),
                  matching: find.byType(FilledButton),
                ),
              )
              .onPressed ==
          null) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(++frames, lessThan(100));
      }
      expect(guardsOf(tester).count, 0, reason: 'same frame as Save back');
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(_notSaved), findsOneWidget);
      expect(_message, findsNothing);
      await typeNotes(tester, 'Typed after the failure');
      expect(notesText(tester), 'Typed after the failure');
      expect(guardsOf(tester).count, 1);
    });
  });

  group('QA S04-25 AC1 AC2 AC5 (round 22): a camera photo', () {
    testWidgets('QA S04-25 AC1 AC2 AC5: while Save waits for a camera '
        'photo ("Take photo"), Save reads "Saving photos…" and is disabled, '
        'typing and "Date range" change nothing, Back shows the message; '
        'the entry is saved with the tapped notes and the camera photo', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await typeNotes(tester, 'Filled both feeders');
      photos.intake.hold = Completer<void>();
      photos.cameraGives('IMG_0001.jpg');
      final button = find.widgetWithText(OutlinedButton, 'Add photos');
      await tester.ensureVisible(button);
      await _frames(tester, 5);
      await tester.tap(button);
      await _frames(tester, 5);
      await tester.tap(find.text('Take photo'));
      await _frames(tester, 5);

      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_savingPhotos, findsOneWidget);
      expect(tester.widget<FilledButton>(_savingPhotos).onPressed, isNull);
      await tester.enterText(field('Notes'), 'Changed');
      await _frames(tester, 3);
      expect(notesText(tester), 'Filled both feeders');
      await tester.ensureVisible(
        find.byKey(const ValueKey('date-range-toggle')),
      );
      await _frames(tester, 3);
      await tester.tap(
        find.byKey(const ValueKey('date-range-toggle')),
        warnIfMissed: false,
      );
      await _frames(tester, 3);
      expect(
        find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
        isFalse,
      );
      await tester.pageBack();
      await _frames(tester, 3);
      expect(_message, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      final entry = (await photos.db.select(photos.db.logEntries).get()).single;
      expect(entry.notes, 'Filled both feeders');
      final rows = await photos.rowsOfEntry(entry.id);
      expect(rows, hasLength(1));
      expect(rows.single.fileName, contains('IMG_0001'));
    });
  });

  group('QA S04-25 (round 22, as built): outside the criteria', () {
    testWidgets('QA S04-25 (observation 86, as built): after "Discard" while '
        'a photo is prepared, the form closes at once (S04-47 AC4), before '
        'the photo is ready; once it is, its copy is discarded and nothing '
        'is saved', (tester) async {
      final (photos, _, key) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await typeNotes(tester, 'Filled both feeders');
      await _addHeldPhoto(tester, photos);
      await tester.pageBack();
      await _frames(tester, 5);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Discard'),
        ),
      );
      // The dialog's and the route's closing animations.
      await _frames(tester);
      // Changed on 2026-12-05 for S04-47 AC4 (observation 86): the form
      // waited for the photo with no sign, Back showing nothing and the
      // fields taking typing that was then dropped. It now closes at once,
      // so there is no Back or typing left to check on it.
      expect(_logForm, findsNothing, reason: 'closed at once');
      expect(find.byType(AlertDialog), findsNothing);
      expect(_message, findsNothing);
      expect(photos.intake.discarded, isEmpty, reason: 'not ready yet');

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      expect(photos.intake.discarded, hasLength(1));
    });

    testWidgets('QA S04-25 (observation 84, as built): a practice chore\'s '
        'reminder (a pushed /log/new route) while Save waits is dropped '
        '(S04-47 AC1): "Saving…" shows, nothing is pushed; when the save '
        'ends, the saved form closes to Home', (tester) async {
      final (app, home, creek, location) = await _ranches();
      await app.pump(tester);
      final fence = (await app.plans.getSavedPractices(creek.id)).single;
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_finding, findsOneWidget);

      final route = Uri(
        path: '/log/new',
        queryParameters: {
          'propertyId': creek.id,
          'practiceKey': fence.practiceKey,
          'date': 'today',
        },
      ).toString();
      app.notifications.tap(payloadFor(route));
      await _frames(tester);
      // Changed on 2026-12-05 for S04-47 AC1 (observation 84): the tap
      // wasn't dropped, its form opened on top and the first save's pop
      // closed it, leaving the saved form open with Save disabled. It is
      // now dropped with the form's "Saving…" message.
      expect(find.byType(AlertDialog), findsNothing);
      expect(_message, findsOneWidget, reason: 'dropped, and says why');
      expect(
        find.byType(EntryFormScreen, skipOffstage: false),
        findsOneWidget,
        reason: 'nothing pushed',
      );
      expect(find.text('Fence repair'), findsNothing);

      location.answers.first.complete(null);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await storedEntries(app)).single.notes, 'Burned the east unit');
      expect(find.text('Fence repair'), findsNothing);
      expect(_logForm, findsNothing, reason: 'the saved form closed');
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(await storedEntries(app), hasLength(1));
    });

    testWidgets('QA S04-25 (observation 84, as built): the reminder\'s '
        'route is dropped while Save waits (S04-47 AC1), so no second form '
        'opens to type in and lose: one form is registered (busy), and '
        'none once the save has closed it', (tester) async {
      final (app, home, creek, location) = await _ranches();
      await app.pump(tester);
      final fence = (await app.plans.getSavedPractices(creek.id)).single;
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);

      final route = Uri(
        path: '/log/new',
        queryParameters: {
          'propertyId': creek.id,
          'practiceKey': fence.practiceKey,
          'date': 'today',
        },
      ).toString();
      app.notifications.tap(payloadFor(route));
      await _frames(tester);
      // Changed on 2026-12-05 for S04-47 AC1 (observation 84): the
      // reminder's form opened on top, took notes, and the first save's
      // pop closed it with them, unasked (D31). Nothing opens now.
      expect(find.text('Fence repair'), findsNothing);
      expect(_message, findsOneWidget);
      expect(guardsOf(tester).count, 1, reason: 'busy');

      location.answers.first.complete(null);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect((await storedEntries(app)).single.notes, 'Burned the east unit');
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Fence repair'), findsNothing);
      expect(_logForm, findsNothing);
      expect(guardsOf(tester).count, 0);
    });

    testWidgets('QA S04-25 AC1 AC5 (observation 85, as built): text that '
        'reaches the focused field after the Save tap but before the next '
        'frame is shown, though the entry is saved without it', (tester) async {
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned');
      expect(tester.testTextInput.hasAnyClients, isTrue);

      await tester.tap(_save);
      // No frame yet: the keyboard's connection is still open.
      tester.testTextInput.enterText('Burned the east unit');
      await tester.pump();
      expect(_focused(tester, 'Notes'), isFalse);
      expect(notesText(tester), 'Burned the east unit', reason: 'shown');

      location.answers.single.complete(null);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect((await storedEntries(app)).single.notes, 'Burned');
    });

    // Deleted on 2026-12-05 by S05-19 (D42, T3): "QA S04-25 AC6
    // (observation 85, as built): a Home tap that comes after the Save tap
    // but before the next frame finds the unchanged form not yet
    // registered, so it replaces the form and the entry is never saved".
    // Registration now follows the session, busy from the tap; the test
    // that pins it is in `entry_form_save_waits_test.dart`.
  });
}

/// S08-10 (2026-12-21): [practice]'s row on Home's one list, flagged
/// "Overdue" (it was a row of "Overdue practices").
Finder _homeRow(PlannedPractice practice) =>
    find.byKey(ValueKey('practice-${practice.practiceKey}'));
