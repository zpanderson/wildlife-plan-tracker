// S04-4 AC7: the empty card with its three buttons and the address
// sentence at 320 dp with 2.0x text, in both themes. The layout runs on the
// real surface with Roboto, so text has real widths; the guidelines run on
// the fake surface, since the real one merges the credit into the map's
// semantics node (observation 147).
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

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('S04-4 AC7: at 320 dp with 2.0x text (${brightness.name}), '
        'nothing overflows, "Add a point" is whole on screen, and "Draw '
        'boundary", "Place on map" and the sentence are at most a scroll '
        'away', (tester) async {
      await useLargeText(
        tester,
        phone: phone,
        scale: 2,
        brightness: brightness,
      );
      await pumpMap(tester, Mode.card);
      expect(tester.takeException(), isNull);
      expect(card, findsOneWidget);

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
      // The texts can be scrolled to (at 2.0x the sentence is taller than
      // the card's room), and a scroll reaches the card's top.
      final sentence = find.text(emptyMapAddressMessage);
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

    testWidgets('S04-4 AC7: the card with its three buttons passes the '
        'tap-target and contrast guidelines at 320 dp with 2.0x text '
        '(${brightness.name})', (tester) async {
      tester.view.physicalSize = phone * 3;
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final semantics = tester.ensureSemantics();
      final f = FeatureTestApp();
      await f.property('Home Ranch');
      await f.pump(tester);
      await openMapTab(tester);
      expect(card, findsOneWidget);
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
