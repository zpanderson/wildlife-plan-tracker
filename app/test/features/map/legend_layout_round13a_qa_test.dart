// QA round 13a, S03-13 AC2 AC6 with S03-8 AC8: offline, with the filter bar
// up and the legend open, how much of the offline banner shows at once on
// small phones with large text (the developer's trade-off), and that
// closing the legend gives it back. The real surface and Roboto, as the
// layout test measures.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/features/map/legend_card.dart';
import 'package:wildlife_plan_tracker/features/map/map_screen.dart';

import 'map_overlays_layout_test.dart'
    show Mode, pumpMap, useLargeText, visibleRect;

void main() {
  const phones = [Size(320, 568), Size(360, 740)];
  for (final phone in phones) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final brightness in Brightness.values) {
        testWidgets(
          'QA S03-13 AC2 AC6: offline with the filter bar and the legend, on '
          'a ${phone.width.toInt()} x ${phone.height.toInt()} dp phone at '
          '${scale}x (${brightness.name}): the filter bar and "Close legend" '
          'are whole, and closing the legend shows the banner',
          (tester) async {
            await useLargeText(
              tester,
              phone: phone,
              scale: scale,
              brightness: brightness,
            );
            await pumpMap(tester, Mode.legend);
            expect(tester.takeException(), isNull);
            final bannerCard = find
                .ancestor(
                  of: find.text(offlineBannerText),
                  matching: find.byType(Card),
                )
                .first;
            final bar = find.byKey(const ValueKey('map-filter-bar'));
            final legend = find.byKey(const ValueKey('map-legend'));
            // QA measured the banner's share here (round 13a's report): on
            // 320 x 568 it is 106 of 152 dp at 1.0x, 46 of 240 at 1.3x and
            // 18 of 552 at 2.0x; on 360 x 740 it is whole at 1.0x and 1.3x
            // and 212 of 432 at 2.0x.
            expect(visibleRect(tester, legend).height, greaterThan(48));
            expect(visibleRect(tester, bar), tester.getRect(bar));
            final close = find.widgetWithText(TextButton, LegendTexts.close);
            expect(visibleRect(tester, close), tester.getRect(close));

            await tester.tap(close);
            await tester.pumpAndSettle();
            final after = visibleRect(tester, bannerCard);
            expect(after.height, greaterThan(40));
          },
        );
      }
    }
  }
}
