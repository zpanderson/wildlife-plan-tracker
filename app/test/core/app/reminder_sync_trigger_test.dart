// S03-5 AC6: when the reminders are scheduled. The trigger's timing runs
// on fake time (testWidgets' fake async, advanced with tester.pump).
import 'dart:async';

import 'package:drift/drift.dart' as drift show Table, TableInfo, TableUpdate;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/notifications.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/notification_ids.dart';
import 'package:wildlife_plan_tracker/core/domain/reminders/reminder_settings.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/test_app.dart';

/// A trigger on [writes] that counts its runs; each run takes [runTime].
({ReminderSyncTrigger trigger, List<Duration> runs}) _trigger(
  WidgetTester tester,
  Stream<Object?> writes, {
  Duration runTime = Duration.zero,
}) {
  final runs = <Duration>[];
  final started = tester.binding.clock.now();
  final trigger = ReminderSyncTrigger(
    writes: writes,
    run: () async {
      runs.add(tester.binding.clock.now().difference(started));
      if (runTime > Duration.zero) await Future<void>.delayed(runTime);
    },
  );
  addTearDown(trigger.dispose);
  return (trigger: trigger, runs: runs);
}

void main() {
  group('S03-5 AC6: ReminderSyncTrigger', () {
    testWidgets('S03-5 AC6: runs at start-up and when the app resumes', (
      tester,
    ) async {
      final writes = StreamController<Object?>.broadcast();
      addTearDown(writes.close);
      final (:trigger, :runs) = _trigger(tester, writes.stream);
      trigger.start();
      await tester.pump();
      expect(runs, hasLength(1));
      trigger.resume();
      await tester.pump();
      expect(runs, hasLength(2));
    });

    testWidgets('S03-5 AC6: a burst of writes runs once, within 2 seconds of '
        'its end', (tester) async {
      final writes = StreamController<Object?>.broadcast();
      addTearDown(writes.close);
      final (:trigger, :runs) = _trigger(tester, writes.stream);
      trigger.start();
      await tester.pump();
      runs.clear();

      // Ten writes, 100 ms apart.
      for (var i = 0; i < 10; i++) {
        writes.add(null);
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(runs, isEmpty, reason: 'not during the burst');
      // The last write was 100 ms ago.
      await tester.pump(const Duration(milliseconds: 1900));
      expect(runs, hasLength(1), reason: 'within 2 seconds of the end');
      await tester.pump(const Duration(seconds: 10));
      expect(runs, hasLength(1), reason: 'once per burst');
      expect(reminderSyncQuiet, lessThanOrEqualTo(const Duration(seconds: 2)));

      // A second burst runs once more.
      writes
        ..add(null)
        ..add(null);
      await tester.pump(const Duration(milliseconds: 1999));
      expect(runs, hasLength(2));
    });

    testWidgets('S03-5 AC6: a request during a run makes one more run after '
        'it', (tester) async {
      final writes = StreamController<Object?>.broadcast();
      addTearDown(writes.close);
      final (:trigger, :runs) = _trigger(
        tester,
        writes.stream,
        runTime: const Duration(seconds: 3),
      );
      trigger.start();
      await tester.pump();
      expect(runs, hasLength(1));
      trigger.resume();
      trigger.resume();
      await tester.pump(const Duration(seconds: 1));
      expect(runs, hasLength(1), reason: 'one run at a time');
      await tester.pump(const Duration(seconds: 3));
      expect(runs, hasLength(2), reason: 'the two requests make one run');
      await tester.pump(const Duration(seconds: 10));
      expect(runs, hasLength(2));
    });

    testWidgets('S03-5 AC6: a failed run doesn\'t stop the next', (
      tester,
    ) async {
      var calls = 0;
      final trigger = ReminderSyncTrigger(
        writes: const Stream.empty(),
        run: () async {
          calls++;
          throw StateError('database closed');
        },
      );
      addTearDown(trigger.dispose);
      trigger.start();
      await tester.pump();
      trigger.resume();
      await tester.pump();
      expect(calls, 2);
    });

    testWidgets('S03-5 AC6: nothing runs after dispose', (tester) async {
      final writes = StreamController<Object?>.broadcast();
      addTearDown(writes.close);
      final (:trigger, :runs) = _trigger(tester, writes.stream);
      trigger.start();
      await tester.pump();
      writes.add(null);
      trigger.dispose();
      await tester.pump(const Duration(seconds: 5));
      trigger.resume();
      await tester.pump();
      expect(runs, hasLength(1));
    });
  });

  group('S03-5 AC6: the writes that reschedule', () {
    test('S03-5 AC6: a write to any of the tables a reminder is worked '
        'out from is heard, and others aren\'t', () async {
      final app = TestApp();
      final db = app.db;
      final heard = <int>[];
      var i = 0;
      final subscription = reminderWrites(db).listen((_) => heard.add(i));
      addTearDown(subscription.cancel);
      for (final drift.TableInfo<drift.Table, Object?> table in [
        db.logEntries,
        // S13-1: a place counts once, so the marks, links and map count.
        db.entryDetails,
        db.entryFeatures,
        db.mapFeatures,
        db.mapFeaturePlacements,
        db.practiceCompletions,
        db.planVersions,
        db.plannedPractices,
        db.properties,
        db.reminders,
        db.localSettings,
      ]) {
        i++;
        db.notifyUpdates({drift.TableUpdate.onTable(table)});
        await pumpEventQueue();
        expect(heard, contains(i), reason: table.actualTableName);
      }
      final before = heard.length;
      for (final drift.TableInfo<drift.Table, Object?> table in [
        db.documents,
        db.photos,
        db.changes,
      ]) {
        db.notifyUpdates({drift.TableUpdate.onTable(table)});
      }
      await pumpEventQueue();
      expect(heard, hasLength(before));
    });
  });

  group('S03-5 AC6: in the app', () {
    testWidgets('S03-5 AC6: the reminders are scheduled at start-up, within '
        '2 seconds of a write, and on resume', (tester) async {
      final app = TestApp();
      final property = await app.addProperty('Hilltop Ranch');
      await app.addPlan(
        property.id,
        practices: [practiceFields('Water bars', Activity.erosionControl)],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: app.overrides,
          child: const AppStartUp(child: WildlifePlanTrackerApp()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.notifications.calls.first, 'pending', reason: 'start-up');
      expect(
        app.notifications.scheduled.map((r) => r.key),
        contains('${property.id}|monthlyPlan|2026-12'),
      );
      // Start-up's own writes (the device id) settle.
      await tester.pump(const Duration(seconds: 2));

      // A write that changes what is planned: the monthly notification's
      // day.
      app.notifications.clearCalls();
      await app.settings.setValue(ReminderSettingKeys.monthlyDay, '15');
      await tester.pump(const Duration(milliseconds: 500));
      expect(app.notifications.calls, isEmpty, reason: 'debounced');
      await tester.pump(const Duration(milliseconds: 1500));
      expect(
        app.notifications.scheduled.map((r) => r.key),
        contains('${property.id}|monthlyPlan|2026-12'),
      );
      expect(
        app
            .notifications
            .held[notificationId('${property.id}|monthlyPlan|2026-12')]!
            .fireAt,
        DateTime.utc(2026, 12, 15, 8),
      );

      // Resume after the Dec 15 notification's time: it has fired, so the
      // phone no longer holds it, and the run on resume plans without it.
      app.notifications.clearCalls();
      app.notifications.held.remove(
        notificationId('${property.id}|monthlyPlan|2026-12'),
      );
      app.now = DateTime.utc(2026, 12, 16, 15);
      for (final state in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(app.notifications.calls.first, 'pending', reason: 'resume');
      expect(
        app.notifications.scheduled.map((r) => r.key),
        contains('${property.id}|monthlyPlan|2027-03'),
        reason: 'the horizon moved on',
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
