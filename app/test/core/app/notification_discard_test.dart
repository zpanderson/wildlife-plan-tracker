// S04-19 AC5 and AC6: a tapped notification whose route is Home's
// (`/home?propertyId=B`) asks the open forms with a change first (D31), and
// closes the root navigator's dialogs and sheets before Home opens (triage
// R3.2). The phone's notifications are a fake (TestApp.notifications).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/form_guards.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/core/widgets/photo_section.dart';
import 'package:wildlife_plan_tracker/features/log/entry_form_screen.dart';
import 'package:wildlife_plan_tracker/features/map/drawing/drawing_bar.dart';
import 'package:wildlife_plan_tracker/features/map/move_point.dart';

import '../../features/log/entry_documents_test.dart' as documents;
import '../../features/log/log_work_test.dart' show storedEntries;
import '../../features/map/draw_shapes_test.dart'
    show
        mapWithProperty,
        rectangleTaps,
        sheetButton,
        startDrawing,
        storedFeatures,
        tapBar,
        tapMap;
import '../../support/discard_helpers.dart';
import '../../support/feature_helpers.dart' show gp;
import '../../support/home_helpers.dart';
import '../../support/photo_widget_helpers.dart';
import '../../support/schedule_helpers.dart';
import '../../support/test_app.dart';

String payloadFor(String route) =>
    notificationPayload(route: route, fireAt: DateTime.utc(2026, 12, 10, 8));

String homeOf(Property property) => '/home?propertyId=${property.id}';

/// Home Ranch (current, the schedule plan) and Creek Place (Fence repair,
/// year-round), on 2026-12-10.
Future<(TestApp, Property, Property, PlannedPractice)> _ranches() async {
  final (app, home, _) = await scheduleApp();
  final creek = await app.addProperty('Creek Place');
  final (_, [fence]) = await app.addPlan(
    creek.id,
    practices: [windowed('Fence repair', Activity.habitatControl, 1, 12)],
  );
  return (app, home, creek, fence);
}

Finder get logForm => find.byType(EntryFormScreen);

Future<void> typeNotes(WidgetTester tester, String text) async {
  final notes = find.widgetWithText(TextFormField, 'Notes');
  await tester.ensureVisible(notes);
  await tester.pumpAndSettle();
  await tester.enterText(notes, text);
  await tester.pump();
}

