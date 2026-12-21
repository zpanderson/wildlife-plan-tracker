// S02-19 AC2 to AC4: AdviceView's three kinds, its levels, links and
// placements, in a small harness with the app's themes.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
// 2026-12-21 (S08-1, ux-review.md 3.3): advice that asks for attention
// shows a filled "i" (Icons.info), not the warning triangle.
import 'dart:async';

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/references.dart';
import 'package:wildlife_plan_tracker/core/catalog/references_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/platform/link_opener.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';
import 'package:wildlife_plan_tracker/core/widgets/open_link.dart';

import '../../support/test_app.dart';
import '../../support/source_links.dart';

final _references = diskReferences();
final _guidelines = _references.byId(ReferenceIds.comptroller96354)!;
final _rule = _references.byId(ReferenceIds.threeOfSevenRule)!;

const _sourced = Advice.sourced(
  'Appraisal districts set a minimum; check yours.',
  referenceId: ReferenceIds.comptroller96354,
);
const _recommendation = Advice.recommendation(
  'This plan covers 3 of the 7 activities.',
  referenceId: ReferenceIds.threeOfSevenRule,
);
const _plainRecommendation = Advice.recommendation(
  "More than this property's 1,250 total acres",
);
const _note = Advice.note('This account number will be saved once.');
const _errorBanner = Advice.recommendation(
  "This plan covers 2 of the 7 activities. It doesn't meet the minimum of 3.",
  level: AdviceLevel.error,
  referenceId: ReferenceIds.threeOfSevenRule,
);

/// [children] in a scrolling page under the app's [brightness] theme, with
/// [references] (the file from disk by default) and a fake link opener.
Future<FakeLinkOpener> pumpAdvice(
  WidgetTester tester,
  List<Widget> children, {
  FutureOr<References> Function()? references,
  Brightness brightness = Brightness.light,
}) async {
  final opener = FakeLinkOpener();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        referencesProvider.overrideWith(
          (ref) => (references ?? diskReferences)(),
        ),
        linkOpenerProvider.overrideWithValue(opener),
      ],
      child: MaterialApp(
        theme: brightness == Brightness.light ? lightTheme : darkTheme,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final child in children)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: child,
                ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return opener;
}

Finder inAdvice(Advice advice, Finder finder) => find.descendant(
  of: find.byWidgetPredicate((w) => w is AdviceView && w.advice == advice),
  matching: finder,
);

