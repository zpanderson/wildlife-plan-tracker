// S04-3 AC10: the Map tab's empty card speaks of address suggestions only
// where they can work: while the phone's address lookup is available and
// the offline banner isn't showing. With the sentence, the card still fits
// whole at 360 x 640 dp and 1.0x text (S04-11 AC2), and S04-4 AC7 still
// holds at 320 dp and 2.0x text in both themes. As in
// `empty_card_layout_test.dart`, the layout runs on the real surface with
// Roboto; the guidelines run on the fake surface (observation 147).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/fake_map_surface.dart';
import '../../support/feature_helpers.dart';
import 'add_point_test.dart' show PendingLocationService;
import 'empty_card_layout_test.dart' show card, cardButton, expectWhole;
import 'map_overlays_layout_test.dart' show useLargeText, visibleRect;
import 'map_screen_test.dart' show MapTestApp, openMap;

const _sentence = 'Or type its address in Edit property and pick a suggestion.';

final _banner = find.text(offlineBannerText);

/// The Map tab on a property with nothing to show, on the real surface,
/// [online] or offline (the banner), with the address lookup [lookup]
/// available or not. Returns the app, for the lookup's fake.
Future<MapTestApp> _pumpCard(
  WidgetTester tester, {
  required bool online,
  required bool lookup,
}) async {
  final map = MapTestApp(realSurface: true);
  map.app.network.online = online;
  map.app.addressLookup.available = lookup;
  await map.property('Rocking R');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...map.app.overrides,
        ...mapOverrides(tiles: map.tiles, location: PendingLocationService()),
      ],
      child: const WildlifePlanTrackerApp(),
    ),
  );
  await tester.pumpAndSettle();
  await openMap(tester);
  return map;
}

/// The card's texts, top to bottom.
List<String> _cardTexts(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(
    find.descendant(of: card, matching: find.byType(Text)),
  ))
    text.data ?? '',
];

