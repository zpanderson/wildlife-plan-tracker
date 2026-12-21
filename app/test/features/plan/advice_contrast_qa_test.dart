// QA round 10 (S02-23 AC6, the developer's contrast reading): the actual
// foreground and background colors of an advice's "Based on" link, worked
// out from the app's theme in light and dark, and their contrast ratio by
// the WCAG 2.x formula. `textContrastGuideline` reads pixels from a
// screenshot; this reads the colors the widgets are given.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/domain/activity.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';

import '../../support/plan_edit_helpers.dart';
import '../../support/source_links.dart';

/// WCAG 2.x relative luminance of an opaque sRGB [color].
double relativeLuminance(Color color) {
  double channel(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(color.r) +
      0.7152 * channel(color.g) +
      0.0722 * channel(color.b);
}

/// WCAG 2.x contrast ratio of [a] and [b], from 1 to 21.
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final (hi, lo) = la > lb ? (la, lb) : (lb, la);
  return (hi + 0.05) / (lo + 0.05);
}

String hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

void main() {
  test('QA S02-23 AC6: the WCAG formula gives the known ratios', () {
    expect(
      contrastRatio(const Color(0xFF000000), const Color(0xFFFFFFFF)),
      closeTo(21, 1e-9),
    );
    expect(
      contrastRatio(const Color(0xFF777777), const Color(0xFFFFFFFF)),
      closeTo(4.48, 0.01),
    );
  });

  for (final brightness in Brightness.values) {
    final theme = brightness == Brightness.light ? lightTheme : darkTheme;
    for (final tone in NoticeTone.values) {
      test(
        'QA S02-23 AC6: the ${tone.name} advice banner\'s text and "Based on" link are at least 4.5:1 on its background (${brightness.name})',
        () {
          final (background, foreground) = noticeColors(
            theme.colorScheme,
            tone,
          );
          expect(background.a, 1.0, reason: 'opaque background');
          expect(foreground.a, 1.0, reason: 'opaque foreground');
          final ratio = contrastRatio(foreground, background);
          // Recorded in the round 10 report.
          // ignore: avoid_print
          print(
            '${brightness.name} ${tone.name}: ${hex(foreground)} on '
            '${hex(background)} = ${ratio.toStringAsFixed(2)}:1',
          );
          expect(ratio, greaterThanOrEqualTo(4.5));
        },
      );
    }
  }

  // The colors the link is actually painted in on the Plan screen, read
  // from the widget tree (not the screenshot).
  for (final brightness in Brightness.values) {
    testWidgets(
      'QA S02-23 AC6: on the Plan screen, the "Based on" link\'s Text is painted in the link color (primary since QA Sprint 8 observation 2) inside a tertiaryContainer box, at least 4.5:1 (${brightness.name})',
      (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final plan = await appWithSavedPlan(
          practices: [burning(), hogControl()],
          extraActivities: [Activity.supplementalWater],
        );
        await pumpTall(plan.app, tester);
        await openPlanScreen(tester);

        final advice = find.byKey(const ValueKey('missing-practices'));
        final link = find.descendant(
          of: advice,
          matching: sourceLinkContaining('Based on: '),
        );
        expect(link, findsOneWidget);
        final scheme = Theme.of(tester.element(link)).colorScheme;
        final text = tester.widget<Text>(link);
        final foreground = text.style!.color!;
        final box = tester
            .widgetList<Container>(
              find.ancestor(of: link, matching: find.byType(Container)),
            )
            .map((c) => c.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((d) => d.color != null);
        final background = box.color!;
        // 2026-12-21 (QA Sprint 8 observation 2): a link is green
        // everywhere, banners included.
        expect(foreground, scheme.primary);
        expect(background, scheme.tertiaryContainer);
        // No translucent overlay sits between: the TextButton's own
        // background is transparent while it isn't pressed or focused.
        final button = tester.widget<TextButton>(
          find.ancestor(of: link, matching: find.byType(TextButton)),
        );
        final buttonBackground = button.style?.backgroundColor?.resolve({});
        expect(buttonBackground == null || buttonBackground.a == 0, isTrue);
        expect(
          contrastRatio(foreground, background),
          greaterThanOrEqualTo(4.5),
        );
      },
    );
  }
}
