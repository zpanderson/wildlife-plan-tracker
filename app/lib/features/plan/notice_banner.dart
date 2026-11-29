import 'package:material_ui/material_ui.dart';

/// How serious a [NoticeBanner] is.
enum NoticeTone {
  /// Something is wrong or not met (error colors).
  error,

  /// Worth attention (tertiary colors).
  caution,
}

/// A colored box with an icon and a message: the plan coverage warning
/// (PLN-12) and Home's on-track warning (LOG-7).
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.icon,
    required this.message,
    required this.tone,
  });

  final IconData icon;
  final String message;
  final NoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (tone) {
      NoticeTone.error => (scheme.errorContainer, scheme.onErrorContainer),
      NoticeTone.caution => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }
}
