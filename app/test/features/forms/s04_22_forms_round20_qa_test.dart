// QA round 20 (S04-22): a tapped reminder over each changed form (S04-19's
// registry, AC6), and Back while Save waits on the forms S04-22 guards
// (observation 76: as built they didn't pass `busy`; since S04-34 AC10,
// 2026-12-05, they do).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/map_feature_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/import/practice_editor_screen.dart';
import 'package:wildlife_plan_tracker/features/map/feature_form_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';

import '../../support/discard_helpers.dart';
import '../../support/fake_map_surface.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/plan_edit_helpers.dart';
import '../../support/schedule_helpers.dart' show locationOf, routerOf;
import '../../support/test_app.dart';
import '../import/practice_editor_discard_test.dart'
    show draftWithWaterChecks, openWaterChecks, textIn, typeIn;
import '../map/add_point_test.dart' show nameField;
import '../map/feature_form_discard_test.dart'
    show feederOnPlan, openEdit, textOf;
import '../map/feature_form_discard_test.dart' as feature show typeIn;
import '../schedule/chore_editor_discard_test.dart'
    show nameText, openEditor, plannedChores, typeName;
import '../schedule/chores_screen_test.dart' show openChores, storedChores;

bool hasChanges(WidgetTester tester) => formGuardsOf(tester).hasChanges;

/// A Home route notification for [propertyId].
String homePayload(String propertyId) => notificationPayload(
  route: '/home?propertyId=$propertyId',
  fireAt: DateTime.utc(2026, 12, 10, 8),
);

/// Taps [payload]'s notification and waits for its question.
Future<void> tapNotification(
  TestApp app,
  WidgetTester tester,
  String payload,
) async {
  app.notifications.tap(payload);
  await tester.pumpAndSettle();
}

/// A chore repository whose `update` waits for [gate] before it writes.
class GatedReminderRepository extends ReminderRepository {
  GatedReminderRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  final gate = Completer<void>();
  var updates = 0;

  @override
  Future<Reminder> update(String id, ReminderFields fields) async {
    updates++;
    await gate.future;
    return super.update(id, fields);
  }
}

/// A feature repository whose `update` waits for [gate] before it writes.
class HeldFeatureRepository extends MapFeatureRepository {
  HeldFeatureRepository(
    super.db, {
    required super.clock,
    required super.currentUserId,
  });

  final gate = Completer<void>();
  var updates = 0;

  @override
  Future<StoredMapFeature> update(String id, MapFeatureFields fields) async {
    updates++;
    await gate.future;
    return super.update(id, fields);
  }
}

