// QA round 14b, the D03-180 re-check (S03-28 AC4): Property details'
// "Saved imagery" section with the real tile store and downloader, on a
// store that can't write zoom 16 (a file in the place of its folder, as a
// write fails on a full disk). The size while saving, the end message and
// the size after. `http`'s MockClient, a temporary folder and the fake
// network check; no network.
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import '../../support/fake_map_surface.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'save_imagery_test.dart' show openDetailsSection, rectangle, startSaving;

/// 100,000 bytes: 0.1 MB a tile, so the size line counts whole tiles.
Uint8List tile() =>
    Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(99997, 7)]);

void main() {
  late Directory support;

  setUp(() => support = Directory.systemTemp.createTempSync('save_qa14b'));
  tearDown(() => support.deleteSync(recursive: true));

  /// Lets the store's file and request work run, a frame at a time, until
  /// [done]. The limit is wall-clock time and generous: on a loaded machine
  /// the writes can take far longer than on an idle one. Changed in QA
  /// round 8 (2026-12-04; round 7's observation 34), as round 7 changed
  /// round 5's test: it was 400 rounds of 10 ms. Each condition is still
  /// checked after every frame and met on the first frame it holds, so
  /// what the test asserts is unchanged.
  Future<void> runUntil(WidgetTester tester, bool Function() done) async {
    const limit = Duration(minutes: 3);
    final clock = Stopwatch()..start();
    while (!done() && clock.elapsed < limit) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(done(), isTrue, reason: 'timed out after ${clock.elapsed}');
  }

  // 2026-12-04, S04-24 AC1: a tile that can't be written now stops the
  // save, so the end reads S04-24's storage message where it read "Imagery
  // saved, except 9 tiles …", and no request starts after the first
  // failure. The gate moved from the 14th request to the 12th so the save
  // is still seen part-way.
  testWidgets("QA S03-28 AC4 (D03-180): a save that can't write zoom 16: "
      'while saving, the size counts only the tiles written; at the end, '
      '"Saving stopped: imagery couldn\'t be stored on this phone. …" and '
      'the size on disk', (tester) async {
    useScreenSize(tester);
    // Zoom 16's folder can't be made.
    File(p.join(support.path, 'map_tiles', 'usgs_imagery_only', '16'))
        .createSync(recursive: true);
    // Requests after the 12th wait, so the save can be seen part-way: the
    // 12 tiles of zoom 10 to 15 written, the first 2 of zoom 16 open.
    final gate = Completer<void>();
    var requests = 0;
    final store = TileStore(
      client: MockClient((request) async {
        if (++requests > 12) await gate.future;
        return http.Response.bytes(
          tile(),
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      }),
      supportFolder: () async => support,
      clock: () => DateTime.utc(2026, 12, 3, 15),
    );
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    await app.properties.setBoundary(property.id, rectangle);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...app.overrides,
          ...mapOverrides(tiles: FakeTileSource(), savedImagery: store),
          imageryDownloaderProvider.overrideWithValue(
            TileStoreDownloader(store),
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openDetailsSection(tester);
    await runUntil(
      tester,
      () => find.text('Saved imagery: <0.1 MB').evaluate().isNotEmpty,
    );

    await startSaving(tester);
    await runUntil(
      tester,
      () => find.text('Saving imagery: 12 of 21').evaluate().isNotEmpty,
    );
    await runUntil(tester, () => requests == 14);
    expect(find.text('Saved imagery: 1.2 MB'), findsOneWidget);

    gate.complete();
    const message =
        "Saving stopped: imagery couldn't be stored on this phone. Free some "
        'space and try again.';
    await runUntil(tester, () => find.text(message).evaluate().isNotEmpty);
    await runUntil(
      tester,
      () => find.text('Saved imagery: 1.2 MB').evaluate().isNotEmpty,
    );
    expect(find.text('Imagery saved for offline use'), findsNothing);
    expect(find.textContaining('Imagery saved, except'), findsNothing);
    expect(await tester.runAsync(store.sizeBytes), 1200000);
    // The 2 open when the first write failed, and none after.
    expect(requests, 14);

    // The message was taken, so it doesn't show again.
    final container = ProviderScope.containerOf(
      tester.element(find.text('Saved imagery: 1.2 MB')),
    );
    expect(container.read(imagerySaverProvider), isNull);
    // No snackbar now, but let any go before the test ends.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // Room for five waits at runUntil's limit (QA round 8).
  }, timeout: const Timeout(Duration(minutes: 18)));
}
