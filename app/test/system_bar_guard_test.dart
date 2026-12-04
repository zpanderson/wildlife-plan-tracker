// S04-43 AC1, AC2 (NFR-5, NFR-1; the owner's report of 2026-12-04):
// every page, sheet and the dialog on the guard's list, opened with data
// that fills it and each scroll view scrolled to its end, keeps every
// control above Android's navigation bar, and a tap on the last one
// reaches it. The list is test/support/system_bar_surfaces.dart; the scan
// that keeps it whole is test/core/system_bar_scan_test.dart (AC5).
import 'package:flutter_test/flutter_test.dart';

import 'support/system_bar_checks.dart';
import 'support/system_bar_surfaces.dart';

void main() {
  for (final surface in barSurfaces) {
    final open = surface.open;
    if (open == null) continue;
    group('S04-43 ${surface.name}', () {
      for (final view in GuardView.all) {
        final ac = view == GuardView.gesture ? 'AC2' : 'AC1';
        testWidgets(
          'S04-43 $ac: ${surface.name} at ${view.label}: every control '
          'that shows lies above the bar, and a tap on the last reaches it',
          (tester) async {
            await view.apply(tester);
            final world = await GuardWorld.seed();
            await open(tester, world);
            expect(surface.shows, findsWidgets, reason: surface.name);
            await expectClearOfBar(tester, view, surface: surface.name);
          },
        );
      }
    });
  }
}