void main() {
  group('S02-19 AC3: the three kinds', () {
    testWidgets(
      'S02-19 AC3: sourced advice shows its icon, the text and "Source: <title>"',
      (tester) async {
        await pumpAdvice(tester, [const AdviceView(_sourced)]);
        expect(
          inAdvice(_sourced, find.byIcon(Icons.info_outline)),
          findsOneWidget,
        );
        expect(find.text(_sourced.text), findsOneWidget);
        expect(sourceLink('Source: ${_guidelines.title}'), findsOneWidget);
        expect(find.text(recommendationLabel), findsNothing);
      },
    );

    testWidgets(
      'S02-19 AC3: a Recommendation shows its label before the text, and "Based on: <title>" only with a reference',
      (tester) async {
        await pumpAdvice(tester, [
          const AdviceView(_recommendation),
          const AdviceView(_plainRecommendation),
        ]);
        final label = inAdvice(_recommendation, find.text(recommendationLabel));
        final text = find.text(_recommendation.text);
        expect(label, findsOneWidget);
        expect(
          tester.getTopLeft(label).dy,
          lessThan(tester.getTopLeft(text).dy),
        );
        expect(
          inAdvice(_recommendation, find.byIcon(Icons.info)),
          findsOneWidget,
        );
        expect(sourceLink('Based on: ${_rule.title}'), findsOneWidget);

        expect(
          inAdvice(_plainRecommendation, find.text(recommendationLabel)),
          findsOneWidget,
        );
        expect(
          inAdvice(_plainRecommendation, find.byType(TextButton)),
          findsNothing,
        );
      },
    );

    testWidgets('S02-19 AC3: a note shows the info icon and the text only', (
      tester,
    ) async {
      await pumpAdvice(tester, [const AdviceView(_note)]);
      expect(inAdvice(_note, find.byIcon(Icons.info_outline)), findsOneWidget);
      expect(find.text(_note.text), findsOneWidget);
      expect(find.text(recommendationLabel), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets(
      'S02-19 AC3: the error level shows Icons.error_outline in the error colors',
      (tester) async {
        await pumpAdvice(tester, [
          const AdviceView(_errorBanner, placement: AdvicePlacement.banner),
        ]);
        expect(
          inAdvice(_errorBanner, find.byIcon(Icons.error_outline)),
          findsOneWidget,
        );
        final banner = tester.widget<NoticeBanner>(find.byType(NoticeBanner));
        // 2026-12-21 (S08-1, Q288): error-level advice takes the advice
        // tone; red (NoticeTone.error) is kept for what blocks a save.
        expect(banner.tone, NoticeTone.caution);
        expect(banner.label, recommendationLabel);
      },
    );

    testWidgets(
      'S02-19 AC3: tapping a link opens the reference\'s url through openLink, with its offline message',
      (tester) async {
        final opener = await pumpAdvice(tester, [
          const AdviceView(_sourced),
          const AdviceView(_recommendation, placement: AdvicePlacement.banner),
        ]);
        await openSource(tester, sourceLink('Source: ${_guidelines.title}'));
        expect(opener.opened, [Uri.parse(_guidelines.url)]);

        opener.result = LinkOpenResult.offline;
        await openSource(tester, sourceLink('Based on: ${_rule.title}'));
        expect(opener.opened.last, Uri.parse(_rule.url));
        expect(find.text(LinkMessages.offline), findsOneWidget);
        expect(find.text(LinkMessages.copyLink), findsOneWidget);
      },
    );

    testWidgets(
      'S02-19 AC3: a link given with the advice is used instead of a reference',
      (tester) async {
        const advice = Advice.sourced(
          'Default timing.',
          link: AdviceLink(
            title: 'Brush management in the Edwards Plateau',
            url: 'https://tpwd.texas.gov/a.pdf#page=3',
          ),
        );
        final opener = await pumpAdvice(tester, [const AdviceView(advice)]);
        await openSource(
          tester,
          sourceLink('Source: Brush management in the Edwards Plateau'),
        );
        expect(opener.opened, [
          Uri.parse('https://tpwd.texas.gov/a.pdf#page=3'),
        ]);
      },
    );
  });

  group('S02-19 AC2: no link without the reference', () {
    for (final (name, references)
        in <(String, FutureOr<References> Function())>[
          ('loading', () => Completer<References>().future),
          ('failed', () => Future.error(const FormatException('broken'))),
        ]) {
      testWidgets(
        'S02-19 AC2: while the file is $name, advice shows its text with no link',
        (tester) async {
          await pumpAdvice(tester, [
            const AdviceView(_sourced),
            const AdviceView(
              _recommendation,
              placement: AdvicePlacement.banner,
            ),
            const ReferenceLink(referenceId: ReferenceIds.threeOfSevenRule),
          ], references: references);
          expect(tester.takeException(), isNull);
          expect(find.text(_sourced.text), findsOneWidget);
          expect(find.text(_recommendation.text), findsOneWidget);
          expect(find.byType(TextButton), findsNothing);
        },
      );
    }

    testWidgets(
      'S02-19 AC2: a reference id the file doesn\'t have shows the text with no link',
      (tester) async {
        const unknown = Advice.sourced('Text.', referenceId: 'no_such_source');
        await pumpAdvice(tester, [
          const AdviceView(unknown),
          const ReferenceLink(referenceId: 'no_such_source'),
        ]);
        expect(tester.takeException(), isNull);
        expect(find.text('Text.'), findsOneWidget);
        expect(find.byType(TextButton), findsNothing);
      },
    );
  });

  group('S02-19 AC4: placements', () {
    testWidgets('S02-19 AC4: no close button; links are at least 48 dp tall', (
      tester,
    ) async {
      await pumpAdvice(tester, [
        const AdviceView(_sourced),
        const AdviceView(_recommendation),
        const AdviceView(_note),
        const AdviceView(_recommendation, placement: AdvicePlacement.banner),
        const AdviceView(_errorBanner, placement: AdvicePlacement.banner),
      ]);
      expect(find.byIcon(Icons.close), findsNothing);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(CloseButton), findsNothing);
      final links = find.byType(TextButton);
      expect(links, findsNWidgets(4));
      for (final element in links.evaluate()) {
        expect(
          tester.getSize(find.byWidget(element.widget)).height,
          greaterThanOrEqualTo(48),
        );
      }
    });

    testWidgets(
      'S02-19 AC4: a banner uses NoticeBanner\'s colors for its level; under a field, info is in the helper style and caution in the caution box',
      (tester) async {
        await pumpAdvice(tester, [
          const AdviceView(_recommendation, placement: AdvicePlacement.banner),
          const AdviceView(_sourced),
          const AdviceView(_plainRecommendation),
        ]);
        final scheme = Theme.of(tester.element(find.byType(Scaffold)))
            .colorScheme;
        final banner = tester.widget<NoticeBanner>(find.byType(NoticeBanner));
        expect(banner.tone, NoticeTone.caution);
        final box =
            tester
                    .widget<Container>(
                      find
                          .descendant(
                            of: find.byType(NoticeBanner),
                            matching: find.byType(Container),
                          )
                          .first,
                    )
                    .decoration!
                as BoxDecoration;
        expect(box.color, scheme.tertiaryContainer);

        Color? colorOf(String text) => tester
            .renderObject<RenderParagraph>(find.text(text))
            .text
            .style
            ?.color;
        expect(colorOf(_sourced.text), scheme.onSurfaceVariant);
        expect(colorOf(_plainRecommendation.text), scheme.onTertiaryContainer);
      },
    );

    testWidgets(
      'S02-19 AC4: under a field on a 320 dp screen, long advice wraps in full',
      (tester) async {
        tester.view.physicalSize = const Size(640, 1600);
        tester.view.devicePixelRatio = 2;
        addTearDown(tester.view.reset);
        final long = Advice.sourced(
          List.filled(
            12,
            'Appraisal districts set their own minimum.',
          ).join(' '),
          referenceId: ReferenceIds.comptroller96354,
        );
        await pumpAdvice(tester, [
          TextField(decoration: InputDecoration(helper: AdviceView(long))),
        ]);
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(long.text),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(paragraph.size.height, greaterThan(100));
        final title = tester.renderObject<RenderParagraph>(
          sourceLink('Source: ${_guidelines.title}'),
        );
        expect(title.didExceedMaxLines, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    for (final brightness in Brightness.values) {
      testWidgets(
        'S02-19 AC4: every kind and level passes the tap-target and contrast guidelines (${brightness.name})',
        (tester) async {
          await pumpAdvice(tester, brightness: brightness, [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Wildlife acres',
                helper: AdviceView(_sourced),
              ),
            ),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Target amount',
                helper: AdviceView(_recommendation),
              ),
            ),
            const AdviceView(_note),
            const AdviceView(
              Advice.recommendation('Default timing.', level: AdviceLevel.info),
            ),
            const AdviceView(
              _recommendation,
              placement: AdvicePlacement.banner,
            ),
            const AdviceView(_errorBanner, placement: AdvicePlacement.banner),
            const AdviceView(_sourced, placement: AdvicePlacement.banner),
            const ReferenceLink(referenceId: ReferenceIds.threeOfSevenRule),
          ]);
          final handle = tester.ensureSemantics();
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
        },
      );
    }
  });

  group('S08-6: sources are a short link (H3, E2, A2, change 3)', () {
    testWidgets(
      'S08-6: the link reads "Source", medium weight and not underlined, '
      'with the full citation as its tooltip; no long citation is shown',
      (tester) async {
        await pumpAdvice(tester, [
          const AdviceView(_sourced),
          const AdviceView(_recommendation, placement: AdvicePlacement.banner),
        ]);
        expect(find.text(sourceLinkLabel), findsNWidgets(2));
        expect(find.textContaining('Source: '), findsNothing);
        expect(find.textContaining('Based on: '), findsNothing);
        for (final citation in [
          'Source: ${_guidelines.title}',
          'Based on: ${_rule.title}',
        ]) {
          final text = tester.widget<Text>(sourceLink(citation));
          expect(text.style?.decoration, isNot(TextDecoration.underline));
          expect(text.style?.fontWeight, FontWeight.w600);
        }
      },
    );

    testWidgets(
      'S08-6: tapping "Source" opens a sheet with the full citation and the '
      'address\'s host, and opens nothing until "Open source"',
      (tester) async {
        final opener = await pumpAdvice(tester, [const AdviceView(_sourced)]);
        await tester.tap(sourceLink('Source: ${_guidelines.title}'));
        await tester.pumpAndSettle();
        final sheet = find.byKey(const ValueKey('source-sheet'));
        expect(
          find.descendant(
            of: sheet,
            matching: find.text('Source: ${_guidelines.title}'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: sheet,
            matching: find.text(Uri.parse(_guidelines.url).host),
          ),
          findsOneWidget,
        );
        expect(opener.opened, isEmpty);
        final open = find.widgetWithText(FilledButton, openSourceLabel);
        expect(tester.getSize(open).height, greaterThanOrEqualTo(48));
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(sheet, findsNothing);
        expect(opener.opened, [Uri.parse(_guidelines.url)]);
      },
    );

    testWidgets(
      'S08-6: closing the sheet without "Open source" opens nothing',
      (tester) async {
        final opener = await pumpAdvice(tester, [const AdviceView(_sourced)]);
        await tester.tap(sourceLink('Source: ${_guidelines.title}'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('source-sheet')), findsNothing);
        expect(opener.opened, isEmpty);
      },
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('QA Sprint 8 observation 2: "Source" is the link color '
        '(primary) on a plain line, under a field and in an amber banner, '
        'at least 48 dp tall (${brightness.name})', (tester) async {
      await pumpAdvice(tester, [
        const AdviceView(_sourced),
        const AdviceView(_recommendation),
        const AdviceView(_recommendation, placement: AdvicePlacement.banner),
      ], brightness: brightness);
      final links = find.byType(SourceLink);
      expect(links, findsNWidgets(3));
      final primary = Theme.of(tester.element(links.first)).colorScheme.primary;
      for (final element in links.evaluate()) {
        final link = find.byWidget(element.widget);
        final text = tester.widget<Text>(
          find.descendant(of: link, matching: find.text(sourceLinkLabel)),
        );
        expect(text.style!.color, primary);
        expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
      }
    });
  }
}
