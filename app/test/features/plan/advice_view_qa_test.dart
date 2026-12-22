// QA round 5, S02-19 AC3 and AC4: AdviceView's order of label, text and link
// in both placements, and Home's three source links on a 320 dp screen.
// S08-6 (2026-12-21): a source is a short "Source" link whose tooltip is the
// full citation; the finders use support/source_links.dart.
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildlife_plan_tracker/app.dart';
import 'package:wildlife_plan_tracker/core/catalog/references_provider.dart';
import 'package:wildlife_plan_tracker/core/data/providers.dart';
import 'package:wildlife_plan_tracker/core/domain/advice.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';
import 'package:wildlife_plan_tracker/core/widgets/notice_banner.dart';

import '../../support/home_helpers.dart';
import '../../support/source_links.dart';
import '../../support/test_app.dart';

final _references = diskReferences();
final _rule = _references.byId(ReferenceIds.threeOfSevenRule)!;
final _guidelines = _references.byId(ReferenceIds.comptroller96354)!;

Future<void> _pump(WidgetTester tester, List<Widget> children) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        referencesProvider.overrideWith((ref) => diskReferences()),
        linkOpenerProvider.overrideWithValue(FakeLinkOpener()),
      ],
      child: MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final child in children)
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: child,
                ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _in(Advice advice, Finder matching) => find.descendant(
  of: find.byWidgetPredicate((w) => w is AdviceView && w.advice == advice),
  matching: matching,
);

void main() {
  const fieldRecommendation = Advice.recommendation(
    'Field recommendation text.',
    referenceId: ReferenceIds.threeOfSevenRule,
  );
  const bannerRecommendation = Advice.recommendation(
    'Banner recommendation text.',
    level: AdviceLevel.error,
    referenceId: ReferenceIds.threeOfSevenRule,
  );
  const fieldSourced = Advice.sourced(
    'Field sourced text.',
    referenceId: ReferenceIds.comptroller96354,
  );
  const bannerNote = Advice.note('Banner note text.');

  testWidgets(
    'QA S02-19 AC3: in both placements a Recommendation reads label, text, then "Based on"; sourced advice reads text, then "Source"; a note in a banner is the info tone with no label or link',
    (tester) async {
      await _pump(tester, [
        const AdviceView(fieldRecommendation),
        const AdviceView(
          bannerRecommendation,
          placement: AdvicePlacement.banner,
        ),
        const AdviceView(fieldSourced),
        const AdviceView(bannerNote, placement: AdvicePlacement.banner),
      ]);

      for (final advice in [fieldRecommendation, bannerRecommendation]) {
        final label = _in(advice, find.text(recommendationLabel));
        final text = _in(advice, find.text(advice.text));
        final link = _in(advice, sourceLink('Based on: ${_rule.title}'));
        expect(label, findsOneWidget);
        expect(link, findsOneWidget);
        expect(
          tester.getBottomLeft(label).dy,
          lessThanOrEqualTo(tester.getTopLeft(text).dy),
        );
        expect(
          tester.getBottomLeft(text).dy,
          lessThanOrEqualTo(tester.getTopLeft(link).dy),
        );
        // The link starts where the text starts (no indent of its own).
        expect(
          (tester.getTopLeft(link).dx - tester.getTopLeft(text).dx).abs(),
          lessThanOrEqualTo(1),
        );
        // Bold label in the advice's foreground color.
        final labelStyle = tester
            .renderObject<RenderParagraph>(label)
            .text
            .style!;
        final textColor = tester
            .renderObject<RenderParagraph>(text)
            .text
            .style!
            .color;
        expect(labelStyle.fontWeight, FontWeight.bold);
        expect(labelStyle.color, textColor);
      }

      final sourcedText = _in(fieldSourced, find.text(fieldSourced.text));
      final sourcedLink = _in(
        fieldSourced,
        sourceLink('Source: ${_guidelines.title}'),
      );
      expect(_in(fieldSourced, find.text(recommendationLabel)), findsNothing);
      expect(
        tester.getBottomLeft(sourcedText).dy,
        lessThanOrEqualTo(tester.getTopLeft(sourcedLink).dy),
      );

      final note = tester.widget<NoticeBanner>(
        _in(bannerNote, find.byType(NoticeBanner)),
      );
      expect(note.tone, NoticeTone.info);
      expect(note.label, isNull);
      expect(note.footer, isNull);
      expect(note.icon, Icons.info_outline);
      final scheme = Theme.of(tester.element(find.byType(Scaffold)))
          .colorScheme;
      expect(noticeColors(scheme, NoticeTone.info), (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ));
    },
  );

  testWidgets(
    'QA S02-19 AC4: on a 320 dp Home, the card\'s, the coverage banner\'s and the on-track warning\'s links wrap in full inside the screen, each at least 48 dp tall',
    (tester) async {
      tester.view.physicalSize = const Size(640, 4800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final (app, _, _) = await appWithPlan(fourPractices().sublist(0, 3));
      await app.pump(tester);
      expect(tester.takeException(), isNull);

      final links = [
        sourceLink('Source: ${_rule.title}'),
        sourceLink('Based on: ${_rule.title}'),
      ];
      expect(links[0], findsOneWidget);
      expect(links[1], findsNWidgets(2));
      // S08-6 (2026-12-21): each link is the short "Source" inside the
      // screen; the full citation wraps in full in the sheet it opens.
      for (final finder in links) {
        for (var i = 0; i < finder.evaluate().length; i++) {
          final text = finder.at(i);
          final rect = tester.getRect(text);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(320));
          final button = find.ancestor(
            of: text,
            matching: find.byType(TextButton),
          );
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));

          await tester.ensureVisible(text);
          await tester.pumpAndSettle();
          await tester.tap(text);
          await tester.pumpAndSettle();
          final citation = (tester.widget(
            find.ancestor(of: text, matching: find.byType(Tooltip)).first,
          ) as Tooltip).message!;
          final full = find.descendant(
            of: find.byKey(const ValueKey('source-sheet')),
            matching: find.text(citation),
          );
          expect(full, findsOneWidget);
          final paragraph = tester.renderObject<RenderParagraph>(full);
          expect(paragraph.didExceedMaxLines, isFalse);
          final fullRect = tester.getRect(full);
          expect(fullRect.left, greaterThanOrEqualTo(0));
          expect(fullRect.right, lessThanOrEqualTo(320));
          // The 117-character title takes more than one line at 320 dp.
          final lineTops = {
            for (final box in paragraph.getBoxesForSelection(
              TextSelection(baseOffset: 0, extentOffset: citation.length),
            ))
              box.top.round(),
          };
          expect(lineTops.length, greaterThan(1));
          await tester.tapAt(const Offset(160, 20));
          await tester.pumpAndSettle();
          expect(find.byKey(const ValueKey('source-sheet')), findsNothing);
        }
      }
    },
  );
}
