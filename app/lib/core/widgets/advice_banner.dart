import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';
import 'notice_banner.dart';

/// Advice (S08-2; ux-review.md 3.4, change 8): one look in two sizes, in
/// the advice amber with an "i" (Q288). Advice never blocks, so blocks
/// never use it: validation stays on the field.
///
/// - [AdviceBanner.line]: the icon, one sentence and an optional
///   [source] link, with no box, e.g. under a figure.
/// - [AdviceBanner.card]: an amber box with an optional [title], the
///   sentences, the [source] link and an optional [action].
///
/// [source] is a widget so the short "Source" link (S08-6) drops in.
class AdviceBanner extends StatelessWidget {
  const AdviceBanner.line({
    super.key,
    required this.text,
    this.source,
    this.icon = adviceCautionIcon,
    this.textKey,
  }) : title = null,
       action = null,
       _card = false;

  const AdviceBanner.card({
    super.key,
    required this.text,
    this.title,
    this.source,
    this.action,
    this.icon = adviceCautionIcon,
    this.textKey,
  }) : _card = true;

  final String text;
  final String? title;
  final Widget? source;
  final Widget? action;
  final IconData icon;

  /// The key of the text's [Text], for finding it in tests.
  final Key? textKey;

  final bool _card;

  @override
  Widget build(BuildContext context) {
    final source = this.source;
    final action = this.action;
    if (_card) {
      final footer = source == null && action == null
          ? null
          : Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s,
              children: [?source, ?action],
            );
      return NoticeBanner(
        icon: icon,
        message: text,
        tone: NoticeTone.caution,
        label: title,
        messageKey: textKey,
        footer: footer,
      );
    }
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 20, color: theme.colorScheme.tertiary),
          ),
          const SizedBox(width: AppSpace.s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text,
                  key: textKey,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                ?source,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