String notesText(WidgetTester tester) => tester
    .widget<TextField>(
      find.descendant(
        of: find.widgetWithText(TextFormField, 'Notes'),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

FormGuards guardsOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(formGuardsProvider);

/// Opens Home Ranch's "Log work" form for its first practice, over Home.
Future<void> openLogForm(
  WidgetTester tester,
  TestApp app,
  Property home,
) async {
  final practices = await app.plans.getSavedPractices(home.id);
  await pushTo(
    tester,
    AppRoutes.logPractice(practices.first.practiceKey, propertyId: home.id),
  );
  expect(logForm, findsOneWidget);
}

void main() {
  group(
    'S04-19 AC5: a notification\'s Home route over a changed entry form',
    () {
      testWidgets('S04-19 AC5: "Discard changes?" shows over the form before '
          'anything moves; "Discard" goes on to Home with B current', (
        tester,
      ) async {
        useTallScreen(tester);
        final (app, home, creek, _) = await _ranches();
        await app.pump(tester);
        await openLogForm(tester, app, home);
        await typeNotes(tester, 'Half done, back tomorrow');

        app.notifications.tap(payloadFor(homeOf(creek)));
        await tester.pumpAndSettle();
        expect(discardChangesDialog, findsOneWidget);
        // Nothing has moved under the dialog.
        expect(logForm, findsOneWidget);
        expect(locationOf(tester), contains('/log/new'));
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
        );

        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AlertDialog), findsNothing);
        expect(logForm, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(locationOf(tester), AppRoutes.home);
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          creek.id,
        );
        expect(await storedEntries(app), isEmpty);
        expect(guardsOf(tester).hasChanges, isFalse);
      });

      testWidgets(
        'S04-19 AC5: "Keep editing" drops the tap: the form stays with '
        'its values, the current property doesn\'t change, and nothing is '
        'saved',
        (tester) async {
          useTallScreen(tester);
          final (app, home, creek, _) = await _ranches();
          await app.pump(tester);
          await openLogForm(tester, app, home);
          await typeNotes(tester, 'Half done, back tomorrow');

          app.notifications.tap(payloadFor(homeOf(creek)));
          await tester.pumpAndSettle();
          await tester.tap(dialogButton('Keep editing'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(logForm, findsOneWidget);
          expect(notesText(tester), 'Half done, back tomorrow');
          expect(locationOf(tester), contains('/log/new'));
          expect(
            await app.settings.getValue(SettingKeys.lastPropertyId),
            home.id,
          );
          expect(await storedEntries(app), isEmpty);

          // The tap is dropped, not kept: Back still asks, and Discard leads
          // to Home Ranch, under the form.
          await tester.pageBack();
          await tester.pumpAndSettle();
          await discardChanges(tester);
          expect(appBarText('Home Ranch'), findsOneWidget);
          expect(await storedEntries(app), isEmpty);
        },
      );

      testWidgets('S04-19 AC5: system back on the dialog is "Keep editing"', (
        tester,
      ) async {
        useTallScreen(tester);
        final (app, home, creek, _) = await _ranches();
        await app.pump(tester);
        await openLogForm(tester, app, home);
        await typeNotes(tester, 'Half done');
        app.notifications.tap(payloadFor(homeOf(creek)));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(logForm, findsOneWidget);
        expect(notesText(tester), 'Half done');
        expect(
          await app.settings.getValue(SettingKeys.lastPropertyId),
          home.id,
        );
      });

      testWidgets('S04-19 AC5: without a change, the tap goes on at once, as '
          'today', (tester) async {
        useTallScreen(tester);
        final (app, home, creek, _) = await _ranches();
        await app.pump(tester);
        await openLogForm(tester, app, home);
        // Typed and deleted: no change.
        await typeNotes(tester, 'H');
        await typeNotes(tester, '');

        app.notifications.tap(payloadFor(homeOf(creek)));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(logForm, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(locationOf(tester), AppRoutes.home);
      });

      testWidgets('S04-19 AC5: a pushed route (an Agenda) doesn\'t ask: it '
          'opens over the form and keeps it (observation 61)', (tester) async {
        useTallScreen(tester);
        final (app, home, creek, _) = await _ranches();
        await app.pump(tester);
        await openLogForm(tester, app, home);
        await typeNotes(tester, 'Half done');

        app.notifications.tap(
          payloadFor('/schedule?propertyId=${creek.id}&month=2026-12'),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(appBarText('Agenda'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(logForm, findsOneWidget);
        expect(notesText(tester), 'Half done');
      });

      testWidgets('S04-19 AC3 AC5: with a new photo, the photo prompt shows '
          'instead; its "Discard" deletes the photo\'s files and goes on to '
          'Home with B', (tester) async {
        final (photos, _, key) = await documents.ranch();
        final creek = await photos.app.addProperty('Creek Place');
        await photos.pump(tester);
        await pushTo(tester, AppRoutes.logPractice(key));
        await typeNotes(tester, 'Half done');
        photos.galleryGives(['b.jpg']);
        await addPhotosVia(tester, 'Choose from gallery');
        expect(find.byType(PhotoThumbnail), findsOneWidget);

        photos.app.notifications.tap(payloadFor(homeOf(creek)));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text('Discard 1 new photo?'),
          ),
          findsOneWidget,
        );
        expect(photos.intake.discarded, isEmpty);
        await tester.tap(dialogButton('Discard'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(logForm, findsNothing);
        expect(appBarText('Creek Place'), findsOneWidget);
        expect(photos.intake.discarded, hasLength(1));
        expect(await photos.db.select(photos.db.logEntries).get(), isEmpty);
      });
    },
  );

  group('S04-19 AC6: dialogs on the root navigator over the Map tab close '
      'before Home opens (triage R3.2)', () {
    // Changed on 2026-12-06 by S05-20 (D43, AC1, AC3): the point found is
    // unsaved work, so the reminder for B asks "Discard the move of Feeder
    // 4 on Rocking R?" first, over the box; "Discard" then goes on as
    // before. Was: no question.
    testWidgets('S04-19 AC6, S05-20 AC3: "Move Feeder 4 here?" closes after '
        'S05-20\'s "Discard", Home shows B, and the feeder isn\'t moved', (
      tester,
    ) async {
      late Property creek;
      late String feederId;
      final map = await mapWithProperty(
        tester,
        seed: (map, property) async {
          creek = await map.app.addProperty('Creek Place');
          feederId = (await map.feeder(
            property.id,
            'Feeder 4',
            at: gp(30.002, -97.998),
          )).id;
        },
      );
      final stored = (await map.row(feederId)).geometry;
      map.location.result = const LocationFound(
        latitude: 30.0031,
        longitude: -97.9972,
        accuracyMeters: 8,
      );
      await sheetButton(tester, map, feederId, 'Move');
      await tester.tap(find.text(MoveTexts.useMyLocation));
      await tester.pumpAndSettle();
      expect(find.text('Move Feeder 4 here?'), findsOneWidget);

      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(
        toolDiscardTitled('Discard the move of Feeder 4 on Rocking R?'),
        findsOneWidget,
      );
      await answerToolQuestion(tester, discard: true);
      expect(tester.takeException(), isNull);
      expect(find.text('Move Feeder 4 here?'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
      expect((await map.row(feederId)).geometry, stored);
    });

    // Changed on 2026-12-06 by S05-20 (D43; D04-12's sharing): the drawing
    // has points, so the reminder for B asks it first, and "Discard this
    // drawing?", already showing, answers for it: its "Discard" goes on to
    // Home with B. Was: the reminder closed it with no answer.
    testWidgets('S04-19 AC6, S05-20: "Discard this drawing?" answers for the '
        'reminder; its "Discard" closes it, Home shows B, and nothing is '
        'saved', (tester) async {
      late Property creek;
      final map = await mapWithProperty(
        tester,
        seed: (map, _) async {
          creek = await map.app.addProperty('Creek Place');
        },
      );
      final before = await storedFeatures(map);
      await startDrawing(tester, 'Area');
      await tapMap(tester, map, rectangleTaps.take(3).toList());
      await tapBar(tester, 'Cancel');
      expect(find.text('Discard this drawing?'), findsOneWidget);

      map.app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget, reason: 'shared');
      expect(toolDiscardDialog, findsNothing);
      await tester.tap(dialogButton(DrawingTexts.discard));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Discard this drawing?'), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
      expect(locationOf(tester), AppRoutes.home);
      expect(await storedFeatures(map), hasLength(before.length));
    });

    testWidgets('S04-19 AC6: a modal sheet on the root navigator closes too', (
      tester,
    ) async {
      useTallScreen(tester);
      final (app, _, creek, _) = await _ranches();
      await app.pump(tester);
      final context = tester.element(find.byType(Scaffold).first);
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        builder: (_) => const SizedBox(height: 200, child: Text('A sheet')),
      );
      await tester.pumpAndSettle();
      expect(find.text('A sheet'), findsOneWidget);

      app.notifications.tap(payloadFor(homeOf(creek)));
      await tester.pumpAndSettle();
      expect(find.text('A sheet'), findsNothing);
      expect(appBarText('Creek Place'), findsOneWidget);
    });
  });
}
