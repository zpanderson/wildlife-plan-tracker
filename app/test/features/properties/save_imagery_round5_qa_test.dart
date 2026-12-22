// QA round 5 (v0.4.0): S04-24 AC2 and AC6's steps without a phone.
// Property details' "Saved imagery" section with the real tile store and
// downloader: the connection drops part-way through a save, the section
// says "Saving stopped: the connection was lost. …" on its own line (no
// snackbar), and once the connection is back, saving again fetches only
// what is missing and ends with "Imagery saved for offline use".
// `http`'s MockClient, a temporary folder and the fake network check; no
// network.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/saved_imagery.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';
import 'package:wildlife_plan_tracker/core/map/tile_store.dart';

import '../../support/fake_map_surface.dart';
import '../../support/property_helpers.dart';
import '../../support/test_app.dart';
import 'save_imagery_test.dart'
    show box, openDetailsSection, saveButton, startSaving, stopButton;

/// A 100-byte JPEG tile.
Uint8List tile() =>
    Uint8List.fromList([0xFF, 0xD8, 0xFF, ...List.filled(97, 7)]);

/// A boundary of more tiles than a stop leaves (62).
final plot = box(30.00, 30.03, -98.03, -98.00);

const connectionMessage =
    'Saving stopped: the connection was lost. Try again later.';

void main() {
  late Directory support;

  setUp(() => support = Directory.systemTemp.createTempSync('save_qa_r5'));
  tearDown(() => support.deleteSync(recursive: true));

  /// Pumps a frame after each 10 ms of real time, in which the store's
  /// real file I/O runs, until [done]. The limit is wall-clock time and
  /// generous: on a loaded machine the writes can take far longer than on
  /// an idle one. Changed in QA round 7 (2026-12-04): it was 400 rounds
  /// of 10 ms, which ran out once in a full run on a loaded machine. Each
  /// condition is checked on the first frame it holds, as before, so what
  /// the test asserts is unchanged.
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

  testWidgets('QA S04-24 AC2 AC6: the connection drops after 5 tiles: the '
      'section reads the connection message on its own line, with no '
      'snackbar and "Save imagery for offline use" enabled; with the '
      'connection back, saving again asks only for the missing tiles and '
      'ends with "Imagery saved for offline use"', (tester) async {
    useScreenSize(tester);
    // The first 5 requests get a tile; then the phone loses the
    // connection, until the test gives it back.
    var connected = false;
    final asked = <String>[];
    final store = TileStore(
      client: MockClient((request) async {
        asked.add(request.url.path);
        if (!connected && asked.length > 5) {
          throw http.ClientException('No connection', request.url);
        }
        return http.Response.bytes(
          tile(),
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      }),
      supportFolder: () async => support,
      clock: () => DateTime.utc(2026, 12, 4, 15),
    );
    final app = TestApp();
    final property = await app.addProperty('Home Ranch');
    await app.setLastProperty(property.id);
    await app.properties.setBoundary(property.id, plot);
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
    await startSaving(tester);
    String? lastProgress;
    await runUntil(tester, () {
      final line = find.textContaining('Saving imagery: ');
      if (line.evaluate().isNotEmpty) {
        lastProgress = tester.widget<Text>(line.first).data;
      }
      return find.text(connectionMessage).evaluate().isNotEmpty;
    });
    // 5 stored, then 20 (or 21, with the other worker's request open)
    // failed, and no request after.
    final plan = int.parse(
      RegExp(r'of ([0-9,]+)')
          .firstMatch(lastProgress!)!
          .group(1)!
          .replaceAll(',', ''),
    );
    expect(plan, greaterThan(26));
    expect(asked.length, inInclusiveRange(25, 26));
    expect(find.byKey(const ValueKey('save-imagery-stopped')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(stopButton, findsNothing);
    // Observation 34: in the first frames after a save ends, the boundary
    // is read again (the section stopped watching it while saving), so
    // "Save imagery for offline use" is disabled with "Draw the property
    // boundary on the map …" under it, until the reading comes back.
    // 2026-12-21 (S09-1, R2): in the map's "Layers" the map has the
    // boundary already, so the message may not show at all; when it
    // shows, the button is disabled.
    if (find.text(saveImageryNeedsBoundary).evaluate().isNotEmpty) {
      expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
    }
    await runUntil(
      tester,
      () => tester.widget<FilledButton>(saveButton).onPressed != null,
    );
    expect(find.text(saveImageryNeedsBoundary), findsNothing);
    expect(find.text(connectionMessage), findsOneWidget);

    // The connection is back: saving again asks only for what is missing.
    connected = true;
    final before = asked.length;
    await startSaving(tester);
    await runUntil(
      tester,
      () => find.text('Imagery saved for offline use').evaluate().isNotEmpty,
    );
    expect(
      asked.length - before,
      plan - 5,
      reason: 'the 5 tiles stored are kept',
    );
    expect(find.text(connectionMessage), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    // Room for three waits at runUntil's limit (QA round 7).
  }, timeout: const Timeout(Duration(minutes: 12)));
}
