// QA round 16, S04-19 (D31): "Discard changes?" on the entry form and a
// tapped reminder, beyond the developer's tests. An edit filled with every
// input opens unchanged, and each of its selections (a receipt's kind, a
// place, a photo's caption and report setting) is a change that putting
// back undoes; Save waiting while a reminder is tapped; two changed forms
// asked by one reminder; Back and a reminder sharing one dialog (D04-12);
// the cold start's Back; and what is pinned as built for QA round 16's
// observations 58 to 61.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/entry_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/document_kind.dart';
import 'package:wildlife_plan_tracker/core/domain/map/logged_site.dart';
import 'package:wildlife_plan_tracker/core/domain/photos/photo_messages.dart';
import 'package:wildlife_plan_tracker/core/domain/practice_unit.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_sheet.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/places_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf;
import '../../support/test_app.dart';
import '../map/draw_shapes_test.dart' show mapWithProperty;
import 'entry_documents_test.dart' show documentsOf, openMenu, ranch, receipt;
import 'log_work_qa_test.dart' show pickDay;

String _payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

String _homeOf(Property property) => '/home?propertyId=${property.id}';

Finder get _logForm => find.byType(EntryFormScreen);
Finder get _editForm => find.byType(EditEntryScreen);

FormGuards _guards(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

String _text(WidgetTester tester, String label) => tester
    .widget<TextField>(
      find.descendant(of: field(label), matching: find.byType(TextField)),
    )
    .controller!
    .text;

Future<void> _type(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.pumpAndSettle();
  await tester.enterText(field(label), text);
  await tester.pump();
}

Finder _inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> _frames(WidgetTester tester, [int count = 10]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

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

Future<List<LogEntry>> _entries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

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

/// An unplanned entry with every input filled: two dates (a range), an
/// amount in acres, hours, cost, "Performed by", notes, a linked feeder, a
/// captioned photo left out of the report, and a letter.
Future<({LogEntry entry, String feederId, String photoId, String letterId})>
_filledEdit(PhotoTestApp photos, Property property) async {
  final entry = await photos.app.entries.add(
    EntryFields(
      propertyId: property.id,
      activity: Activity.habitatControl,
      startDate: DateTime.utc(2026, 3, 10),
      endDate: DateTime.utc(2026, 3, 14),
      amount: 12.5,
      unit: PracticeUnit.acres,
      description: 'Cleared cedar on the north slope',
      hours: 6,
      costCents: 12000,
      performedBy: 'Ana Ruiz',
      notes: 'Two passes with the skid steer',
    ),
  );
  final feeder = await photos.map.feeder(
    property.id,
    'Feeder 4',
    at: gp(30.002, -97.998),
  );
  await EntryFeatureRepository(
    photos.db,
    clock: photos.app.clock,
    currentUserId: () async => 'local:test-user',
  ).setFeatures(entry.id, [feeder.id]);
  final [photo] = await photos.onEntry(property.id, entry.id, [
    preparedPhoto(property.id, name: 'slope.jpg'),
  ]);
  await photos.photos.setCaption(photo.id, 'North slope after');
  await photos.photos.setIncludeInReport(photo.id, false);
  final [letter] = await documentsOf(photos).addAttached(
    [receipt(property.id, name: 'NRCS letter.pdf', kind: DocumentKind.letter)],
    propertyId: property.id,
    entryId: entry.id,
  );
  return (
    entry: entry,
    feederId: feeder.id,
    photoId: photo.id,
    letterId: letter.id,
  );
}

Future<void> _pickKind(
  WidgetTester tester,
  String documentId,
  String label,
) async {
  await openMenu(tester, documentId);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

Future<void> _togglePlace(WidgetTester tester, String featureId) async {
  final locationField = find.byKey(const ValueKey('location-on-map'));
  await tester.ensureVisible(locationField);
  await tester.pumpAndSettle();
  await tester.tap(locationField);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('picker-feature-$featureId')));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, 'Done'));
  await tester.pumpAndSettle();
}

