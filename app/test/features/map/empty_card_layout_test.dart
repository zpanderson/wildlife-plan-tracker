// S04-4 AC7 and S04-11 AC2, AC3: the empty card with its three buttons.
// S04-11 removed S04-4's address sentence, so the card fits with its title
// in view at 360 x 640 dp and 1.0x text, with or without the offline banner,
// and S04-4 AC7 still holds at 320 dp with 2.0x text, in both themes. The
// layout runs on the real surface with Roboto, so text has real widths; the
// guidelines run on the fake surface, since the real one merges the credit
// into the map's semantics node (observation 147).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';
import 'package:wildlife_plan_tracker/features/properties/place_on_map_screen.dart';

import '../../support/feature_helpers.dart';
import 'map_overlays_layout_test.dart'
    show Mode, pumpMap, useLargeText, visibleRect;

const phone = Size(320, 568);

final card = find.ancestor(
  of: find.text(emptyMapTitle),
  matching: find.byType(Card),
);

Finder cardButton(String label) => find.descendant(
  of: card,
  matching: find.widgetWithText(FilledButton, label),
);

final banner = find.text(offlineBannerText);

/// Whether [finder]'s widget is wholly on screen: inside the scroll view
/// it sits in, if any, and inside the [size] screen.
void expectWhole(WidgetTester tester, Finder finder, Size size) {
  final rect = tester.getRect(finder);
  expect(visibleRect(tester, finder), rect);
  expect(rect.top, greaterThanOrEqualTo(0));
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.bottom, lessThanOrEqualTo(size.height));
  expect(rect.right, lessThanOrEqualTo(size.width));
}

void main() {
  for (final brightness in Brightness.values) {
    for (final online in [false, true]) {
      final where = online ? 'with no banner' : 'offline, with the banner';
      testWidgets('S04-11 AC2: at 360 x 640 dp and 1.0x text, $where '
          '(${brightness.name}), the card\'s title and its three buttons are '
          'whole on screen with no scroll', (tester) async {
        const size = Size(360, 640);
        await useLargeText(
          tester,
          phone: size,
          scale: 1,
          brightness: brightness,
        );
        await pumpMap(tester, Mode.card, online: online);
        expect(tester.takeException(), isNull);
        expect(card, findsOneWidget);
        expect(banner, online ? findsNothing : findsOneWidget);

        for (final finder in [
          find.text(emptyMapTitle),
          cardButton(drawBoundaryLabel),
          cardButton(placeOnMapLabel),
          cardButton(addPointLabel),
        ]) {
          expectWhole(tester, finder, size);
        }
        // No scroll: the card is whole in its room, and the sentence too.
        expectWhole(tester, card, size);
        expectWhole(tester, find.text(emptyMapMessage), size);
        final scroll = tester.state<ScrollableState>(
          find.ancestor(of: card, matching: find.byType(Scrollable)).first,
        );
        expect(scroll.position.maxScrollExtent, 0);
        expect(tester.takeException(), isNull);
      });
    }

    for (final online in [false, true]) {
      final where = online ? 'with no banner' : 'offline, with the banner';
      testWidgets('S04-4 AC7, S04-11 AC3: at 320 dp with 2.0x text, $where '
          '(${brightness.name}), nothing overflows, "Add a point" is whole on '
          'screen, "Draw boundary" and "Place on map" are at most a scroll '
          'away, and the card scrolls back to its title', (tester) async {
        await useLargeText(
          tester,
          phone: phone,
          scale: 2,
          brightness: brightness,
        );
        await pumpMap(tester, Mode.card, online: online);
        expect(tester.takeException(), isNull);
        expect(card, findsOneWidget);
        expect(banner, online ? findsNothing : findsOneWidget);

        final addPoint = cardButton(addPointLabel);
        expect(visibleRect(tester, addPoint), tester.getRect(addPoint));

        // The other two buttons: whole after one scroll.
        for (final finder in [
          cardButton(drawBoundaryLabel),
          cardButton(placeOnMapLabel),
        ]) {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          expect(visibleRect(tester, finder), tester.getRect(finder));
          expect(tester.takeException(), isNull);
        }
        // The card's one sentence, with no sentence about the address
        // (S04-11 AC1), can be scrolled to, and a scroll reaches the card's
        // top.
        expect(
          find.descendant(of: card, matching: find.byType(Text)),
          findsNWidgets(5),
        );
        final sentence = find.text(emptyMapMessage);
        await tester.ensureVisible(sentence);
        await tester.pumpAndSettle();
        expect(visibleRect(tester, sentence).height, greaterThan(0));
        final title = find.text(emptyMapTitle);
        final viewport = tester.getRect(
          find.ancestor(of: title, matching: find.byType(Scrollable)).first,
        );
        await tester.dragFrom(viewport.center, const Offset(0, 2000));
        await tester.pumpAndSettle();
        expect(tester.getRect(title).top, greaterThanOrEqualTo(viewport.top));
        expect(tester.takeException(), isNull);

        // "Place on map", scrolled to, opens its screen.
        await tester.ensureVisible(cardButton(placeOnMapLabel));
        await tester.pumpAndSettle();
        await tester.tap(cardButton(placeOnMapLabel));
        await tester.pumpAndSettle();
        expect(find.byType(PlaceOnMapScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final online in [true, false]) {
      final where = online ? 'with no banner' : 'offline, with the banner';
      testWidgets('S04-4 AC7, S04-11 AC3: the card with its three buttons, '
          '$where, passes the tap-target and contrast guidelines at 320 dp '
          'with 2.0x text (${brightness.name})', (tester) async {
        tester.view.physicalSize = phone * 3;
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final semantics = tester.ensureSemantics();
        final f = FeatureTestApp();
        f.app.network.online = online;
        await f.property('Home Ranch');
        await f.pump(tester);
        await openMapTab(tester);
        expect(card, findsOneWidget);
        expect(banner, online ? findsNothing : findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        // And scrolled back to the top of the card.
        await tester.ensureVisible(find.text(emptyMapTitle));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}
