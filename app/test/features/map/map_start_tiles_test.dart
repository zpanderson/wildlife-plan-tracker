// D04-15 (fixed in S04-35's batch; D30, NFR-7): a map opened at a fit asks
// for tiles only at the zoom of the view it shows, from its first frame.
// QA's overview_fit_round26_qa_test.dart checks the overview with the card.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/map/map_surface.dart';

import '../../support/fake_map_surface.dart' show mapOverrides;
import '../../support/feature_helpers.dart';
import 'not_on_map_test.dart' show card, phone;
import 'overview_fit_round26_qa_test.dart' show overviewTileRequests;
import 'overview_map_test.dart' show twoPlaced;

void main() {
  testWidgets('S04-35 (D04-15): the property map opened at its boundary\'s '
      'fit asks for tiles only at the fit\'s zoom, none at Texas\'s start', (
    tester,
  ) async {
    await phone(tester, 1.0);
    // Home Ranch, the current property, has a boundary.
    final (f, _, _) = await twoPlaced();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...f.app.overrides,
          ...mapOverrides(tiles: f.tiles, location: f.location),
        ],
        child: const WildlifePlanTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();
    f.tiles.requests.clear();
    imageCache
      ..clear()
      ..clearLiveImages();

    await openMapTab(tester);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(card, findsNothing); // The property map, not the overview.
    final camera = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;
    final shown = camera.zoom.round();
    expect(shown, isNot(texasZoom.round()));
    expect(f.tiles.requests, isNotEmpty);
    expect({for (final r in f.tiles.requests) r.z}, {shown});
    expect(tester.takeException(), isNull);
  });

  testWidgets('S04-35 (D04-15): without the card, the overview asks for '
      'tiles only at the zoom of the view it shows', (tester) async {
    final (requests, shown) = await overviewTileRequests(
      tester,
      withCard: false,
    );
    expect({for (final r in requests) r.z}, {shown});
  });
}
