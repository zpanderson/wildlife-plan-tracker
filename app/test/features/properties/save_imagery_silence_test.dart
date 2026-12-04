// S04-42 AC6: Property details' "Saved imagery" section after a save stops
// on time (60 s with no answer, O41). S03-28's fakes (the store's size and
// the network check), with the real downloader over a store in memory, so
// the 60 s run on the widget test's fake time. No network.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/map/saved_imagery.dart';
import 'package:wildlife_plan_tracker/core/domain/map/tile_math.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_downloader.dart';
import 'package:wildlife_plan_tracker/core/map/imagery_saver.dart';

import '../../core/map/imagery_save_silence_test.dart'
    show Asked, FakeTime, MemoryStore, stored;
import '../../support/fake_map_surface.dart';
import '../../support/property_helpers.dart';
import 'save_imagery_test.dart'
    show SaveTestApp, openDetailsSection, rectangle, saveButton, startSaving;

const _connectionMessage =
    'Saving stopped: the connection was lost. Try again later.';

void main() {
  testWidgets('S04-42 AC6: after a stop on time the section reads "Saving '
      'stopped: the connection was lost. Try again later." with no '
      'snackbar, and saving again fetches only what is missing', (
    tester,
  ) async {
    useScreenSize(tester);
    expect(imageryStoppedConnectionMessage, _connectionMessage);
    final t = SaveTestApp();
    // The first 4 requests are answered at once; then the Wi-Fi has no
    // internet behind it (nothing answers) until [online].
    var answered = 0;
    var online = false;
    final network = MemoryStore(
      FakeTime(),
      server: (Asked asked) {
        if (online || answered < 4) {
          answered++;
          return Future.value(stored);
        }
        return null;
      },
    );
    await t.property('Home Ranch', boundary: rectangle);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...t.app.overrides,
          ...mapOverrides(tiles: FakeTileSource(), savedImagery: t.store),
          // The real downloader; its timer is the test's fake time.
          imageryDownloaderProvider.overrideWithValue(
            TileStoreDownloader(network),
          ),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    await openDetailsSection(tester);
    await startSaving(tester);
    expect(network.requests, hasLength(4 + maxConcurrentTileRequests));

    // 58 s on: still saving.
    await tester.pump(const Duration(seconds: 58));
    expect(find.text(_connectionMessage), findsNothing);
    expect(find.textContaining('Saving imagery:'), findsOneWidget);
    final asked = network.requests.length;
    expect(asked, 4 + 3 * maxConcurrentTileRequests);

    // By 80 s after the last answer it has stopped.
    await tester.pump(const Duration(seconds: 22));
    await tester.pumpAndSettle();
    expect(network.requests, hasLength(asked), reason: 'none after 60 s');
    expect(network.open, isEmpty);
    expect(find.text(_connectionMessage), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.textContaining('Imagery saved'), findsNothing);
    expect(saveButton, findsOneWidget);
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNotNull);

    // The internet is back: saving again asks only for what is missing.
    online = true;
    final heldBefore = {...network.held};
    expect(heldBefore, hasLength(4));
    final before = network.requests.length;
    await startSaving(tester);
    await tester.pumpAndSettle();
    final again = network.requests.skip(before).map((r) => r.tile).toList();
    expect(again, hasLength(21 - 4));
    expect(again.where(heldBefore.contains), isEmpty);
    expect(find.text(_connectionMessage), findsNothing);
    expect(find.text('Imagery saved for offline use'), findsOneWidget);
    expect(network.held, hasLength(21));
  });
}
