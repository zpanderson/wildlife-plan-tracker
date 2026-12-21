// S04-25: the entry form while Save waits for a photo being prepared or
// for the position (D31, D03-170). From the tap until the save ends,
// nothing on the form can be changed and Save shows that it works (AC1);
// Back and a tapped reminder's Home route show "Saving… The form closes
// when the entry is saved." and are dropped (AC2, AC3); the save then
// closes the form, or fails and gives the form back (AC4); the entry holds
// what was shown at the tap (AC5); and an unchanged form is registered
// with the guards while Save waits, so a reminder never loses its save
// (AC6, v0.4.0 observation 58).
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/widgets/entry_texts.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../core/app/notification_discard_test.dart'
    show guardsOf, homeOf, notesText, openLogForm, payloadFor, typeNotes;
import '../../support/discard_helpers.dart';
import '../../support/home_helpers.dart' show useTallScreen;
import '../../support/photo_widget_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch, tapButton;
import 'log_work_test.dart' show storedEntries;

/// AC2's and AC3's message, word for word.
const _savingMessage = 'Saving… The form closes when the entry is saved.';

Finder get _message => find.text(_savingMessage);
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

/// Frames without settling: a photo being prepared spins.
Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Types [text] into the field labeled [label], without settling (a
/// photo being prepared spins).
Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await _frames(tester, 5);
  await tester.enterText(field(label), text);
  await tester.pump();
}

String _text(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: field(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

/// Whether the text field labeled [label] has the keyboard's focus.
bool _focused(WidgetTester tester, String label) => tester
    .state<EditableTextState>(
      find.descendant(of: field(label), matching: find.byType(EditableText)),
    )
    .widget
    .focusNode
    .hasFocus;

/// "Add photos", "Choose from gallery", with the photo held in
/// preparation until the test completes `photos.intake.hold`.
Future<void> _addHeldPhoto(WidgetTester tester, PhotoTestApp photos) async {
  photos.intake.hold = Completer<void>();
  photos.galleryGives(['held.jpg']);
  final button = find.widgetWithText(OutlinedButton, 'Add photos');
  await tester.ensureVisible(button);
  await _frames(tester);
  await tester.tap(button);
  await _frames(tester);
  await tester.tap(find.text('Choose from gallery'));
  await _frames(tester);
}

/// A tap that the locked form may not take.
Future<void> _tryTap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder, warnIfMissed: false);
  await _frames(tester, 5);
}

Future<void> _refuseEntries(AppDatabase db) => db.customStatement(
  'CREATE TRIGGER s04_25_refuse BEFORE INSERT ON log_entries '
  "BEGIN SELECT RAISE(ABORT, 'refused'); END",
);

Future<List<LogEntry>> _entries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

/// Home Ranch (current, the schedule plan, "Water source checks" overdue)
/// and Creek Place, on 2026-12-10, with the position held.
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

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await _frames(tester);
}

Future<void> _appBarBack(WidgetTester tester) async {
  await tester.pageBack();
  await _frames(tester);
}

