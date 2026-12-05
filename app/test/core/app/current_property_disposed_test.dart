// S04-35 AC14 (D28, S04-16 AC9; v0.4.0 observation 80):
// `CurrentPropertySelector.select` waiting when the whole provider scope is
// disposed (the app closing, or a test ending) calls nothing on the
// disposed overview notifier, and no error comes from it.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/app/map_overview.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/data/repositories/local_settings_repository.dart';
import 'package:wildlife_plan_tracker/core/data/watch_providers.dart';

import '../../features/map/not_on_map_round21_qa_test.dart'
    show GatedSettings, restoreWorld, selectIn, settle;
import '../../support/test_app.dart';

/// Home Ranch (current) and Bar B, the overview on, with settings whose
/// write waits for the returned [GatedSettings]'s gate and then fails with
/// [failWith], if given.
Future<(ProviderContainer, GatedSettings, String)> _heldWrite({
  Object? failWith,
}) async {
  final app = TestApp();
  final a = await app.addProperty('Home Ranch');
  final b = await app.addProperty('Bar B');
  await app.setLastProperty(a.id);
  final settings = GatedSettings(app.db, clock: app.clock, failWith: failWith);
  final container = ProviderContainer(
    overrides: [
      ...app.overrides,
      localSettingsRepositoryProvider.overrideWithValue(settings),
    ],
  );
  container.listen(lastPropertyIdProvider, (_, _) {});
  await settle();
  container.read(mapOverviewProvider.notifier).show();
  return (container, settings, b.id);
}

void main() {
  group('S04-35 AC14: the whole scope disposed while select waits', () {
    test('S04-35 AC14: disposed while it waits for the read-back: select '
        'returns with no exception', () async {
      final w = await restoreWorld();
      final s = selectIn(w.container, w.b.id);
      await settle();
      expect(s.ended, isFalse, reason: 'waiting for the read-back');
      w.container.dispose();
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
    });

    test('S04-35 AC14: disposed while its write waits, and the write then '
        'completes: select returns with no exception', () async {
      final (container, settings, b) = await _heldWrite();
      final s = selectIn(container, b);
      await settle();
      expect(s.ended, isFalse, reason: 'the write waits');
      container.dispose();
      settings.gate.complete();
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(await settings.getValue(SettingKeys.lastPropertyId), b);
    });

    test('S04-35 AC14: disposed while its write waits, and the write then '
        'fails: select throws the write\'s own error (S04-16 AC9)', () async {
      final error = StateError('disk full');
      final (container, settings, b) = await _heldWrite(failWith: error);
      final s = selectIn(container, b);
      await settle();
      container.dispose();
      settings.gate.complete();
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, same(error));
    });

    test('S04-35 AC14: with the scope alive, the write and the read-back '
        'done, the overview ends (D28, unchanged)', () async {
      final w = await restoreWorld();
      final s = selectIn(w.container, w.b.id);
      await settle();
      expect(w.container.read(mapOverviewProvider), isTrue);
      w.reads.add(w.b.id);
      await settle();
      expect(s.ended, isTrue);
      expect(s.error, isNull);
      expect(w.container.read(mapOverviewProvider), isFalse);
      w.container.dispose();
    });
  });

  group('S04-35 AC14: MapOverview.ender', () {
    test('S04-35 AC14: it ends the overview while the notifier is mounted, '
        'and does nothing, with no error, once the scope is disposed', () {
      final container = ProviderContainer();
      final overview = container.read(mapOverviewProvider.notifier)..show();
      final end = overview.ender();
      final later = overview.ender();
      end();
      expect(container.read(mapOverviewProvider), isFalse);
      container.dispose();
      expect(later, returnsNormally);
    });
  });
}
