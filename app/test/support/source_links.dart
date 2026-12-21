import 'package:flutter_test/flutter_test.dart';
import 'package:wildlife_plan_tracker/core/widgets/advice_view.dart';

/// S08-6 (2026-12-21): a source shows as a short "Source" link whose
/// tooltip is its full citation ("Source: <title>" or "Based on: <title>").
/// This finds the link's "Source" text for the citation [citation], an
/// exact string or a [RegExp].
Finder sourceLink(Pattern citation) => find.descendant(
  of: find.byTooltip(citation),
  matching: find.text(sourceLinkLabel),
);

/// The source link whose citation contains [part].
Finder sourceLinkContaining(String part) =>
    sourceLink(RegExp(RegExp.escape(part)));

/// Taps the source [link] (after scrolling to it), then the citation
/// sheet's "Open source" (S08-6), which opens the link.
Future<void> openSource(WidgetTester tester, Finder link) async {
  await tester.ensureVisible(link);
  await tester.pumpAndSettle();
  await tester.tap(link);
  await tester.pumpAndSettle();
  await tester.tap(find.text(openSourceLabel));
  await tester.pumpAndSettle();
}
