import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../catalog/references_provider.dart';
import '../domain/advice.dart';
import 'notice_banner.dart';
import 'open_link.dart';

/// Where [AdviceView] shows.
enum AdvicePlacement {
  /// Under a field, e.g. as its `InputDecoration.helper`.
  field,

  /// A banner, in S01-10's `NoticeBanner` colors.
  banner,
}

/// The label of a Recommendation (the shared labels' "Advice").
const recommendationLabel = 'Recommendation';

/// The icon of advice at [level]: an "i", not a warning triangle, for
/// caution (S08-1, ux-review.md 3.3).
IconData adviceIcon(AdviceLevel level) => switch (level) {
  AdviceLevel.info => Icons.info_outline,
  AdviceLevel.caution => adviceCautionIcon,
  AdviceLevel.error => Icons.error_outline,
};

/// The tone of advice at [level]. Caution and error advice are both the
/// advice amber: advice never blocks, and red is kept for what does (S08-1,
/// Q288). Their icons still tell them apart.
NoticeTone adviceTone(AdviceLevel level) => switch (level) {
  AdviceLevel.info => NoticeTone.info,
  AdviceLevel.caution || AdviceLevel.error => NoticeTone.caution,
};

/// One piece of advice (S02-19 AC3, AC4; NFR-15): its level's icon, the
/// label "Recommendation" for a Recommendation, the text, and a short
/// "Source" link ([SourceLink], S08-6) whose citation is "Source: <title>"
/// or "Based on: <title>".
///
/// Under a field, info advice is in the helper style (`onSurfaceVariant`,
/// S02-8's note) and caution or error advice in a box of the banner's colors
/// (S02-7's warning). It wraps in full, never blocks anything and has no
/// close button. A reference the file doesn't have, or the file still
/// loading or failed, shows the text with no link.
class AdviceView extends ConsumerWidget {
  const AdviceView(
    this.advice, {
    super.key,
    this.placement = AdvicePlacement.field,
    this.textKey,
  });

  final Advice advice;
  final AdvicePlacement placement;

  /// The key of the advice text's [Text], for finding it in tests.
  final Key? textKey;

  /// The link's label and address, or null when there is none to show.
  ({String label, Uri url})? _link(WidgetRef ref) {
    final prefix = switch (advice.kind) {
      AdviceKind.sourced => 'Source',
      AdviceKind.recommendation => 'Based on',
      AdviceKind.note => null,
    };
    if (prefix == null) return null;
    String? title;
    String? url;
    if (advice.link case final link?) {
      (title, url) = (link.title, link.url);
    } else if (advice.referenceId case final id?) {
      final reference = ref.watch(referencesProvider).value?.byId(id);
      (title, url) = (reference?.title, reference?.url);
    }
    final uri = url == null ? null : Uri.tryParse(url);
    if (title == null || uri == null) return null;
    return (label: '$prefix: $title', url: uri);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final link = _link(ref);
    final label = advice.kind == AdviceKind.recommendation
        ? recommendationLabel
        : null;
    final icon = adviceIcon(advice.level);
    if (placement == AdvicePlacement.banner) {
      final (_, foreground) = noticeColors(
        Theme.of(context).colorScheme,
        adviceTone(advice.level),
      );
      return NoticeBanner(
        icon: icon,
        message: advice.text,
        tone: adviceTone(advice.level),
        label: label,
        messageKey: textKey,
        footer: link == null
            ? null
            : SourceLink(
                citation: link.label,
                url: link.url,
                color: foreground,
              ),
      );
    }

    final theme = Theme.of(context);
    final boxed = advice.level != AdviceLevel.info;
    final (background, foreground) = boxed
        ? noticeColors(theme.colorScheme, adviceTone(advice.level))
        : (null, theme.colorScheme.onSurfaceVariant);
    final textStyle = theme.textTheme.bodySmall?.copyWith(color: foreground);
    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: foreground),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Text(
                  label,
                  style: textStyle?.copyWith(fontWeight: FontWeight.bold),
                ),
              Text(advice.text, key: textKey, style: textStyle, softWrap: true),
              if (link != null)
                SourceLink(
                  citation: link.label,
                  url: link.url,
                  color: foreground,
                ),
            ],
          ),
        ),
      ],
    );
    return Semantics(
      liveRegion: true,
      child: boxed
          ? Container(
              margin: const EdgeInsets.only(top: 4),
              padding: EdgeInsets.fromLTRB(8, 6, 8, link == null ? 6 : 0),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: content,
            )
          : Padding(padding: const EdgeInsets.only(top: 2), child: content),
    );
  }
}

/// The short label of every source link (S08-6, change 3 of the UX review).
const sourceLinkLabel = 'Source';

/// The button of the citation sheet that opens the source in the browser.
const openSourceLabel = 'Open source';

/// A short "Source" link (S08-6; ux-review.md H3, E2, A2, change 3), at
/// least 48 dp tall. Its tooltip is the full citation, [citation] ("Source:
/// <title>" or "Based on: <title>"); a tap opens a sheet with the citation,
/// the address's host and [openSourceLabel], which opens [url] in the browser
/// through S02-4's [openLink] (with its offline message and "Copy link"). The
/// citation is readable offline. Links are medium weight, not underlined
/// (ux-review.md 3.2).
class SourceLink extends ConsumerWidget {
  const SourceLink({
    super.key,
    required this.citation,
    required this.url,
    required this.color,
  });

  final String citation;
  final Uri url;
  final Color color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: color, fontWeight: FontWeight.w600);
    return Tooltip(
      message: citation,
      child: TextButton(
        onPressed: () => showSourceSheet(context, ref, citation, url),
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.centerLeft,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        child: Text(sourceLinkLabel, style: style),
      ),
    );
  }
}

/// The sheet a [SourceLink] opens: the full [citation], [url]'s host and
/// [openSourceLabel]. The sheet closes before the link opens, so a message
/// about the link shows on the screen.
Future<void> showSourceSheet(
  BuildContext context,
  WidgetRef ref,
  String citation,
  Uri url,
) async {
  final open = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context);
      // Scrolls, so a long citation at large text never overflows.
      return SafeArea(
        child: SingleChildScrollView(
          key: const ValueKey('source-sheet'),
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(citation, style: theme.textTheme.bodyLarge),
              if (url.host.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  url.host,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.open_in_new),
                label: const Text(openSourceLabel),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
  if (open == true && context.mounted) await openLink(context, ref, url);
}

/// The short "Source" link for the reference [referenceId] on its own, e.g.
/// under the 3-of-7 card's status line (S02-19 AC5, S08-6 H3); its citation
/// is "Source: <title>". Nothing shows while the references load, after they
/// fail, or for an id the file doesn't have.
class ReferenceLink extends ConsumerWidget {
  const ReferenceLink({super.key, required this.referenceId, this.color});

  final String referenceId;

  /// The text color; the theme's primary color by default.
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reference = ref.watch(referencesProvider).value?.byId(referenceId);
    final url = reference == null ? null : Uri.tryParse(reference.url);
    if (reference == null || url == null) return const SizedBox.shrink();
    return SourceLink(
      citation: 'Source: ${reference.title}',
      url: url,
      color: color ?? Theme.of(context).colorScheme.primary,
    );
  }
}
