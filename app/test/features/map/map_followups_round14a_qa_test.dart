// QA round 14a: S03-32 AC6 with the screen's real messages. Each of S03-9
// AC3's messages from "Go to my location" (refused, refused for good, off,
// timed out) and "Feeder 2 added. Your filters hide it." with "Show" show in
// the Map tab's own Scaffold, with "Add", the map's buttons and S03-8 AC6's
// card above them, at 2.0x on a 320 × 568 phone; "Add" can be tapped while
// they show. Q142, as built: a message from the feature sheet ("Entry
// saved") shows in the app's Scaffold instead.
// Changed on 2026-12-04 by S04-32 AC1, which replaces that behavior: the
// sheet's message now shows in the Map tab's own Scaffold, and "Add" sits
// above it once the sheet closes.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/data/map_filter_store.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/domain/map/geometry.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_feature.dart';
import 'package:wildlife_plan_tracker/core/domain/map/map_filter.dart';
import 'package:wildlife_plan_tracker/core/platform/location_service.dart';
import 'package:wildlife_plan_tracker/features/map/add_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/filters_sheet.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import 'add_point_test.dart'
    show PointTestApp, addFab, answer, choose, openMap, save, typeField;
import 'feature_sheet_test.dart' show openFeature, ranch, sheet, tapSheetButton;
import 'map_followups_test.dart' show expectAboveSnackBar, p, snack;
import 'map_overlays_layout_test.dart' show useLargeText;

Finder get goToMyLocation => find.byTooltip('Go to my location');

/// The snack bar is in the Map tab's own Scaffold.
Finder get mapTabSnackBar => find.descendant(
  of: find.byType(MapScreen),
  matching: find.byType(SnackBar),
);

void main() {
  for (final (name, result, message) in [
    ('refused', const LocationPermissionDenied(), locationDeniedMessage),
    (
      'refused for good',
      const LocationPermissionDeniedForever(),
      locationDeniedMessage,
    ),
    ('off', const LocationOff(), locationOffMessage),
    ('timed out', const LocationTimedOut(), locationTimeoutMessage),
  ]) {
    testWidgets('QA S03-32 AC6: "Go to my location" with location $name, at '
        '2.0x on a 320 × 568 phone: the message shows in the Map tab, "Add" '
        'and the map\'s buttons sit above it, and "Add" opens its sheet '
        'while it shows', (tester) async {
      await useLargeText(tester, phone: const Size(320, 568), scale: 2);
      final map = PointTestApp();
      final property = await map.property('Rocking R');
      await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
      await map.pump(tester);
      await openMap(tester);
      await tester.tap(goToMyLocation);
      await tester.pump();
      await answer(tester, map, result);
      expect(snack(message), findsOneWidget);
      expect(tester.takeException(), isNull);
      expectAboveSnackBar(tester);
      await tester.tap(addFab);
      await tester.pumpAndSettle();
      expect(find.byType(AddToMapSheet), findsOneWidget);
    });
  }

  testWidgets("QA S03-32 AC6: with S03-8 AC6's card (no features), a location "
      'message at 2.0x on a 320 × 568 phone leaves the card\'s "Add a point" '
      'whole and above it, and it can be tapped', (tester) async {
    await useLargeText(tester, phone: const Size(320, 568), scale: 2);
    final map = PointTestApp();
    await map.property('Rocking R');
    await map.pump(tester);
    await openMap(tester);
    final addPoint = find.widgetWithText(FilledButton, addPointLabel);
    expect(addPoint, findsOneWidget);
    await tester.tap(goToMyLocation);
    await tester.pump();
    await answer(tester, map, const LocationTimedOut());
    expect(mapTabSnackBar, findsOneWidget);
    expect(tester.takeException(), isNull);
    final snackBar = tester.getRect(find.byType(SnackBar));
    final card = tester.getRect(addPoint);
    expect(card.bottom, lessThanOrEqualTo(snackBar.top));
    expect(card.height, greaterThanOrEqualTo(48));
    expect(card.top, greaterThanOrEqualTo(0));
    await tester.tap(addPoint);
    await tester.pumpAndSettle();
    expect(find.byType(AddToMapSheet), findsOneWidget);
  });

  testWidgets('QA S03-32 AC6: "Feeder 2 added. Your filters hide it." with '
      '"Show", at 2.0x on a 320 × 568 phone, shows in the Map tab above '
      'nothing it lifts, and "Show" works', (tester) async {
    await useLargeText(tester, phone: const Size(320, 568), scale: 2);
    final map = PointTestApp();
    final property = await map.property('Rocking R');
    await map.addPoint(property.id, 'Feeder 1', p(30.75, -98.68));
    await MapFilterStore(map.app.settings).save(
      property.id,
      MapFilter(hiddenActivities: const [Activity.supplementalFood]),
    );
    await map.pump(tester);
    await openMap(tester);
    map.surface.longPress(p(30.752, -98.682));
    await tester.pumpAndSettle();
    await choose(tester, typeField, 'Feeder');
    await save(tester);
    expect(snack(MapFilterTexts.addedButHidden('Feeder 2')), findsOneWidget);
    expect(tester.takeException(), isNull);
    expectAboveSnackBar(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text(MapFilterTexts.show),
      ),
    );
    await tester.pumpAndSettle();
    final filter = await MapFilterStore(map.app.settings).load(property.id);
    expect(
      filter.shows(
        MapFeatureInfo(
          id: 'x',
          type: MapFeatureType.feeder,
          name: 'Feeder 2',
          activity: Activity.supplementalFood,
          geometry: PointGeometry(p(30.752, -98.682)),
        ),
      ),
      isTrue,
    );
  });

  // Changed on 2026-12-04 by S04-32 AC1: it asserted the old behavior (the
  // message in the app's Scaffold, over "Add"), which S04-32 replaces.
  testWidgets('QA S03-32 AC6 (Q142, as changed by S04-32 AC1): "Entry '
      "saved\" from the feature sheet shows in the Map tab's own Scaffold, "
      'so "Add" lifts over it once the sheet closes', (tester) async {
    tester.view.physicalSize = const Size(720, 1480);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final (map, property, practices) = await ranch();
    final feeder = await map.feeder(
      property.id,
      'Feeder 4',
      practiceKey: practices.first.practiceKey,
    );
    await map.pump(tester);
    await openMapTab(tester);
    await openFeature(tester, map, feeder.id);
    await tapSheetButton(tester, 'Log work here');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Entry saved'), findsWidgets);
    // The sheet is closed while the message still shows.
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    // The lift follows the snack bar's height a frame later.
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text('Entry saved'), findsWidgets);
    expect(mapTabSnackBar, findsOneWidget);
    final add = tester.getRect(
      find.widgetWithText(FloatingActionButton, addLabel),
    );
    // S04-32 AC1: the message no longer overlaps "Add".
    expect(
      find
          .byType(SnackBar)
          .evaluate()
          .any((e) => tester.getRect(find.byWidget(e.widget)).overlaps(add)),
      isFalse,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
