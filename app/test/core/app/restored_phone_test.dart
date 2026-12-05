// S04-21 AC2: a database that Android's own backup brought from another
// phone. The app starts (AppStartUp, so DeviceIdentity.ensure runs), the old
// phone's "already asked" records go, and this phone asks afresh.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/data/entry_location.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../features/log/logged_position_test.dart' show PhoneLocation;
import '../../support/home_helpers.dart';
import '../../support/test_app.dart';

/// The other phone's device id, in the database Android's backup brought.
const _otherPhone = '0b7c6a52-3f1e-4d2a-9c8b-5e4f3a2b1c0d';

void main() {
  testWidgets('S04-21 AC2: after Android\'s backup brings another phone\'s '
      'database (no device id file), ensure clears its records; Home with '
      'an active plan asks for notification permission again and a new '
      'entry\'s form asks for location, by the next start at the latest', (
    tester,
  ) async {
    useTallScreen(tester);
    final (app, _, _) = await appWithPlan([
      practiceFields('Brush management', Activity.habitatControl, target: 60),
    ]);
    // The other phone had asked for both; its device id came along, and
    // the device id file didn't (Android's backup leaves it out).
    await app.settings.setValues({
      SettingKeys.deviceId: _otherPhone,
      SettingKeys.remindersPermissionAsked: 'true',
      SettingKeys.locationAskedForEntries: 'true',
      SettingKeys.locationPermissionAsked: 'true',
    });
    expect(app.deviceIds.id, isNull);
    // This phone has never shown the location prompt.
    final location = PhoneLocation(permitted: false);
    app.entryLocation = PhoneEntryLocation(
      location: location,
      settings: app.settings,
    );

    Future<void> start() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: const AppStartUp(child: WildlifePlanTrackerApp()),
        ),
      );
      await tester.pump();
      // The start-up tasks, and the reminders' run after their writes.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    }

    Future<void> close() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    }

    // The first start: ensure renews the id and clears the records.
    await start();
    expect(app.deviceIds.id, isNotNull);
    expect(app.deviceIds.id, isNot(_otherPhone));
    expect(await app.settings.getValue(SettingKeys.deviceId), app.deviceIds.id);
    expect(
      await app.settings.getValue(SettingKeys.locationAskedForEntries),
      isNull,
    );
    expect(
      await app.settings.getValue(SettingKeys.locationPermissionAsked),
      isNull,
    );
    final renewed = app.deviceIds.id;
    await close();

    // By the next start, Home with its active plan has asked for the
    // notification permission on this phone (it may ask at the first
    // start, if `ensure` finished before Home asked).
    await start();
    expect(app.deviceIds.id, renewed, reason: 'kept: the same phone now');
    expect(app.notifications.permissionRequests, greaterThanOrEqualTo(1));
    expect(
      await app.settings.getValue(SettingKeys.remindersPermissionAsked),
      'true',
    );

    // A new entry's form asks for location, once.
    await tester.tap(find.widgetWithText(FloatingActionButton, 'Log work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brush management').first);
    await tester.pumpAndSettle();
    expect(location.prompts, 1);
    expect(
      await app.settings.getValue(SettingKeys.locationAskedForEntries),
      'true',
    );

    await close();
    await app.db.close();
  });
}
