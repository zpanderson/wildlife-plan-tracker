// QA round 18, S04-19 retest (D04-12, observation 59): no stuck state after
// Back and a tapped reminder share one dialog. The waiting mark is cleared
// on "Keep editing" (the button and system back), on "Discard" to a
// property that no longer exists, and on a form under it keeping its
// changes; Back and a later reminder then work as on a fresh form. And an
// edit saved as a range whose end date is picked again is no change.
// 2026-12-21 (S08-4, L7): "Date range" is a link under the date ("Took
// more than one day?", then "Just one day"), not a switch; it is on while
// the end date shows.
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;
import 'log_work_test.dart' show dateText, pickDay;

String _payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

String _homeOf(Property property) => '/home?propertyId=${property.id}';

Finder get _logForm => find.byType(EntryFormScreen);

FormGuards _guards(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

String _notes(WidgetTester tester) => tester
    .widget<TextField>(
      find
          .descendant(of: field('Notes'), matching: find.byType(TextField))
          .last,
    )
    .controller!
    .text;

Future<void> _typeNotes(WidgetTester tester, String text) async {
  final notes = field('Notes').last;
  await tester.ensureVisible(notes);
  await tester.pumpAndSettle();
  await tester.enterText(notes, text);
  await tester.pump();
}

Future<String?> _current(PhotoTestApp photos) =>
    photos.app.settings.getValue(SettingKeys.lastPropertyId);

Future<List<LogEntry>> _entries(PhotoTestApp photos) =>
    photos.db.select(photos.db.logEntries).get();

Future<void> _systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

/// Back (the app bar's), then a Home reminder for [property] while its
/// dialog shows: one dialog, [question].
Future<void> _backThenTap(
  WidgetTester tester,
  PhotoTestApp photos,
  Property property,
  String question,
) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
  photos.app.notifications.tap(_payload(_homeOf(property)));
  await tester.pumpAndSettle();
  expect(find.byType(AlertDialog), findsOneWidget);
  expect(find.text(question), findsOneWidget);
}

void main() {
  group('QA S04-19 AC5 D04-12 (retest): no stuck state after a shared '
      'dialog', () {
    testWidgets('QA S04-19 AC5 D04-12: Back and a Home tap share "Discard '
        'changes?"; "Keep editing"; a second Home tap then asks again on '
        'its own, and "Discard" goes to B with B current', (tester) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');
      await _backThenTap(tester, photos, creek, DiscardTexts.title);

      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();
      expect(_logForm, findsOneWidget);
      expect(_notes(tester), 'Half done');
      expect(await _current(photos), home.id);

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await _current(photos), creek.id);
      expect(_guards(tester).count, 0);
      expect(await _entries(photos), isEmpty);
    });

    testWidgets('QA S04-19 AC5 D04-12: Back and a Home tap share "Discard 1 '
        'new photo?"; system back on the dialog keeps the form and its '
        'photo; Back then asks again and "Discard" closes it to Home Ranch, '
        'deleting the files once', (tester) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');
      photos.galleryGives(['b.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      await _backThenTap(tester, photos, creek, 'Discard 1 new photo?');

      await _systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(_notes(tester), 'Half done');
      expect(find.byType(PhotoThumbnail), findsOneWidget);
      expect(photos.intake.discarded, isEmpty);
      expect(await _current(photos), home.id);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Discard 1 new photo?'), findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await _current(photos), home.id);
      expect(photos.intake.discarded, hasLength(1));
      expect(_guards(tester).count, 0);
      expect(await _entries(photos), isEmpty);
    });

    testWidgets('QA S04-19 AC5 D04-12: Back and a Home tap for a property '
        'deleted since share the dialog; "Discard" replaces the form with '
        'Home of the current property, deletes the files once and leaves '
        'nothing waiting', (tester) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await (photos.db.update(photos.db.properties)
            ..where((p) => p.id.equals(creek.id)))
          .write(PropertiesCompanion(deletedAt: Value(DateTime.utc(2026))));
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');
      photos.galleryGives(['b.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      await _backThenTap(tester, photos, creek, 'Discard 1 new photo?');

      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await _current(photos), home.id);
      expect(photos.intake.discarded, hasLength(1));
      expect(_guards(tester).count, 0);
      expect(await _entries(photos), isEmpty);

      // A new form afterwards asks and closes as usual.
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Again');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(_guards(tester).count, 0);
    });

    testWidgets('QA S04-19 AC5 D04-12: two changed forms; Back on the top '
        'one and a Home tap; "Discard" for the top one and system back on '
        'the lower one\'s question: the top one closes; the lower one\'s Back '
        'then asks and "Discard" closes it to Home Ranch; nothing waits', (
      tester,
    ) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'First form');
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Second form');
      expect(_guards(tester).count, 2);

      await _backThenTap(tester, photos, creek, DiscardTexts.title);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      // The lower form's question, which system back closes.
      expect(discardChangesDialog, findsOneWidget);
      await _systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(_notes(tester), 'First form');
      expect(_guards(tester).count, 1);
      expect(await _current(photos), home.id);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(appBarText('Home Ranch'), findsOneWidget);
      expect(await _current(photos), home.id);
      expect(_guards(tester).count, 0);
      expect(await _entries(photos), isEmpty);
    });
  });

  group('QA S04-19 AC1 observation 59 (retest)', () {
    Finder range() => find.byKey(const ValueKey('date-range-toggle'));

    testWidgets('QA S04-19 AC1 observation 59: an edit saved as a range: off '
        'and on again is a change (the end date starts over), and picking '
        'the saved end date again is none; Back then closes with no dialog '
        'and the row is unchanged', (tester) async {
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
      expect(_guards(tester).hasChanges, isFalse);
      expect(dateText(tester, 'End date'), 'Mar 14, 2026');

      await tapVisible(tester, range());
      expect(_guards(tester).hasChanges, isTrue, reason: 'range off');
      await tapVisible(tester, range());
      expect(dateText(tester, 'End date'), 'Mar 10, 2026');
      expect(_guards(tester).hasChanges, isTrue, reason: 'end starts over');
      await pickDay(tester, 'End date', 14);
      expect(dateText(tester, 'End date'), 'Mar 14, 2026');
      expect(_guards(tester).hasChanges, isFalse, reason: 'put back');

      await _systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      final [row] = await _entries(photos);
      expect(row.updatedAt, entry.updatedAt);
      expect(row.endDate, DateTime.utc(2026, 3, 14));
    });
  });
}
