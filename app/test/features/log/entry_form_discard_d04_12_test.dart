// D04-12 (S04-19 AC5): Back's question and a tapped Home reminder share one
// dialog. "Discard" lets the reminder's navigation win (QA's round 16 tests
// cover it); these cover "Keep editing" in both orders, Back still working
// afterwards, and a Back that goes on when a form under it keeps the
// reminder from moving.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_routes.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/widgets/discard_guard.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';

import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/test_app.dart';
import 'entry_documents_test.dart' show ranch;

String _payload(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

String _homeOf(Property property) => '/home?propertyId=${property.id}';

Finder get _logForm => find.byType(EntryFormScreen);

FormGuards _guards(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

/// The notes of the top form.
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

void main() {
  group('D04-12: Back and a Home reminder share one dialog', () {
    for (final photo in [false, true]) {
      final question = photo ? 'Discard 1 new photo?' : DiscardTexts.title;
      testWidgets('D04-12: Back, then a Home tap; "$question"\'s "Keep '
          'editing" keeps the form with its values and the current '
          'property; Back then asks again and "Discard" closes the form', (
        tester,
      ) async {
        final (photos, home, key) = await ranch();
        final creek = await photos.app.addProperty('Creek Place');
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await _typeNotes(tester, 'Half done');
        if (photo) {
          photos.galleryGives(['b.jpg']);
          await addPhotosVia(tester, 'Choose from gallery');
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
        photos.app.notifications.tap(_payload(_homeOf(creek)));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text(question), findsOneWidget);

        await tester.tap(dialogButton(DiscardTexts.keepEditing));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(_logForm, findsOneWidget);
        expect(_notes(tester), 'Half done');
        expect(find.byType(PhotoThumbnail), findsNWidgets(photo ? 1 : 0));
        expect(await _current(photos), home.id);
        expect(photos.intake.discarded, isEmpty);
        expect(_guards(tester).count, 1);

        // Neither the reminder nor the first Back is waiting any more.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text(question), findsOneWidget);
        await tester.tap(dialogButton(DiscardTexts.discard));
        await tester.pumpAndSettle();
        expect(_logForm, findsNothing);
        expect(appBarText('Home Ranch'), findsOneWidget);
        expect(await _current(photos), home.id);
        expect(photos.intake.discarded, hasLength(photo ? 1 : 0));
        expect(await _entries(photos), isEmpty);
      });
    }

    testWidgets('D04-12: a Home tap first, then system back while its dialog '
        'shows: Back closes the dialog as "Keep editing" and the tap is '
        'dropped; a second tap asks again and "Discard" goes to B', (
      tester,
    ) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(_notes(tester), 'Half done');
      expect(await _current(photos), home.id);

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await _current(photos), creek.id);
      expect(await _entries(photos), isEmpty);
    });

    testWidgets('D04-12: a Home tap first, then Back, both on one "Discard": '
        'the tap goes to B', (tester) async {
      final (photos, _, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Half done');

      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(discardChangesDialog, findsOneWidget);
      // A Back that reaches the form while the dialog shows (the dialog
      // covers the app bar and takes system back, so only code can):
      // it shares the dialog.
      final popScope = find.descendant(
        of: find.byType(DiscardGuard),
        matching: find.byWidgetPredicate((w) => w is PopScope),
      );
      tester
          .widget<PopScope>(popScope.first)
          .onPopInvokedWithResult
          ?.call(false, null);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(_logForm, findsOneWidget);

      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_logForm, findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(await _current(photos), creek.id);
    });

    testWidgets('D04-12: Back on the top of two changed forms, then a Home '
        'tap: "Discard" for the top one and "Keep editing" for the one under '
        'it drop the tap, and Back goes on: the top form closes, the one '
        'under it stays with its notes', (tester) async {
      final (photos, home, key) = await ranch();
      final creek = await photos.app.addProperty('Creek Place');
      await photos.pump(tester);
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'First form');
      await pushTo(tester, AppRoutes.logPractice(key));
      await _typeNotes(tester, 'Second form');
      photos.galleryGives(['b.jpg']);
      await addPhotosVia(tester, 'Choose from gallery');
      expect(_guards(tester).count, 2);

      await tester.pageBack();
      await tester.pumpAndSettle();
      photos.app.notifications.tap(_payload(_homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.text('Discard 1 new photo?'), findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.discard));
      await tester.pumpAndSettle();
      // The registry asks the form under it.
      expect(discardChangesDialog, findsOneWidget);
      await tester.tap(dialogButton(DiscardTexts.keepEditing));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(_logForm, findsOneWidget);
      expect(_notes(tester), 'First form');
      expect(photos.intake.discarded, hasLength(1));
      expect(await _current(photos), home.id);
      expect(_guards(tester).count, 1);
      expect(await _entries(photos), isEmpty);
    });
  });
}