void main() {
  test('S04-3 AC10: the sentence, word for word', () {
    expect(emptyMapAddressSentence, _sentence);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S04-3 AC10: with the lookup available and no banner '
        '(${brightness.name}), the sentence follows the first one; at 360 x '
        '640 dp and 1.0x text the title, the sentences and the three buttons '
        'are whole with no scroll', (tester) async {
      const size = Size(360, 640);
      await useLargeText(tester, phone: size, scale: 1, brightness: brightness);
      final map = await _pumpCard(tester, online: true, lookup: true);
      expect(tester.takeException(), isNull);
      expect(_banner, findsNothing);
      expect(_cardTexts(tester), [
        emptyMapTitle,
        emptyMapMessage,
        _sentence,
        drawBoundaryLabel,
        placeOnMapLabel,
        addPointLabel,
      ]);
      // The second sentence sits right under the first.
      expect(
        tester.getRect(find.text(_sentence)).top,
        greaterThan(tester.getRect(find.text(emptyMapMessage)).bottom),
      );
      for (final finder in [
        find.text(emptyMapTitle),
        find.text(emptyMapMessage),
        find.text(_sentence),
        cardButton(drawBoundaryLabel),
        cardButton(placeOnMapLabel),
        cardButton(addPointLabel),
        card,
      ]) {
        expectWhole(tester, finder, size);
      }
      final scroll = tester.state<ScrollableState>(
        find.ancestor(of: card, matching: find.byType(Scrollable)).first,
      );
      expect(scroll.position.maxScrollExtent, 0);
      // Measured: 292 dp with its margins (248 without the sentence), in
      // 386 dp of room.
      expect(tester.getSize(card).height, lessThanOrEqualTo(300));
      // isAvailable is asked once when the tab opens; nothing is looked up.
      expect(map.app.addressLookup.availabilityChecks, 1);
      expect(map.app.addressLookup.requests, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-3 AC10: with the lookup available and the offline '
        'banner showing (${brightness.name}), the card has no such sentence '
        'and still fits at 360 x 640 dp (S04-11 AC2)', (tester) async {
      const size = Size(360, 640);
      await useLargeText(tester, phone: size, scale: 1, brightness: brightness);
      await _pumpCard(tester, online: false, lookup: true);
      expect(_banner, findsOneWidget);
      expect(find.text(_sentence), findsNothing);
      expect(_cardTexts(tester), [
        emptyMapTitle,
        emptyMapMessage,
        drawBoundaryLabel,
        placeOnMapLabel,
        addPointLabel,
      ]);
      for (final finder in [
        find.text(emptyMapTitle),
        cardButton(drawBoundaryLabel),
        cardButton(placeOnMapLabel),
        cardButton(addPointLabel),
        card,
      ]) {
        expectWhole(tester, finder, size);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('S04-3 AC10: with the lookup unavailable and no banner, the '
      'card has no such sentence', (tester) async {
    await useLargeText(tester, phone: const Size(360, 640), scale: 1);
    final map = await _pumpCard(tester, online: true, lookup: false);
    expect(_banner, findsNothing);
    expect(find.text(_sentence), findsNothing);
    expect(_cardTexts(tester), [
      emptyMapTitle,
      emptyMapMessage,
      drawBoundaryLabel,
      placeOnMapLabel,
      addPointLabel,
    ]);
    expect(map.app.addressLookup.availabilityChecks, 1);
  });

  testWidgets('S04-3 AC10: with the lookup unavailable and the banner '
      'showing, the card has no such sentence', (tester) async {
    await useLargeText(tester, phone: const Size(360, 640), scale: 1);
    await _pumpCard(tester, online: false, lookup: false);
    expect(_banner, findsOneWidget);
    expect(find.text(_sentence), findsNothing);
  });

  for (final brightness in Brightness.values) {
    testWidgets('S04-3 AC10, S04-4 AC7: with the sentence, at 320 dp with '
        '2.0x text (${brightness.name}), nothing overflows, "Add a point" is '
        'whole, the other buttons and the sentence are at most a scroll '
        'away, and the card scrolls back to its title', (tester) async {
      await useLargeText(
        tester,
        phone: const Size(320, 568),
        scale: 2,
        brightness: brightness,
      );
      await _pumpCard(tester, online: true, lookup: true);
      expect(tester.takeException(), isNull);
      expect(find.text(_sentence), findsOneWidget);

      final addPoint = cardButton(addPointLabel);
      expect(visibleRect(tester, addPoint), tester.getRect(addPoint));
      for (final finder in [
        cardButton(drawBoundaryLabel),
        cardButton(placeOnMapLabel),
        find.text(_sentence),
      ]) {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(visibleRect(tester, finder), tester.getRect(finder));
        expect(tester.takeException(), isNull);
      }
      final title = find.text(emptyMapTitle);
      final viewport = tester.getRect(
        find.ancestor(of: title, matching: find.byType(Scrollable)).first,
      );
      await tester.dragFrom(viewport.center, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(tester.getRect(title).top, greaterThanOrEqualTo(viewport.top));
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(cardButton(placeOnMapLabel));
      await tester.pumpAndSettle();
      await tester.tap(cardButton(placeOnMapLabel));
      await tester.pumpAndSettle();
      expect(find.byType(PlaceOnMapScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('S04-3 AC10, S04-4 AC7: the card with the sentence passes the '
        'tap-target and contrast guidelines at 320 dp with 2.0x text '
        '(${brightness.name})', (tester) async {
      tester.view.physicalSize = const Size(320, 568) * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      final f = FeatureTestApp();
      f.app.network.online = true;
      f.app.addressLookup.available = true;
      await f.property('Home Ranch');
      await f.pump(tester);
      await openMapTab(tester);
      expect(card, findsOneWidget);
      expect(find.text(_sentence), findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      for (final finder in [find.text(_sentence), find.text(emptyMapTitle)]) {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      semantics.dispose();
    });
  }
}
