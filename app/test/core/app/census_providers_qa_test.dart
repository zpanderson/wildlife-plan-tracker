// QA for core/app/census_providers.dart. S07-9 AC14, round 6: a stale
// `census.activeRun` is cleared only while it still names that entry,
// even when another count is started between the read and the clear; a
// restore (DeviceIdentity.renew, the app's afterRestore) clears a count in
// progress that the restored database names.
//
// Imports only `lib/`, packages and `test/support/` (T2).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/census_providers.dart';
import 'package:wildlife_plan_tracker/core/data/census_service.dart';
import 'package:wildlife_plan_tracker/core/data/device_identity.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/log_entry_repository.dart'
    show EntryFields;
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/census/census_records.dart';

import '../../support/census_form_helpers.dart';
import '../../support/test_app.dart';

/// Settings whose first [removeValue] of `census.activeRun` finds another
/// count started just before it runs: [startedMeanwhile] is set first.
class _StartedMeanwhile extends LocalSettingsRepository {
  _StartedMeanwhile(TestApp app, this.startedMeanwhile)
    : super(app.db, clock: app.clock);

  final String startedMeanwhile;
  final removals = <(String, String, bool)>[];
  var _raced = false;

  @override
  Future<bool> removeValue(String key, String value) async {
    if (!_raced && key == SettingKeys.censusActiveRun) {
      _raced = true;
      await setValue(key, startedMeanwhile);
    }
    final removed = await super.removeValue(key, value);
    removals.add((key, value, removed));
    return removed;
  }
}

void main() {
  group('QA S07-9 AC14 (round 6): census.activeRun', () {
    late TestApp app;
    late CensusService census;
    late String ranch;

    setUp(() async {
      app = TestApp();
      census = censusServiceOf(app);
      ranch = (await app.addProperty('Home Ranch')).id;
    });

    Future<CensusRecord> started(int startMinute) {
      app.now = app.now.add(const Duration(seconds: 1));
      return census.start(
        EntryFields(
          propertyId: ranch,
          activity: Activity.census,
          startDate: DateTime.utc(2026, 11, 28),
          description: 'Spotlight count',
        ),
        SurveyFields(method: CensusMethods.spotlight, startMinute: startMinute),
      );
    }

    /// [container]'s count in progress, once loaded and any clear settled.
    Future<CountInProgress?> inProgress(ProviderContainer container) async {
      for (var i = 0; i < 100; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        if (container.read(countInProgressProvider).hasValue) break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return container.read(countInProgressProvider).requireValue;
    }

    ProviderContainer containerWith(List<Override> extra) {
      final container = ProviderContainer(
        overrides: [...app.overrides, ...extra],
      );
      final keep = container.listen(countInProgressProvider, (_, _) {});
      addTearDown(() {
        keep.close();
        container.dispose();
      });
      return container;
    }

    test('QA S07-9 AC14 (round 6): a value naming a deleted count, read just '
        'as another count is started, leaves the new count named; the new '
        'count is the one in progress', () async {
      final deleted = await started(21 * 60);
      final fresh = await started(22 * 60);
      await census.entryService.softDelete(deleted.entry.id);
      await app.settings.setValue(
        SettingKeys.censusActiveRun,
        deleted.entry.id,
      );
      final settings = _StartedMeanwhile(app, fresh.entry.id);
      final container = containerWith([
        localSettingsRepositoryProvider.overrideWithValue(settings),
      ]);

      final run = await inProgress(container);
      // The stale value's clear ran, and found the new count's value.
      expect(settings.removals, [
        (SettingKeys.censusActiveRun, deleted.entry.id, false),
      ]);
      expect(
        await app.settings.getValue(SettingKeys.censusActiveRun),
        fresh.entry.id,
      );
      expect(run?.entryId, fresh.entry.id);
      expect(run?.startMinute, 22 * 60);
    });

    test('QA S07-9 AC14 (round 6): a restore (the app\'s afterRestore, '
        'DeviceIdentity.renew) clears a count in progress that the restored '
        'database names, and leaves the count itself as it was', () async {
      final count = await started(21 * 60 + 42);
      await app.settings.setValue(SettingKeys.censusActiveRun, count.entry.id);
      final container = containerWith(const []);
      expect((await inProgress(container))?.entryId, count.entry.id);

      await DeviceIdentity(
        store: app.deviceIds,
        settings: app.settings,
      ).renew();

      expect(await inProgress(container), isNull);
      expect(await app.settings.getValue(SettingKeys.censusActiveRun), isNull);
      // The count is untouched: no end time was written for it.
      final survey = await census.surveys.surveyFor(count.entry.id);
      expect(survey?.endMinute, isNull);
      expect(survey?.startMinute, 21 * 60 + 42);
    });
  });
}