void main() {
  test('S04-25 AC2: the message is "Saving… The form closes when the entry '
      'is saved."', () {
    expect(EntryTexts.savingWait, _savingMessage);
  });

  group('S04-25 AC1 AC5: nothing on the form changes while Save waits', () {
    testWidgets('S04-25 AC1 AC5: while Save waits for a photo, the fields, '
        'the switch, the pickers, the menus and the buttons take no change '
        'and the keyboard is closed; Save shows "Saving photos…" and is '
        'disabled; the entry holds what was shown at the tap', (tester) async {
      useTallScreen(tester);
      final (photos, _, _) = await ranch();
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logUnplannedWork(Activity.habitatControl));
      await _type(tester, 'What was done', 'Cleared cedar');
      photos.app.picker.nextFiles = [pickedFile('Feed store.pdf')];
      await tapButton(tester, 'Attach files');
      await _addHeldPhoto(tester, photos);
      await _type(tester, 'Notes', 'North slope');
      expect(_focused(tester, 'Notes'), isTrue);
      final location = locationOf(tester);

      await tester.tap(_save);
      await _frames(tester, 3);
      // Save shows that it works, and can't be tapped again.
      expect(_savingPhotos, findsOneWidget);
      expect(tester.widget<FilledButton>(_savingPhotos).onPressed, isNull);
      // The keyboard's field has lost its focus, so typing reaches nothing.
      expect(_focused(tester, 'Notes'), isFalse);
      expect(tester.testTextInput.hasAnyClients, isFalse);

      await tester.enterText(field('Notes'), 'Typed while saving');
      await _frames(tester, 3);
      expect(_text(tester, 'Notes'), 'North slope');
      await _tryTap(tester, field('Hours worked'));
      expect(_focused(tester, 'Hours worked'), isFalse);
      await tester.enterText(field('Hours worked'), '6');
      await _frames(tester, 3);
      expect(_text(tester, 'Hours worked'), isEmpty);

      await _tryTap(tester, find.byKey(const ValueKey('date-range-toggle')));
      expect(
        find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
        isFalse,
      );
      await _tryTap(tester, field('Date'));
      expect(find.byType(DatePickerDialog), findsNothing);
      await _tryTap(tester, find.text(Activity.habitatControl.label));
      expect(find.text(Activity.erosionControl.label), findsNothing);
      await _tryTap(tester, find.text('Unit'));
      expect(find.text(PracticeUnit.acres.label), findsNothing);
      await _tryTap(tester, find.byKey(const ValueKey('location-on-map')));
      await _tryTap(tester, find.widgetWithText(OutlinedButton, 'Add photos'));
      expect(find.text('Choose from gallery'), findsNothing);
      await _tryTap(
        tester,
        find.widgetWithText(OutlinedButton, 'Attach files'),
      );
      await _tryTap(tester, find.byTooltip('File options'));
      expect(find.text('Letter or correspondence'), findsNothing);
      expect(locationOf(tester), location, reason: 'nothing was opened');
      expect(find.byType(AlertDialog), findsNothing);
      expect(_savingPhotos, findsOneWidget);

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      final entry = (await _entries(photos)).single;
      expect(entry.description, 'Cleared cedar');
      expect(entry.notes, 'North slope');
      expect(entry.activity, Activity.habitatControl);
      expect(entry.hours, isNull);
      expect(entry.unit, isNull);
      expect(entry.endDate, entry.startDate);
      expect(await photos.rowsOfEntry(entry.id), hasLength(1));
      final documents = await photos.db.select(photos.db.documents).get();
      expect(documents.single.logEntryId, entry.id);
    });

    testWidgets('S04-25 AC1 AC5: while Save waits for the position, Save '
        'shows "Finding your position…" and is disabled, the form still '
        'scrolls, and nothing typed or tapped is taken; the entry holds the '
        'notes shown at the tap and the fix', (tester) async {
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_finding, findsOneWidget);
      expect(tester.widget<FilledButton>(_finding).onPressed, isNull);

      final scrollable = find
          .descendant(of: _logForm, matching: find.byType(Scrollable))
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      final before = position.pixels;
      await tester.drag(scrollable, const Offset(0, 300));
      await _frames(tester, 5);
      expect(position.pixels, isNot(before), reason: 'the form scrolls');

      await tester.enterText(field('Notes'), 'Changed while waiting');
      await _frames(tester, 3);
      expect(notesText(tester), 'Burned the east unit');
      await tester.ensureVisible(
        find.byKey(const ValueKey('date-range-toggle')),
      );
      await _frames(tester, 3);
      await _tryTap(tester, find.byKey(const ValueKey('date-range-toggle')));
      expect(
        find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
        isFalse,
      );

      location.answers.single.complete(_fix);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      final entry = (await storedEntries(app)).single;
      expect(entry.notes, 'Burned the east unit');
      expect(entry.endDate, entry.startDate);
      expect(entry.loggedLatitude, _fix.latitude);
    });
  });

  group('S04-25 AC2: Back while Save waits', () {
    for (final (name, back) in [
      ("the app bar's back", _appBarBack),
      ('system back', _systemBack),
    ]) {
      testWidgets('S04-25 AC2: $name on a changed form shows "Saving… The '
          'form closes when the entry is saved."; no dialog, the form '
          'stays; a second press doesn\'t queue it; the save then closes '
          'the form once and the message goes', (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _type(tester, 'Notes', 'Filled both feeders');
        await _addHeldPhoto(tester, photos);
        await tester.tap(_save);
        await _frames(tester, 3);
        expect(_savingPhotos, findsOneWidget);

        await back(tester);
        expect(_message, findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsOneWidget);
        await back(tester);
        expect(_message, findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);

        photos.intake.hold!.complete();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing);
        expect(_message, findsNothing);
        expect(
          find.widgetWithText(FloatingActionButton, 'Log work'),
          findsOneWidget,
          reason: 'closed once: Home is under it',
        );
        final entry = (await _entries(photos)).single;
        expect(entry.notes, 'Filled both feeders');
        expect(await photos.rowsOfEntry(entry.id), hasLength(1));
        expect(photos.intake.discarded, isEmpty);
      });
    }
  });

  group('S04-25 AC3: a reminder\'s Home route while Save waits', () {
    testWidgets('S04-25 AC3: the message shows, no dialog, and the tap is '
        'dropped: the form stays and the current property doesn\'t change; '
        'after the save, Home still shows the chore, and the reminder '
        'tapped again opens B', (tester) async {
      useTallScreen(tester);
      final (app, home, creek, location) = await _ranches();
      await app.pump(tester);
      final water = (await app.plans.getSavedPractices(home.id))
          .firstWhere((p) => p.description == 'Water source checks');
      expect(_homeRow(water), findsOneWidget);
      expect(
        find.descendant(of: _homeRow(water), matching: find.text('Overdue')),
        findsOneWidget,
      );
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_finding, findsOneWidget);

      app.notifications.tap(payloadFor(homeOf(creek)));
      await _frames(tester);
      expect(_message, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(locationOf(tester), contains('/log/new'));
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);

      location.answers.single.complete(null);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
      expect(_homeRow(water), findsOneWidget, reason: 'the chore shows');
      expect((await storedEntries(app)).single.notes, 'Burned the east unit');

      app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(find.text('Fence repair'), findsWidgets);
    });
  });

  group('S04-25 AC4: the save ending', () {
    testWidgets('S04-25 AC4: a failed save after the wait gives the form '
        'back with its values and "The entry couldn\'t be saved." at once '
        '(the "Saving…" message goes); the fields change again, and Back '
        'asks "Discard changes?"', (tester) async {
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await _refuseEntries(app.db);
      await openLogForm(tester, app, home);
      await typeNotes(tester, 'Burned the east unit');
      await tester.tap(_save);
      await _frames(tester, 3);
      await _appBarBack(tester);
      expect(_message, findsOneWidget);

      location.answers.single.complete(_fix);
      await _frames(tester, 10);
      expect(find.text(_notSaved), findsOneWidget);
      expect(_message, findsNothing);
      expect(tester.widget<FilledButton>(_save).onPressed, isNotNull);
      expect(notesText(tester), 'Burned the east unit');
      expect(guardsOf(tester).count, 1, reason: 'it has a change');

      await typeNotes(tester, 'Burned the east unit, then mopped up');
      expect(notesText(tester), 'Burned the east unit, then mopped up');
      await tester.ensureVisible(
        find.byKey(const ValueKey('date-range-toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('date-range-toggle')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('date-End date')).evaluate().isNotEmpty,
        isTrue,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      expect(_message, findsNothing);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(_logForm, findsOneWidget);
      expect(notesText(tester), 'Burned the east unit, then mopped up');
      expect(await storedEntries(app), isEmpty);
    });
  });

  group('S04-25 AC6: an unchanged new entry whose Save waits', () {
    testWidgets('S04-25 AC6: registered from the tap until the save ends; '
        'a Home tap for B shows the message with no dialog and is dropped, '
        'Back shows it too; the entry is saved once with the fix and the '
        'form closes', (tester) async {
      final (app, home, creek, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      expect(guardsOf(tester).count, 0, reason: 'unchanged');

      await tester.tap(_save);
      await _frames(tester, 3);
      expect(_finding, findsOneWidget);
      expect(guardsOf(tester).count, 1, reason: 'Save waits');

      app.notifications.tap(payloadFor(homeOf(creek)));
      await _frames(tester);
      expect(_message, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(appBarText('Creek Place'), findsNothing);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);

      await _systemBack(tester);
      expect(_message, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(guardsOf(tester).count, 1);

      location.answers.single.complete(_fix);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
      final entry = (await storedEntries(app)).single;
      expect(entry.loggedLatitude, _fix.latitude);
      expect(guardsOf(tester).count, 0);
    });

    testWidgets('S04-25 AC6 AC4: after a save that fails, the unchanged '
        'form is no longer registered: Back closes it at once and a Home '
        'tap goes on', (tester) async {
      final (app, home, creek, location) = await _ranches();
      await app.pump(tester);
      await _refuseEntries(app.db);
      await openLogForm(tester, app, home);
      await tester.tap(_save);
      await _frames(tester, 3);
      expect(guardsOf(tester).count, 1);

      location.answers.single.complete(null);
      await _frames(tester, 10);
      expect(find.text(_notSaved), findsOneWidget);
      expect(guardsOf(tester).count, 0);

      // Changed again: registered again, only while changed.
      await typeNotes(tester, 'x');
      expect(guardsOf(tester).count, 1);
      await typeNotes(tester, '');
      expect(guardsOf(tester).count, 0);

      app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await storedEntries(app), isEmpty);
    });

    testWidgets('S04-25 AC6 AC4: after a save that fails, the unchanged '
        'form\'s Back closes it at once with no dialog', (tester) async {
      final (app, home, _, location) = await _ranches();
      await app.pump(tester);
      await _refuseEntries(app.db);
      await openLogForm(tester, app, home);
      await tester.tap(_save);
      await _frames(tester, 3);
      location.answers.single.complete(null);
      await _frames(tester, 10);
      expect(find.text(_notSaved), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      expect(await storedEntries(app), isEmpty);
    });

    // Added on 2026-12-05 by S05-19 (D42): it replaces QA's "QA S04-25 AC6
    // (observation 85, as built): a Home tap that comes after the Save tap
    // but before the next frame finds the unchanged form not yet
    // registered, so it replaces the form and the entry is never saved" in
    // `entry_form_save_waits_round22_qa_test.dart`. Registration follows
    // the session, which is busy from the tap, not from the next build.
    testWidgets('S04-25 AC6, S05-19 AC5 (observation 85): a Home tap after '
        'the Save tap, before the next frame, finds the form busy: it is '
        'dropped with the message, and the entry is saved', (tester) async {
      final (app, home, creek, location) = await _ranches();
      await app.pump(tester);
      await openLogForm(tester, app, home);
      await tester.tap(_save);
      expect(guardsOf(tester).count, 1, reason: 'busy from the tap');
      app.notifications.tap(payloadFor(homeOf(creek)));
      await _frames(tester);
      expect(_message, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      location.answers.single.complete(null);
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await storedEntries(app), hasLength(1));
    });
  });
}

/// S08-10 (2026-12-21): [practice]'s row on Home's one list, flagged
/// "Overdue" (it was a row of "Overdue practices").
Finder _homeRow(PlannedPractice practice) =>
    find.byKey(ValueKey('practice-${practice.practiceKey}'));
