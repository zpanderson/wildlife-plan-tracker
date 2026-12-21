import 'package:material_ui/material_ui.dart';

import '../app/app_theme.dart';

/// A row of a list (S08-2; ux-review.md 3.4): a [title] in the row-title
/// style, one optional [subtitle] line in the secondary style, an optional
/// [trailing] value or chip, and a chevron only when the row opens
/// something ([onTap]). The whole row is the target, at least 56 dp tall.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;

  /// What a tap opens; null for a row that opens nothing (no chevron).
  final VoidCallback? onTap;

  /// The row's least height.
  static const minHeight = 56.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtitle = this.subtitle;
    final trailing = this.trailing;
    return ListTile(
      minTileHeight: minHeight,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.screenEdge,
      ),
      leading: leading,
      title: Text(title, style: theme.rowTitleText),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: theme.secondaryText),
      trailing: trailing == null && onTap == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?trailing,
                if (onTap != null) ...[
                  if (trailing != null) const SizedBox(width: AppSpace.xs),
                  Icon(
                    Icons.chevron_right,
                    key: const ValueKey('list-row-chevron'),
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ],
            ),
      onTap: onTap,
    );
  }
}
