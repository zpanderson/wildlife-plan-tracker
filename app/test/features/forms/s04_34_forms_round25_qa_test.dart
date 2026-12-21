// QA round 25 (S04-34 AC9 and AC10): a tapped Home reminder while Save
// checks the fields; an unchanged form whose write fails; and an error from
// the write that isn't a refusal still surfacing, with the form left
// usable.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/property_service.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/appraisal_account_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_owner_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/property_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/reminder_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/form_changes.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_requests.dart';
import 'package:wildlife_plan_tracker/features/properties/property_form_screen.dart';
import 'package:wildlife_plan_tracker/features/schedule/chore_editor.dart';

import '../../support/discard_helpers.dart';
import '../../support/form_discard_helpers.dart';
import '../../support/plan_edit_helpers.dart' show useTallScreen;
import '../../support/property_helpers.dart'
    as property
    show textIn, typeIn, tapHomeMenu, useScreenSize;
import '../../support/test_app.dart';
import '../schedule/chore_editor_discard_test.dart'
    show nameText, plannedChores, typeName;
import '../schedule/chores_screen_test.dart' show openChores, storedChores;

/// A reminder repository whose updates throw [error].
class _ThrowingReminders extends ReminderRepository {
  _ThrowingReminders(TestApp app, {required this.error})
    : super(
        app.db,
        clock: app.clock,
        currentUserId: app.settings.currentUserId,
      );

  final Object error;
  var writes = 0;

  @override
  Future<Reminder> update(String id, ReminderFields fields) async {
    writes++;
    throw error;
  }
}

/// A property service that counts its saves.
class _CountingPropertyService extends PropertyService {
  _CountingPropertyService(TestApp app)
    : super(
        db: app.db,
        properties: app.properties,
        ownerRepository: app.owners,
        accountRepository: app.accounts,
      );

  var writes = 0;

  @override
  Future<Property> save({
    String? propertyId,
    required PropertyFields fields,
    List<OwnerFields> owners = const [],
    List<AccountFields> accounts = const [],
  }) async {
    writes++;
    return super.save(
      propertyId: propertyId,
      fields: fields,
      owners: owners,
      accounts: accounts,
    );
  }
}

Finder get _save => find.widgetWithText(FilledButton, 'Save');

Finder get _saving => find.text(DiscardTexts.saving);

Future<void> _openChore(
  WidgetTester tester,
  TestApp app,
  ReminderRepository reminders,
) async {
  useTallScreen(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...app.overrides,
        reminderRepositoryProvider.overrideWithValue(reminders),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openChores(tester);
  await tapVisible(tester, find.text('Fill feeders'));
  expect(find.byType(ChoreEditorScreen), findsOneWidget);
}

void main() {
  group('QA S04-34 AC10: busy covers the check of the fields', () {
    testWidgets('QA S04-34 AC10: a Home reminder for another property '
        'while the property form\'s Save checks the fields shows "Saving…" '
        'with no dialog, the tap is dropped and the current property stays; '
        'when the check fails, the form is open and registered, and Back '
        'asks', (tester) async {
      final app = TestApp();
      final home = await app.propertyService.save(
        fields: const PropertyFields(name: 'Home Ranch', totalAcres: 1250),
      );
      final creek = await app.addProperty('Creek Place');
      await app.setLastProperty(home.id);
      final held = _CountingPropertyService(app);
      property.useScreenSize(tester, height: 3000);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...app.overrides,
            propertyServiceProvider.overrideWithValue(held),
          ],
          child: const WildlifePlanTrackerApp(),
        ),
      );
      await tester.pumpAndSettle();
      await property.tapHomeMenu(tester, 'Edit property');
      await property.typeIn(tester, 'Name', '');
      property.useScreenSize(tester, height: 800);
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(PropertyFormScreen),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -5000),
      );
      await tester.pumpAndSettle();
      await tester.tap(_save);
      await tester.pump(const Duration(milliseconds: 50));
      app.notifications.tap(
        notificationPayload(
          route: '/home?propertyId=${creek.id}',
          fireAt: DateTime.utc(2026, 12, 10, 8),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(_saving, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Enter a name'), findsOneWidget);
      expect(held.writes, 0);
      expect(find.byType(PropertyFormScreen), findsOneWidget);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), home.id);
      expect(formGuardsOf(tester).hasChanges, isTrue);
      await systemBackSettled(tester);
      expect(discardChangesDialog, findsOneWidget);
      await keepEditing(tester);
      expect(property.textIn(tester, 'Name'), '');
    });
  });

  group('QA S04-34 AC9, AC10: after a failed write', () {
    testWidgets('QA S04-34 AC9, AC10: an unchanged chore whose write fails '
        'says "The chore couldn\'t be saved.", isn\'t registered afterward, '
        'and Back closes it at once', (tester) async {
      final (plan, _, _) = await plannedChores();
      final reminders = _ThrowingReminders(
        plan.app,
        error: StateError('changed meanwhile'),
      );
      await _openChore(tester, plan.app, reminders);
      expect(await tapCatchingErrors(tester, _save), isEmpty);
      expect(reminders.writes, 1);
      expect(
        find.widgetWithText(SnackBar, choreSaveFailedMessage),
        findsOneWidget,
      );
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect(formGuardsOf(tester).hasChanges, isFalse);
      await systemBackSettled(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(ChoreEditorScreen), findsNothing);
      expect(appBarText('Repeating chores'), findsOneWidget);
    });

    testWidgets('QA S04-34 AC9: a write that fails with an error that isn\'t '
        'a refusal (an UnsupportedError) still surfaces and says nothing; '
        'the editor isn\'t left busy: Save writes again, and Back asks', (
      tester,
    ) async {
      final (plan, custom, _) = await plannedChores();
      final reminders = _ThrowingReminders(
        plan.app,
        error: UnsupportedError('a bug'),
      );
      await _openChore(tester, plan.app, reminders);
      await typeName(tester, 'Fill troughs');
      final errors = await tapCatchingErrors(tester, _save);
      expect(errors, [isUnsupportedError]);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(ChoreEditorScreen), findsOneWidget);
      expect(nameText(tester), 'Fill troughs');

      expect(await tapCatchingErrors(tester, _save), [isUnsupportedError]);
      expect(reminders.writes, 2, reason: 'not left busy');
      await systemBackSettled(tester);
      expect(_saving, findsNothing);
      expect(discardChangesDialog, findsOneWidget);
      await keepEditing(tester);
      final stored = (await storedChores(plan.app))
          .singleWhere((c) => c.id == custom.id);
      expect(stored.title, 'Fill feeders');
    });
  });
}
