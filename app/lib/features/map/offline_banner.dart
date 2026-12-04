import 'package:material_ui/material_ui.dart';

/// The banner shown offline, or when tiles fail to load (S03-8 AC8), among
/// a map's status cards (`MapOverlays`). Each map gives its own [text]: the
/// property's map `offlineBannerText`, the overview
/// `overviewOfflineBannerText` (S04-15 AC8).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      color: colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.cloud_off, color: colors.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