void main() {
  group(
    'QA S04-22 AC6: a notification\'s Home route over each changed form',
    () {
      testWidgets(
        'QA S04-22 AC6: over the changed feature form, "Keep editing" '
        'drops the tap and keeps the name; "Discard" goes Home and writes '
        'nothing',
        (tester) async {
          final (map, property, feeder) = await feederOnPlan();
          await openEdit(tester, map, feeder);
          final before = await databaseRows(map.app.db);
          await feature.typeIn(tester, nameField, 'Feeder 5');
          expect(hasChanges(tester), isTrue);

          await tapNotification(map.app, tester, homePayload(property.id));
          expect(discardChangesDialog, findsOneWidget);
          await keepEditing(tester);
          expect(find.byType(FeatureFormScreen), findsOneWidget);
          expect(textOf(tester, nameField), 'Feeder 5');

          await tapNotification(map.app, tester, homePayload(property.id));
          await discardChanges(tester);
          expect(tester.takeException(), isNull);
          expect(find.byType(FeatureFormScreen), findsNothing);
          expect(locationOf(tester), '/home');
          expect(hasChanges(tester), isFalse);
          expect(await databaseRows(map.app.db), before);
        },
      );

      testWidgets(
        'QA S04-22 AC6: over the changed chore editor, "Keep editing" '
        'drops the tap; "Discard" goes Home and writes nothing',
        (tester) async {
          final (plan, _, _) = await plannedChores();
          await openEditor(tester, plan.app, title: 'Fill feeders');
          final before = await databaseRows(plan.app.db);
          await typeName(tester, 'Fill troughs');

          await tapNotification(
            plan.app,
            tester,
            homePayload(plan.property.id),
          );
          await keepEditing(tester);
          expect(find.byType(ChoreEditorScreen), findsOneWidget);
          expect(nameText(tester), 'Fill troughs');

          await tapNotification(
            plan.app,
            tester,
            homePayload(plan.property.id),
          );
          await discardChanges(tester);
          expect(tester.takeException(), isNull);
          expect(find.byType(ChoreEditorScreen), findsNothing);
          expect(locationOf(tester), '/home');
          expect(hasChanges(tester), isFalse);
          expect(await databaseRows(plan.app.db), before);
        },
      );

      testWidgets('QA S04-22 AC6: over the changed practice editor in the '
          'import wizard, "Keep editing" drops the tap; "Discard" goes Home, '
          'and the draft is as it was', (tester) async {
        final (app, _) = await draftWithWaterChecks(tester);
        final property = (await app.properties.getAll()).single;
        await openWaterChecks(tester);
        final before = await databaseRows(app.db);
        await typeIn(tester, 'Description', 'Trough checks');

        await tapNotification(app, tester, homePayload(property.id));
        await keepEditing(tester);
        expect(find.byType(PracticeEditorScreen), findsOneWidget);
        expect(textIn(tester, 'Description'), 'Trough checks');

        await tapNotification(app, tester, homePayload(property.id));
        await discardChanges(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(PracticeEditorScreen), findsNothing);
        expect(locationOf(tester), '/home');
        expect(hasChanges(tester), isFalse);
        expect(await databaseRows(app.db), before);
      });

      testWidgets('QA S04-22 AC6: an unchanged chore editor isn\'t asked: the '
          'tap goes Home at once', (tester) async {
        final (plan, _, _) = await plannedChores();
        await openEditor(tester, plan.app, title: 'Fill feeders');
        expect(hasChanges(tester), isFalse);
        await tapNotification(plan.app, tester, homePayload(plan.property.id));
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(ChoreEditorScreen), findsNothing);
        expect(locationOf(tester), '/home');
      });
    },
  );

  // Changed on 2026-12-05 by S04-34 AC10 (v0.4.0 observation 76): these
  // tests pinned the forms as built, which passed no `busy`: Back while
  // Save waited asked "Discard changes?", "Discard" closed the editor and
  // the chore was saved anyway, and a write that ended under the dialog
  // closed the dialog instead of the form (on the feature form, with a
  // debug assertion). The forms now pass `busy` while Save runs, so Back
  // shows "Saving… The form closes when it's saved." with no dialog, and
  // the save closes the form once it is written.
  group('QA S04-22 (observation 76), S04-34 AC10: Back while the chore '
      'editor\'s Save waits', () {
    Future<(GatedReminderRepository, Reminder, TestApp)> openGated(
      WidgetTester tester,
    ) async {
      final (plan, custom, _) = await plannedChores();
      final app = plan.app;
      final gated = GatedReminderRepository(
        app.db,
        clock: app.clock,
        currentUserId: app.settings.currentUserId,
      );
      useTallScreen(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...app.overrides,
            reminderRepositoryProvider.overrideWithValue(gated),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await openChores(tester);
      await tapVisible(tester, find.text('Fill feeders'));
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      await typeName(tester, 'Fill troughs');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(gated.updates, 1, reason: 'Save waits on the write');
      return (gated, custom, app);
    }

    testWidgets('QA S04-22, S04-34 AC10: Back while Save waits shows '
        '"Saving… The form closes when it\'s saved." with no dialog, and the '
        'editor stays; once the write ends the chore is saved and the editor '
        'closes', (tester) async {
      final (gated, custom, app) = await openGated(tester);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(DiscardTexts.saving), findsOneWidget);
      expect(find.byType(ChoreEditorScreen), findsOneWidget);

      gated.gate.complete();
      await tester.pumpAndSettle();
      final stored = (await storedChores(app))
          .singleWhere((c) => c.id == custom.id);
      expect(stored.title, 'Fill troughs');
      expect(find.byType(ChoreEditorScreen), findsNothing);
      expect(find.text(DiscardTexts.saving), findsNothing);
      expect(appBarText('Repeating chores'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('QA S04-22, S04-34 AC10: when the write ends after Back, no '
        'dialog is left open, the editor closes once, and no other route '
        'closes: "Repeating chores" shows', (tester) async {
      final (gated, custom, app) = await openGated(tester);
      await appBarBackSettled(tester);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect(hasChanges(tester), isTrue, reason: 'busy: registered');

      gated.gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ChoreEditorScreen), findsNothing);
      expect(appBarText('Repeating chores'), findsOneWidget);
      expect(hasChanges(tester), isFalse);
      final stored = (await storedChores(app))
          .singleWhere((c) => c.id == custom.id);
      expect(stored.title, 'Fill troughs');
      expect(tester.takeException(), isNull);
    });
  });
  group('QA S04-22 (observation 76), S04-34 AC10: Back while the feature '
      'form\'s Save waits', () {
    testWidgets('QA S04-22, S04-34 AC10: Back while the write is held shows '
        '"Saving…" with no dialog; when the write ends, the form returns to '
        'the map with its result, with no assertion and no dialog left '
        'open', (tester) async {
      final (map, _, feeder) = await feederOnPlan();
      final held = HeldFeatureRepository(
        map.app.db,
        clock: map.app.clock,
        currentUserId: map.app.settings.currentUserId,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...map.app.overrides,
            ...mapOverrides(
              tiles: map.tiles,
              surface: map.surface,
              location: map.location,
            ),
            mapFeatureRepositoryProvider.overrideWithValue(held),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      final closed = routerOf(tester)
          .push<Object?>(AppRoutes.editMapFeature(feeder.id));
      await tester.pumpAndSettle();
      await feature.typeIn(tester, nameField, 'Feeder 5');
      final errors = <Object>[];
      await runZonedGuarded(
        () => tester.tap(
          find.widgetWithText(FilledButton, FeatureFormTexts.save),
        ),
        (error, _) => errors.add(error),
      );
      await tester.pumpAndSettle();
      expect(held.updates, 1);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(DiscardTexts.saving), findsOneWidget);
      expect(find.byType(FeatureFormScreen), findsOneWidget);

      held.gate.complete();
      await tester.pumpAndSettle();
      expect(errors, isEmpty);
      expect(tester.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(FeatureFormScreen), findsNothing);
      expect(find.text(DiscardTexts.saving), findsNothing);
      expect(hasChanges(tester), isFalse);
      expect(await closed, 'Feeder 5', reason: 'the form returned its result');
      final stored = (await map.stored()).singleWhere((f) => f.id == feeder.id);
      expect(stored.name, 'Feeder 5');
    });
  });
}