Future<void> _openViewer(WidgetTester tester, String photoId) async {
  final thumb = thumbnail(photoId);
  await tester.ensureVisible(thumb);
  await tester.pumpAndSettle();
  await tester.tap(thumb);
  await tester.pumpAndSettle();
}

Future<void> _setCaption(WidgetTester tester, String caption) async {
  await tester.tap(find.byTooltip(editCaptionLabel));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    ),
    caption,
  );
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, captionSave),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _toggleInclude(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('viewer-include')));
  await tester.pumpAndSettle();
}

void main() {
  group('QA S04-19 AC1 AC3: the edit\'s snapshot and _inputs()', () {
    testWidgets('QA S04-19 AC3: an unplanned edit filled with every input '
        '(a range, unit, amount, hours, cost, "Performed by", notes, a '
        'place, a captioned photo left out of the report, a letter) opens '
        'unchanged: nothing is registered and Back closes it at once', (
      tester,
    ) async {
      final (photos, property, _) = await ranch();
      final filled = await _filledEdit(photos, property);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(filled.entry.id));
      expect(appBarText('Edit entry'), findsOneWidget);
      expect(
        _text(tester, 'What was done'),
        'Cleared cedar on the north slope',
      );
      expect(_text(tester, 'Notes'), 'Two passes with the skid steer');
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(find.text('NRCS letter.pdf'), findsOneWidget);
      expect(find.text('Feeder 4'), findsWidgets);
      await _frames(tester);
      expect(_guards(tester).hasChanges, isFalse);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_editForm, findsNothing);
    });

    testWidgets('QA S04-19 AC1 AC3: a receipt\'s kind, a place, a photo\'s '
        'caption and its report setting are each a change; putting each '
        'back is none, and Back then closes with no dialog and writes '
        'nothing', (tester) async {
      final (photos, property, _) = await ranch();
      final filled = await _filledEdit(photos, property);
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.editEntry(filled.entry.id));
      final before = (await _entries(photos)).single;

      // The letter's kind.
      await _pickKind(tester, filled.letterId, 'Other');
      expect(_guards(tester).hasChanges, isTrue, reason: 'kind changed');
      await _pickKind(tester, filled.letterId, 'Letter or correspondence');
      expect(_guards(tester).hasChanges, isFalse, reason: 'kind back');

      // The linked place.
      await _togglePlace(tester, filled.feederId);
      expect(_guards(tester).hasChanges, isTrue, reason: 'place removed');
      await _togglePlace(tester, filled.feederId);
      expect(_guards(tester).hasChanges, isFalse, reason: 'place back');

      // The photo's caption and report setting, in the viewer over the form.
      await _openViewer(tester, filled.photoId);
      await _setCaption(tester, 'Something else');
      await _toggleInclude(tester);
      expect(_guards(tester).hasChanges, isTrue, reason: 'photo edited');
      await _setCaption(tester, 'North slope after');
      expect(_guards(tester).hasChanges, isTrue, reason: 'report still on');
      await _toggleInclude(tester);
      expect(_guards(tester).hasChanges, isFalse, reason: 'photo back');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(_editForm, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_editForm, findsNothing);
      final after = (await _entries(photos)).single;
      expect(after.updatedAt, before.updatedAt);
      final [photo] = await photos.rowsOfEntry(filled.entry.id);
      expect(photo.caption, 'North slope after');
      expect(photo.includeInReport, isFalse);
    });

    // Changed by the developer on 2026-12-04 with the fix for observation
    // 59: `_inputs()` lists the end date only while "Date range" is on,
    // since a hidden end date isn't saved. It pinned "Back asks" as built.
    testWidgets(
      'QA S04-19 AC1 (round 16 observation 59, fixed): "Date range" on, '
      'another end date, then "Date range" off shows the form as it '
      'opened, and the hidden end date is no change, so Back closes it',
      (tester) async {
        final (photos, _, key) = await ranch();
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        final range = find.byKey(const ValueKey('date-range-toggle'));
        await tapVisible(tester, range);
        await pickDay(tester, 'End date', 27);
        expect(_guards(tester).hasChanges, isTrue);
        await tapVisible(tester, range);
        expect(find.byKey(const ValueKey('date-End date')), findsNothing);
        expect(_guards(tester).hasChanges, isFalse);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsNothing);
        expect(await _entries(photos), isEmpty);
      },
    );
  });

  group('QA S04-19 AC5: a reminder tapped while Save waits', () {
    testWidgets('QA S04-19 AC5 (the developer\'s reading; S04-25 AC3): Save '
        'waiting for a photo on a changed form drops a Home tap with no '
        'dialog and shows "Saving…"; the '
        'save then finishes, the form closes to the screen under it, and '
        'the current property stays', (tester) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _type(tester, 'Notes', 'Filled both feeders');
      await _addHeldPhoto(tester, photos);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await _frames(tester, 3);
      expect(
        find.widgetWithText(FilledButton, savingPhotosLabel),
        findsWidgets,
      );

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await _frames(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      // Added on 2026-12-05 for S04-25 AC3: the tap is no longer dropped
      // silently.
      expect(
        find.text('Saving… The form closes when the entry is saved.'),
        findsOneWidget,
      );

      photos.intake.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      final saved = (await _entries(photos)).single;
      expect(saved.notes, 'Filled both feeders');
      expect(await photos.rowsOfEntry(saved.id), hasLength(1));
      expect(photos.intake.discarded, isEmpty);
      expect(
        await photos.app.settings.getValue(SettingKeys.lastPropertyId),
        home.id,
      );
      expect(_guards(tester).hasChanges, isFalse);
    });

    // Changed on 2026-12-05 for S04-25 AC6 (v0.4.0 observation 58): this
    // test pinned, as built, the lost save (the unchanged form wasn't
    // registered, so the Home tap replaced it and nothing was saved). The
    // form is now registered while Save waits, changed or not: the tap is
    // dropped with "Saving…", and the save goes on.
    testWidgets(
      'QA S04-19 AC5 (round 16 observation 58; S04-25 AC6): Save waiting '
      'for the position on an UNCHANGED new form is registered, so a Home '
      'tap shows "Saving… The form closes when the entry is saved." with '
      'no dialog and is dropped; after the 5 s the entry is saved once, '
      'without the late fix, and the form closes',
      (tester) async {
        final (photos, home, key) = await ranch();
        final creek = await photos.app.addProperty('Creek Place');
        final location = _HeldLocation();
        photos.app.entryLocation = location;
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        expect(_guards(tester).hasChanges, isFalse);
        await tester.tap(find.widgetWithText(FilledButton, 'Save'));
        await _frames(tester, 3);
        expect(
          find.widgetWithText(FilledButton, findingPositionLabel),
          findsOneWidget,
        );
        expect(_guards(tester).count, 1);

        photos.app.notifications.tap(_payload(_homeOf(creek)));
        await _frames(tester);
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          find.text('Saving… The form closes when the entry is saved.'),
          findsOneWidget,
        );
        expect(_logForm, findsOneWidget);
        expect(appBarText('Creek Place'), findsNothing);
        // Past Save's 5 s wait, and the fix answering late: saved once,
        // without it.
        await _frames(tester, 60);
        location.answers.single.complete(
          LoggedFix.tryCreate(30.0051234, -97.9951234, 8),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(_logForm, findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        final saved = (await _entries(photos)).single;
        expect(saved.loggedLatitude, isNull);
        expect(
          await photos.app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
        );
        expect(_guards(tester).hasChanges, isFalse);
      },
    );
  });

  group('QA S04-19 AC5: the registry with real forms', () {
    testWidgets('QA S04-19 AC5: two changed forms (a chore\'s form pushed '
        'over another): the top one is asked first; one "Keep editing" '
        'keeps both with their values and files; "Discard" from both then '
        'deletes the files and goes to Home with B', (tester) async {
      final (photos, _, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      final (_, [fence]) = await photos.app.addPlan(
        creek.id,
        startYear: 2025,
        practices: [practiceFields('Fence repair', Activity.habitatControl)],
      );
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _type(tester, 'Notes', 'First form');

      // A chore's reminder pushes its form over the first (S03-5 AC8).
      photos.app.notifications.tap(
        _payload(
          AppRoutes.logPractice(
            fence.practiceKey,
            propertyId: creek.id,
            dateToday: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fence repair'), findsWidgets);
      await _type(tester, 'Notes', 'Second form');
      photos.galleryGives(['fence.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(_guards(tester).count, 2);
      final current = await photos.app.settings.getValue(
        SettingKeys.lastPropertyId,
      );

      // A custom chore's Home route: the top form asks first.
      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(photos.intake.discarded, isEmpty);
      expect(find.text('Fence repair'), findsWidgets);
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(_text(tester, 'Notes'), 'Second form');
      expect(_guards(tester).count, 2);
      expect(
        await photos.app.settings.getValue(SettingKeys.lastPropertyId),
        current,
      );
      expect(await _entries(photos), isEmpty);

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(_inDialog('Discard 1 new photo?'), findsOneWidget);
      await tester.tap(dialogButton('Discard'));
      await tester.pumpAndSettle();
      expect(photos.intake.discarded, isEmpty, reason: 'not before both');
      await discardChanges(tester);
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(photos.intake.discarded, hasLength(1));
      expect(await _entries(photos), isEmpty);
      expect(_guards(tester).hasChanges, isFalse);
    });

    testWidgets(
      'QA S04-19 AC5 D04-12: Back\'s "Discard 1 new photo?" then a Home tap '
      'share one dialog; "Discard" deletes the files once and goes to Home '
      'with B',
      (tester) async {
        final (photos, _, key) = await ranch();
        final creek = await photos.app.addProperty('Creek Place');
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        photos.galleryGives(['b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(_inDialog('Discard 1 new photo?'), findsOneWidget);

        photos.app.notifications.tap(_payload(_homeOf(creek)));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(
          await photos.app.settings.getValue(SettingKeys.lastPropertyId),
          creek.id,
        );
        expect(photos.intake.discarded, hasLength(1));
        expect(await _entries(photos), isEmpty);
      },
    );

    // Changed by the developer on 2026-12-04 with the fix for D04-12: these
    // pinned the defect ("the form pops to the screen under it and the tap
    // is lost: Home shows A, A stays current"). With the fix, the reminder's
    // navigation wins: B's Home with B current.
    for (final photo in [true, false]) {
      testWidgets('QA S04-19 AC5 D04-12 (fixed): Back\'s '
          '${photo ? '"Discard 1 new photo?"' : '"Discard changes?"'} then a '
          'Home tap share one dialog; after "Discard" Home shows B and B is '
          'current; the files are deleted once and nothing is saved', (
        tester,
      ) async {
        final (photos, home, key) = await ranch();
        final creek = await photos.app.addProperty('Creek Place');
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _type(tester, 'Notes', 'Half done');
        if (photo) {
          photos.galleryGives(['b.jpg']);
          await addPhotosVia(tester, 'Choose from gallery');
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);

        photos.app.notifications.tap(_payload(_homeOf(creek)));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsNothing);
        expect(locationOf(tester), AppRoutes.home);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(appBarText('Home Ranch'), findsNothing);
        expect(
          await photos.app.settings.getValue(SettingKeys.lastPropertyId),
          creek.id,
        );
        expect(photos.intake.discarded, hasLength(photo ? 1 : 0));
        expect(await _entries(photos), isEmpty);
        expect(_guards(tester).hasChanges, isFalse);
      });
    }

    testWidgets('QA S04-19 AC5 AC6: a Home tap while the changed form\'s '
        'date picker is open asks over it; "Discard" closes the picker and '
        'goes to Home with B; "Keep editing" leaves the picker open', (
      tester,
    ) async {
      final (photos, _, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _type(tester, 'Notes', 'Half done');
      await tapVisible(tester, find.byKey(const ValueKey('date-Date')));
      expect(find.byType(DatePickerDialog), findsOneWidget);

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      expect(_logForm, findsOneWidget);

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsNothing);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
    });
  });

  group('QA S04-19 AC3: a cold start\'s form', () {
    testWidgets('QA S04-19 AC3: a form a launch payload opened (pushed over '
        'Home): unchanged, Back goes to Home; changed, Back asks, "Keep '
        'editing" stays, "Discard" goes to Home and saves nothing', (
      tester,
    ) async {
      final (photos, _, _) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      final (_, [fence]) = await photos.app.addPlan(
        creek.id,
        startYear: 2025,
        practices: [practiceFields('Fence repair', Activity.habitatControl)],
      );
      final chore = _payload(
        AppRoutes.logPractice(
          fence.practiceKey,
          propertyId: creek.id,
          dateToday: true,
        ),
      );
      photos.app.notifications.launch = chore;
      await photos.pump(tester);
      expect(_logForm, findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      // The chore's property was made current when its form opened.
      expect(appBarText('Creek Place'), findsOneWidget);

      photos.app.notifications.tap(chore);
      await tester.pumpAndSettle();
      await typeANumber(tester);
      await _type(tester, 'Acres', '3');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton('Keep editing'));
      await tester.pumpAndSettle();
      expect(_text(tester, 'Acres'), '3');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await discardChanges(tester);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await _entries(photos), isEmpty);
      expect(
        await photos.app.settings.getValue(SettingKeys.lastPropertyId),
        creek.id,
      );
    });

    testWidgets(
      'QA S04-19 AC3 (round 16 observation 60, as built): a form opened '
      'with go, alone on the stack: changed, Back asks and "Discard" goes '
      'to Home for the form\'s property; unchanged, system back leaves '
      'the app (SystemNavigator.pop), as before S04-19',
      (tester) async {
        final (photos, _, key) = await ranch();
        final popped = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'SystemNavigator.pop') popped.add(call.method);
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            null,
          ),
        );
        await photos.pump(tester);
        await goTo(tester, AppRoutes.logPractice(key));
        expect(_logForm, findsOneWidget);
        expect(find.byType(BackButton), findsNothing);
        await _type(tester, 'Notes', 'x');
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await discardChanges(tester);
        expect(_logForm, findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(popped, isEmpty);

        await goTo(tester, AppRoutes.logPractice(key));
        expect(_logForm, findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(popped, ['SystemNavigator.pop']);
      },
    );
  });

  group('QA S04-19 AC6: sheets on the Map branch\'s own navigator', () {
    /// "Rocking R" on the Map tab with Feeder 4's sheet open, and "Creek
    /// Place".
    Future<(FeatureTestApp, Property, Property)> feederSheet(
      WidgetTester tester,
    ) async {
      late Property rocking;
      late Property creek;
      late String feederId;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          rocking = property;
          creek = await map.app.addProperty('Creek Place');
          feederId = (await map.feeder(
            property.id,
            'Feeder 4',
            at: gp(30.002, -97.998),
          )).id;
        },
      );
      map.surface.tapFeature(feederId);
      await tester.pumpAndSettle();
      expect(find.byType(FeatureSheet), findsOneWidget);
      // The sheet is on the branch's navigator: the tabs stay tappable.
      expect(find.byType(NavigationBar).hitTestable(), findsOneWidget);
      return (map, rocking, creek);
    }

    testWidgets(
      'QA S04-19 AC6 (round 16 observation 61): a Home tap for the same '
      'property leaves the Map branch\'s feature sheet on that branch, as '
      'the Home tab does: Home shows, and the sheet is there again on the '
      'Map tab',
      (tester) async {
        final (map, rocking, _) = await feederSheet(tester);
        map.app.notifications.tap(_payload(_homeOf(rocking)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(appBarText('Rocking R'), findsOneWidget);
        expect(find.byType(FeatureSheet), findsNothing);
        expect(find.byType(FeatureSheet, skipOffstage: false), findsOneWidget);
        await openMapTab(tester);
        expect(find.byType(FeatureSheet), findsOneWidget);
      },
    );

    testWidgets(
      'QA S04-19 AC6 (round 16 observation 61): a Home tap for another '
      'property shows its Home; the Map tab then shows that property with '
      'no sheet left from the first',
      (tester) async {
        final (map, _, creek) = await feederSheet(tester);
        map.app.notifications.tap(_payload(_homeOf(creek)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(appBarText('Creek Place'), findsOneWidget);
        await openMapTab(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(FeatureSheet), findsNothing);
      },
    );
  });
}
