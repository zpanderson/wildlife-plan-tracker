// S04-16 AC9 (v0.4.0 observations 64 and 71): CurrentPropertySelector.select
// neither throws nor waits for good when the selector's provider is rebuilt
// while it runs (its settings provider changes when a restore reopens the
// database). QA's "as built" tests, changed with this story, are in
// test/features/map/map_overview_round17_qa_test.dart (observation 64) and
// overview_map_round19_qa_test.dart (observation 71).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/current_property.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/data/database.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';

import '../../support/test_app.dart';

/// Settings whose writes wait for [gate].
class GatedSettings extends LocalSettingsRepository {
  GatedSettings(super.db, {required super.clock});

  final gate = Completer<void>();

  @override
  Future<void> setValues(Map<String, String> values) async {
    await gate.future;
    return super.setValues(values);
  }
}

/// Settings whose writes fail.
class FailingSettings extends LocalSettingsRepository {
  FailingSettings(super.db, {required super.clock});

  @override
  Future<void> setValues(Map<String, String> values) async =>
      throw StateError('disk full');
}

/// Lets the database's write and the stream's events through.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

/// Home Ranch (current) and Bar B, the overview on.
Future<(TestApp, Property, Property)> world() async {
  final app = TestApp();
  final a = await app.addProperty('Home Ranch');
  final b = await app.addProperty('Bar B');
  await app.setLastProperty(a.id);
  return (app, a, b);
}

void main() {
  group('S04-16 AC9: the selector rebuilt while select runs', () {
    test(
      'S04-16 AC9: rebuilt while the write waits (its settings provider '
      'changes): when the write returns, select ends the overview and '
      'returns, with no exception, and without waiting for a read-back',
      () async {
        final (app, a, b) = await world();
        final gated = <GatedSettings>[];
        final container = ProviderContainer(
          overrides: [
            ...app.overrides,
            localSettingsRepositoryProvider.overrideWith((ref) {
              final settings = GatedSettings(
                ref.watch(databaseProvider),
                clock: app.clock,
              );
              gated.add(settings);
              return settings;
            }),
          ],
        );
        addTearDown(container.dispose);
        container.listen(lastPropertyIdProvider, (_, _) {});
        container.read(mapOverviewProvider.notifier).show();

        var ended = false;
        Object? error;
        unawaited(
          container
              .read(currentPropertySelectorProvider)
              .select(b.id)
              .then(
                (_) => ended = true,
                onError: (Object e) {
                  ended = true;
                  error = e;
                },
              ),
        );
        // The settings provider changes, as a restore reopening the database
        // makes it: the selector is rebuilt, and the old one disposed.
        container.invalidate(localSettingsRepositoryProvider);
        final rebuilt = container.read(currentPropertySelectorProvider);
        expect(gated, hasLength(2));
        expect(container.read(mapOverviewProvider), isTrue);
        expect(ended, isFalse);

        gated.first.gate.complete();
        await settle();
        expect(ended, isTrue);
        expect(error, isNull);
        expect(container.read(mapOverviewProvider), isFalse);
        expect(await app.settings.getValue(SettingKeys.lastPropertyId), b.id);

        // The new selector works as before.
        container.read(mapOverviewProvider.notifier).show();
        gated.last.gate.complete();
        await rebuilt.select(a.id);
        expect(container.read(mapOverviewProvider), isFalse);
        expect(await app.settings.getValue(SettingKeys.lastPropertyId), a.id);
      },
    );

    test('S04-16 AC9: rebuilt while it waits for the read-back: select ends '
        'the overview and returns once the old selector is disposed, without '
        'waiting for the chosen id to be read', () async {
      final (app, a, b) = await world();
      final reads = StreamController<String?>();
      addTearDown(reads.close);
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          lastPropertyIdProvider.overrideWith((ref) => reads.stream),
        ],
      );
      addTearDown(container.dispose);
      container.listen(lastPropertyIdProvider, (_, _) {});
      reads.add(a.id);
      await settle();
      container.read(mapOverviewProvider.notifier).show();

      var ended = false;
      Object? error;
      unawaited(
        container
            .read(currentPropertySelectorProvider)
            .select(b.id)
            .then(
              (_) => ended = true,
              onError: (Object e) {
                ended = true;
                error = e;
              },
            ),
      );
      await settle();
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), b.id);
      expect(ended, isFalse, reason: 'it waits for the read-back');
      expect(container.read(mapOverviewProvider), isTrue);

      container.invalidate(localSettingsRepositoryProvider);
      container.read(currentPropertySelectorProvider);
      await settle();
      expect(ended, isTrue);
      expect(error, isNull);
      expect(container.read(mapOverviewProvider), isFalse);
      // The chosen id hasn't been read yet.
      expect(container.read(lastPropertyIdProvider).value, a.id);
    });

    test('S04-16 AC9: without a rebuild the read-back is waited for as '
        'before: the overview ends only when the chosen id is read', () async {
      final (app, a, b) = await world();
      final reads = StreamController<String?>();
      addTearDown(reads.close);
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          lastPropertyIdProvider.overrideWith((ref) => reads.stream),
        ],
      );
      addTearDown(container.dispose);
      container.listen(lastPropertyIdProvider, (_, _) {});
      reads.add(a.id);
      await settle();
      container.read(mapOverviewProvider.notifier).show();

      var ended = false;
      unawaited(
        container
            .read(currentPropertySelectorProvider)
            .select(b.id)
            .then((_) => ended = true),
      );
      await settle();
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(ended, isFalse);
      expect(container.read(mapOverviewProvider), isTrue);
      reads.add(b.id);
      await settle();
      expect(ended, isTrue);
      expect(container.read(mapOverviewProvider), isFalse);
    });

    test('S04-16 AC9: a write that fails still throws before any wait and '
        'leaves the overview on', () async {
      final (app, a, b) = await world();
      final container = ProviderContainer(
        overrides: [
          ...app.overrides,
          localSettingsRepositoryProvider.overrideWithValue(
            FailingSettings(app.db, clock: app.clock),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(mapOverviewProvider.notifier).show();
      await expectLater(
        container.read(currentPropertySelectorProvider).select(b.id),
        throwsStateError,
      );
      expect(container.read(mapOverviewProvider), isTrue);
      expect(await app.settings.getValue(SettingKeys.lastPropertyId), a.id);

      // The selector itself: no read-back is asked for, and what ends the
      // overview is taken before the write but not called.
      final events = <String>[];
      final selector = CurrentPropertySelector(
        settings: FailingSettings(app.db, clock: app.clock),
        endOverview: () {
          events.add('taken');
          return () => events.add('ended');
        },
        readBack: (id) async => events.add('read-back $id'),
      );
      await expectLater(selector.select(b.id), throwsStateError);
      expect(events, ['taken']);
    });

    test('S04-16 AC9: what ends the overview is taken before the write, and '
        'called after the write and the read-back', () async {
      final (app, _, b) = await world();
      final events = <String>[];
      final settings = GatedSettings(app.db, clock: app.clock);
      final selector = CurrentPropertySelector(
        settings: settings,
        endOverview: () {
          events.add('taken');
          return () => events.add('ended');
        },
        readBack: (id) async => events.add('read-back $id'),
      );
      final selecting = selector.select(b.id);
      expect(events, ['taken']);
      settings.gate.complete();
      await selecting;
      expect(events, ['taken', 'read-back ${b.id}', 'ended']);
    });
  });
}
