// QA round 7 (S04-11): the empty card's margin beyond the developer's
// 360 x 640 dp at 1.0x text: 1.1x there, the next common phone size
// (393 x 851 dp), Android's "Large" text (1.15x), and the buttons' 48 dp
// targets at 360 x 640. The layout runs on the real surface with Roboto;
// the guidelines on the fake surface (observation 147).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/property_labels.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import '../../support/feature_helpers.dart';
import 'empty_card_layout_test.dart' show banner, card, cardButton, expectWhole;
import 'map_overlays_layout_test.dart'
    show Mode, pumpMap, useLargeText, visibleRect;

/// The card's room: the most height its scroll view may take
/// (`_CardsColumn`'s `cardMax`).
double _room(WidgetTester tester) => tester
    .renderObject<RenderBox>(
      find
          .ancestor(of: card, matching: find.byType(SingleChildScrollView))
          .first,
    )
    .constraints
    .maxHeight;

ScrollPosition _scroll(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.ancestor(of: card, matching: find.byType(Scrollable)).first,
    )
    .position;

final _wholeCardParts = [
  find.text(emptyMapTitle),
  find.text(emptyMapMessage),
  cardButton(drawBoundaryLabel),
  cardButton(placeOnMapLabel),
  cardButton(addPointLabel),
];

void main() {
  for (final brightness in Brightness.values) {
    for (final (width, height, scale) in [
      (393.0, 851.0, 1.0),
      (393.0, 851.0, 1.1),
      (360.0, 640.0, 1.1),
    ]) {
      for (final online in [false, true]) {
        final where = online ? 'with no banner' : 'offline, with the banner';
        testWidgets('QA S04-11 AC2: at $width x $height dp and ${scale}x '
            'text, $where (${brightness.name}), the card\'s title, sentence '
            'and three buttons are whole on screen with no scroll', (
          tester,
        ) async {
          final size = Size(width, height);
          await useLargeText(
            tester,
            phone: size,
            scale: scale,
            brightness: brightness,
          );
          await pumpMap(tester, Mode.card, online: online);
          expect(tester.takeException(), isNull);
          expect(banner, online ? findsNothing : findsOneWidget);
          for (final finder in _wholeCardParts) {
            expectWhole(tester, finder, size);
          }
          expectWhole(tester, card, size);
          expect(_scroll(tester).maxScrollExtent, 0);
          expect(
            _room(tester),
            greaterThanOrEqualTo(tester.getSize(card).height),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  }

  // 2026-12-21 (S09-1, M5): the credit is one line, so the card has more
  // room: 27 dp at 1.0x (was 10) and 19 at 1.1x (was 0).
  for (final (scale, spare) in [(1.0, 27.0), (1.1, 19.0)]) {
    testWidgets('QA S04-11 (observation): offline at 360 x 640 dp and '
        '${scale}x text, the card has $spare dp to spare', (tester) async {
      await useLargeText(tester, phone: const Size(360, 640), scale: scale);
      await pumpMap(tester, Mode.card);
      expect(banner, findsOneWidget);
      expect(
        _room(tester) - tester.getSize(card).height,
        moreOrLessEquals(spare, epsilon: 1),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('QA S04-11 (observation): offline at 360 x 640 dp with '
      'Android\'s "Large" text (1.15x), the card scrolls by 9 dp, anchored '
      'at its end: "Add a point" and the title are whole (it scrolled by '
      'more, the title cut, until S09-1 made the credit one line)', (
    tester,
  ) async {
    await useLargeText(tester, phone: const Size(360, 640), scale: 1.15);
    await pumpMap(tester, Mode.card);
    expect(tester.takeException(), isNull);
    expect(banner, findsOneWidget);
    expect(_scroll(tester).maxScrollExtent, moreOrLessEquals(9, epsilon: 1));
    final addPoint = cardButton(addPointLabel);
    expect(visibleRect(tester, addPoint), tester.getRect(addPoint));
    final title = find.text(emptyMapTitle);
    expect(visibleRect(tester, title), tester.getRect(title));
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    for (final online in [false, true]) {
      final where = online ? 'with no banner' : 'offline, with the banner';
      testWidgets('QA S04-11 AC2: at 360 x 640 dp and 1.0x text, $where '
          '(${brightness.name}), each card button is 48 dp tall and the Map '
          'tab passes the tap-target and contrast guidelines', (tester) async {
        tester.view.physicalSize = const Size(360, 640) * 3;
        tester.view.devicePixelRatio = 3;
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
        for (final label in [
          drawBoundaryLabel,
          placeOnMapLabel,
          addPointLabel,
        ]) {
          final button = cardButton(label);
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        }
        // The three buttons don't overlap: each keeps its own target.
        final rects = [
          for (final label in [
            drawBoundaryLabel,
            placeOnMapLabel,
            addPointLabel,
          ])
            tester.getRect(cardButton(label)),
        ];
        for (var i = 0; i < rects.length; i++) {
          for (var j = i + 1; j < rects.length; j++) {
            expect(rects[i].overlaps(rects[j]), isFalse);
          }
        }
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  }
}
