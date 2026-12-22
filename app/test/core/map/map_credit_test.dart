// D03-111: screens keep their overlays above the map's credit by measuring
// it with MapCredit.heightFor, so the measure must match what is drawn.
// S09-1 (M5): one line with an "i", the full text behind a tap.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/map/map_credit.dart';

import '../../features/map/map_screen_round9a_qa_test.dart' show bundledCredit;
import '../../features/plan/plan_edit_qa_test.dart'
    show loadRoboto, materialFonts;

void main() {
  for (final width in [320.0, 360.0, 640.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final bold in [false, true]) {
        testWidgets(
          'S03-8 AC2 (D03-111): MapCredit.heightFor matches the drawn credit '
          'on a $width dp map at text scale $scale${bold ? ', bold' : ''}',
          (tester) async {
            final fonts = materialFonts();
            if (fonts == null) {
              fail('No material_fonts/Roboto-Regular.ttf in the SDK');
            }
            await tester.runAsync(() => loadRoboto(fonts));
            final text = bundledCredit();
            double? measured;
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(fontFamily: 'Roboto'),
                home: MediaQuery(
                  data: MediaQueryData(
                    textScaler: TextScaler.linear(scale),
                    boldText: bold,
                  ),
                  child: Scaffold(
                    body: Center(
                      child: SizedBox(
                        width: width,
                        height: 400,
                        child: Builder(
                          builder: (context) {
                            measured = MapCredit.heightFor(
                              context,
                              text,
                              width,
                            );
                            return MapCredit(text: text);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            final drawn = tester.getRect(
              find.descendant(
                of: find.byType(MapCredit),
                matching: find.byType(Container),
              ),
            );
            expect(measured, closeTo(drawn.height, 0.01));
            expect(drawn.width, lessThanOrEqualTo(width));
            // Its text follows the phone's scale up to 1.3x, then stays.
            final credit = tester.widget<Text>(
              find.descendant(
                of: find.byType(MapCredit),
                matching: find.byType(Text),
              ),
            );
            expect(
              credit.textScaler!.scale(12),
              closeTo(12 * (scale < 1.3 ? scale : 1.3), 0.001),
            );
            // 2026-12-21 (S09-1, M5): one line at any size, ending in "…"
            // when it doesn't fit, with an "i"; the full text is the tap's
            // tooltip and what screen readers read.
            expect(drawn.height, lessThan(12 * 1.3 * 1.5 + 4));
            expect(credit.maxLines, 1);
            expect(credit.overflow, TextOverflow.ellipsis);
            expect(
              find.descendant(
                of: find.byType(MapCredit),
                matching: find.byIcon(Icons.info_outline),
              ),
              findsOneWidget,
            );
            expect(
              tester
                  .widget<Tooltip>(
                    find.descendant(
                      of: find.byType(MapCredit),
                      matching: find.byType(Tooltip),
                    ),
                  )
                  .message,
              text,
            );
          },
        );
      }
    }
  }
}
