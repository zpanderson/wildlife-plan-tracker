import 'package:material_ui/material_ui.dart';

/// The icon of advice that asks for attention: a filled "i", not a warning
/// triangle (S08-1, ux-review.md 3.3).
const adviceCautionIcon = Icons.info;

/// How serious a [NoticeBanner] is.
enum NoticeTone {
  /// Something blocks a save (error colors). Advice never uses it: red is
  /// kept for what blocks (S08-1, Q288).
  error,

  /// Advice worth attention: the advice amber (the scheme's tertiary
  /// roles since S08-1).
  caution,

  /// For information (secondary colors).
  info,
}

/// The background and foreground colors of [tone] (S01-10's banner colors,
/// also used by advice boxes under fields, S02-19).
(Color background, Color foreground) noticeColors(
  ColorScheme scheme,
  NoticeTone tone,
) => switch (tone) {
  NoticeTone.error => (scheme.errorContainer, scheme.onErrorContainer),
  NoticeTone.caution => (scheme.tertiaryContainer, scheme.onTertiaryContainer),
  NoticeTone.info => (scheme.secondaryContainer, scheme.onSecondaryContainer),
};

/// A colored box with an icon and a message: the plan coverage warning
/// (PLN-12) and Home's on-track warning (LOG-7), shown through
/// `AdviceView` since S02-19. An optional [label] ("Recommendation") goes
/// above the message and a [footer] (a source link) below it. It has no
/// close button: advice can't be dismissed.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.icon,
    required this.message,
    required this.tone,
    this.label,
    this.footer,
    this.messageKey,
  });

  final IconData icon;
  final String message;
  final NoticeTone tone;
  final String? label;
  final Widget? footer;

  /// The key of the message's [Text], for finding it in tests.
  final Key? messageKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (background, foreground) = noticeColors(theme.colorScheme, tone);
    final label = this.label;
    final footer = this.footer;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: EdgeInsets.fromLTRB(16, 16, 16, footer == null ? 16 : 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (label != null)
                    Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  Text(
                    message,
                    key: messageKey,
                    style: TextStyle(color: foreground),
                  ),
                  ?footer,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
