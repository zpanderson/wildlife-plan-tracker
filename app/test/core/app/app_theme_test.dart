// S08-1: the theme's tokens (core/app/app_theme.dart; ux-review.md 3.1 to
// 3.3, H6, change 8, Q286, Q288): the spacing scale, the type roles with
// nothing below 14 sp, the status colors and the advice amber, each pair
// checked against WCAG AA with numbers in both themes, and white outlined
// cards in light mode.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/core/app/app_theme.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';

/// WCAG 2's contrast ratio of [a] on [b] (both opaque).
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// WCAG AA for normal text.
const aa = 4.5;

void main() {
  test('S08-1 3.1: the spacing scale is 4, 8, 12, 16, 24, 32, with the '
      "review's named gaps on it", () {
    expect(
      [AppSpace.xs, AppSpace.s, AppSpace.m, AppSpace.l, AppSpace.xl],
      [4, 8, 12, 16, 24],
    );
    expect(AppSpace.xxl, 32);
    expect(AppSpace.screenEdge, 16);
    expect(AppSpace.cardPadding, 16);
    expect(AppSpace.betweenCards, 12);
    expect(AppSpace.betweenSections, 24);
    expect(AppSpace.betweenFields, 12);
    expect(AppSpace.labelGap, 4);
    expect(AppSpace.minTarget, 48);
    expect(AppSpace.primaryAction, 56);
  });

  for (final unlocalized in [lightTheme, darkTheme]) {
    // As Theme.of gives it: the sizes come from the typography's geometry.
    final theme = ThemeData.localize(
      unlocalized,
      unlocalized.typography.geometryThemeFor(ScriptCategory.englishLike),
    );
    final name = theme.brightness.name;
    final scheme = theme.colorScheme;
    final status = theme.extension<AppStatusColors>()!;
    final card = theme.cardTheme.color!;

    group('S08-1 ($name)', () {
      test('S08-1 3.2: the seven type roles have their sizes and weights, '
          'and no text style is below 14 sp ($name)', () {
        expect(theme.screenTitleText?.fontSize, 22);
        expect(theme.figureText?.fontSize, 32);
        expect(theme.figureText?.fontWeight, FontWeight.w500);
        expect(theme.sectionText?.fontSize, 18);
        expect(theme.sectionText?.fontWeight, FontWeight.w500);
        expect(theme.rowTitleText?.fontSize, 16);
        expect(theme.rowTitleText?.fontWeight, FontWeight.w500);
        expect(theme.bodyText?.fontSize, 16);
        expect(theme.secondaryText?.fontSize, 14);
        expect(theme.secondaryText?.color, scheme.onSurfaceVariant);
        expect(theme.labelText?.fontSize, 14);
        expect(theme.labelText?.fontWeight, FontWeight.w500);
        final t = theme.textTheme;
        for (final style in [
          t.displayLarge, t.displayMedium, t.displaySmall, //
          t.headlineLarge, t.headlineMedium, t.headlineSmall,
          t.titleLarge, t.titleMedium, t.titleSmall,
          t.bodyLarge, t.bodyMedium, t.bodySmall,
          t.labelLarge, t.labelMedium, t.labelSmall,
        ]) {
          expect(style!.fontSize, greaterThanOrEqualTo(minTextSize));
        }
      });

      test('S08-1 3.3 (Q288): the status roles are done (dark green, white '
          'text), progress (an outline, neutral text), advice (amber) and '
          'problem (error red), each at least 4.5 to 1 ($name)', () {
        expect(contrast(status.onDone, status.done), greaterThan(aa));
        expect(status.onDone, Colors.white);
        // A dark green: green leads, and it is darker than the seed.
        final done = status.done;
        expect(done.g, greaterThan(done.r));
        expect(done.g, greaterThan(done.b));
        expect(done.computeLuminance(), lessThanOrEqualTo(0.16));
        // Progress is neutral text on the page or a card.
        expect(status.onProgress, scheme.onSurface);
        expect(contrast(status.onProgress, scheme.surface), greaterThan(aa));
        expect(contrast(status.onProgress, card), greaterThan(aa));
        // Its outline is seen against the page (WCAG's 3 to 1 for parts).
        expect(contrast(status.progressOutline, card), greaterThan(3));
        // Advice: amber, as the scheme's tertiary roles.
        expect(status.advice, scheme.tertiaryContainer);
        expect(status.onAdvice, scheme.onTertiaryContainer);
        expect(contrast(status.onAdvice, status.advice), greaterThan(aa));
        expect(contrast(scheme.tertiary, scheme.surface), greaterThan(aa));
        expect(contrast(scheme.tertiary, card), greaterThan(aa));
        expect(contrast(scheme.onTertiary, scheme.tertiary), greaterThan(aa));
        // Amber: red leads blue by far, green between them.
        for (final amber in [scheme.tertiary, scheme.tertiaryContainer]) {
          expect(amber.r, greaterThan(amber.g));
          expect(amber.g, greaterThan(amber.b));
        }
        // Problem is Material's error red, and only it.
        expect(status.problem, scheme.errorContainer);
        expect(status.onProblem, scheme.onErrorContainer);
        expect(contrast(status.onProblem, status.problem), greaterThan(aa));
        expect(contrast(scheme.error, scheme.surface), greaterThan(aa));
        expect(contrast(scheme.error, card), greaterThan(aa));
      });

      test('S08-1 change 8: every banner tone is at least 4.5 to 1, and the '
          'advice tone is amber, not cyan ($name)', () {
        for (final tone in NoticeTone.values) {
          final (background, foreground) = noticeColors(scheme, tone);
          expect(
            contrast(foreground, background),
            greaterThan(aa),
            reason: tone.name,
          );
        }
        // QA Sprint 8 observation 2: links are primary on every advice
        // background too.
        for (final tone in [NoticeTone.caution, NoticeTone.info]) {
          final (background, _) = noticeColors(scheme, tone);
          expect(
            contrast(scheme.primary, background),
            greaterThan(aa),
            reason: 'link on ${tone.name}',
          );
        }
        final (background, _) = noticeColors(scheme, NoticeTone.caution);
        expect(background, status.advice);
        expect(background.b, lessThan(background.r));
      });

      test('S08-1 3.3: text on a card and on the page reads at least 4.5 to '
          '1: body, secondary, links (primary) ($name)', () {
        for (final ground in [scheme.surface, card]) {
          expect(contrast(scheme.onSurface, ground), greaterThan(aa));
          expect(contrast(scheme.onSurfaceVariant, ground), greaterThan(aa));
          expect(contrast(scheme.primary, ground), greaterThan(aa));
        }
      });
    });
  }

  test('S08-1 Q286: light-mode cards are white with a 1 dp outline and no '
      'shadow, on the pale green page', () {
    final cards = lightTheme.cardTheme;
    expect(cards.color, Colors.white);
    expect(cards.elevation, 0);
    final shape = cards.shape! as RoundedRectangleBorder;
    expect(shape.side.width, 1);
    expect(shape.side.color, lightTheme.colorScheme.outlineVariant);
    expect(shape.borderRadius, BorderRadius.circular(12));
    expect(lightTheme.colorScheme.surface, isNot(Colors.white));
  });

  test('S08-1 Q286: dark-mode cards keep the low container, outlined, no '
      'shadow', () {
    final cards = darkTheme.cardTheme;
    expect(cards.color, darkTheme.colorScheme.surfaceContainerLow);
    expect(cards.elevation, 0);
    expect((cards.shape! as RoundedRectangleBorder).side.width, 1);
  });

  test('S08-1: the green seed stays: primary, secondary and surfaces are '
      "Material 3's from the seed; only the tertiary roles are the amber", () {
    for (final brightness in Brightness.values) {
      final seed = ColorScheme.fromSeed(
        seedColor: appSeedColor,
        brightness: brightness,
      );
      final scheme = appColorScheme(brightness);
      final amber = adviceAmber(brightness);
      expect(
        scheme,
        seed.copyWith(
          tertiary: amber.tertiary,
          onTertiary: amber.onTertiary,
          tertiaryContainer: amber.container,
          onTertiaryContainer: amber.onContainer,
        ),
      );
    }
  });
}
