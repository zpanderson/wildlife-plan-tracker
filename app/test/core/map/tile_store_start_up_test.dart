import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'package:wildlife_plan_tracker/core/map/map_providers.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';
import 'package:wildlife_plan_tracker/start_up.dart';

import '../../support/test_app.dart';

/// A tile store that records its trims, and can fail them.
class RecordingTileStore extends TileStore {
  RecordingTileStore({this.error})
    : super(
        client: MockClient((_) async => http.Response('', 500)),
        supportFolder: () async => Directory.systemTemp,
        clock: () => DateTime.utc(2026, 12, 1),
      );

  final Object? error;
  var trims = 0;

  @override
  Future<void> trimToCap() async {
    trims++;
    if (error case final e?) throw e;
  }
}

void main() {
  test('S03-8 AC12: start-up trims the tile store to its cap', () async {
    final app = TestApp();
    final store = RecordingTileStore();
    final container = ProviderContainer(
      overrides: [...app.overrides, tileStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await runStartUpTasks(container);
    await Future<void>.delayed(Duration.zero);

    expect(store.trims, 1);
  });

  test('S03-8 AC12: a failed trim is left for the next start', () async {
    final app = TestApp();
    final store = RecordingTileStore(
      error: const FileSystemException('No space'),
    );
    final container = ProviderContainer(
      overrides: [...app.overrides, tileStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    await runStartUpTasks(container);
    await Future<void>.delayed(Duration.zero);

    expect(store.trims, 1);
  });
}
